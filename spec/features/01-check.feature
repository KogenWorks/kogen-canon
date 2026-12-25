Feature: kogen-canon check

  @CHK-1
  Scenario Outline: Wrong arguments exit 2 with usage on stderr
    Given an empty repository
    When I run kogen-canon with args "<args>"
    Then the exit code is 2
    And stdout is empty
    And stderr has one line containing "usage: kogen-canon check <repo-dir>"

    Examples:
      | args              |
      |                   |
      | unknown           |
      | check             |
      | check <repo> extra |

  @CHK-1
  Scenario: Missing repository directory exits 2
    Given an empty repository
    When I run kogen-canon with args "check <missing>"
    Then the exit code is 2
    And stdout is empty
    And stderr has one non-empty line

  @CHK-1
  Scenario: Invalid go.mod exits 2
    Given a repository with file "go.mod":
      """
      not a valid go.mod directive
      """
    When I run kogen-canon check on the repository
    Then the exit code is 2
    And stdout is empty
    And stderr has one non-empty line

  @CHK-2
  Scenario: Go files outside go.mod are ignored and nested modules own their subtrees
    Given a repository with file "loose_test.go":
      """
      package loose

      import "testing"

      func TestLoose(t *testing.T) {
      	t.Skip("outside any module")
      }
      """
    And file "svc/go.mod":
      """
      module github.com/KogenWorks/kogen-svc

      go 1.22
      """
    And file "svc/provider.go":
      """
      package svc

      const endpoint = "https://api.openai.com/v1"
      """
    And file "svc/nested/go.mod":
      """
      module example.com/plain

      go 1.22
      """
    And file "svc/nested/provider.go":
      """
      package nested

      const endpoint = "https://api.openai.com/v1"
      """
    When I run kogen-canon check on the repository
    Then the exit code is 1
    And stdout equals:
      """
      go-direct-provider-api svc/provider.go:3 direct model provider API or key reference
      go-unconditional-skip: 0
      go-getenv: 0
      go-init: 0
      go-direct-provider-api: 1
      """

  @CHK-2
  Scenario: Symlinked repository root matches the resolved directory
    Given a repository with file "go.mod":
      """
      module example.com/app

      go 1.22
      """
    And file "app_test.go":
      """
      package app

      import "testing"

      func TestSkip(t *testing.T) {
      	t.Skip("skip")
      }
      """
    And a symlink to the repository
    When I run kogen-canon check on the repository
    And I run kogen-canon check on the symlinked repository
    Then the exit code is 1
    And the symlinked run matches the repository run

  @CHK-2
  Scenario: Skipped directories inside a root go.mod tree are not checked
    Given a repository with file "go.mod":
      """
      module example.com/app

      go 1.22
      """
    And file "mix.exs":
      """
      defmodule App.MixProject do
      end
      """
    And file "package.json":
      """
      {"name":"app"}
      """
    And file ".git/skip_test.go":
      """
      package p
      import "testing"
      func TestA(t *testing.T) { t.Skip("x") }
      """
    And file ".kogen/local/skip_test.go":
      """
      package p
      import "testing"
      func TestB(t *testing.T) { t.Skip("x") }
      """
    And file "deps/skip_test.go":
      """
      package p
      import "testing"
      func TestC(t *testing.T) { t.Skip("x") }
      """
    And file "_build/skip_test.go":
      """
      package p
      import "testing"
      func TestD(t *testing.T) { t.Skip("x") }
      """
    And file "node_modules/skip_test.go":
      """
      package p
      import "testing"
      func TestE(t *testing.T) { t.Skip("x") }
      """
    When I run kogen-canon check on the repository
    Then the exit code is 0
    And stdout equals:
      """
      go-unconditional-skip: 0
      go-getenv: 0
      go-init: 0
      go-direct-provider-api: 0
      """

  @CHK-2
  Scenario: Directories named deps, _build, or node_modules without markers are checked
    Given a repository with file "go.mod":
      """
      module example.com/app

      go 1.22
      """
    And file "deps/skip_test.go":
      """
      package p
      import "testing"
      func TestA(t *testing.T) { t.Skip("x") }
      """
    And file "_build/skip_test.go":
      """
      package p
      import "testing"
      func TestB(t *testing.T) { t.Skip("x") }
      """
    And file "node_modules/skip_test.go":
      """
      package p
      import "testing"
      func TestC(t *testing.T) { t.Skip("x") }
      """
    When I run kogen-canon check on the repository
    Then the exit code is 1
    And stdout contains "go-unconditional-skip _build/skip_test.go:3"
    And stdout contains "go-unconditional-skip deps/skip_test.go:3"
    And stdout contains "go-unconditional-skip node_modules/skip_test.go:3"
    And stdout contains "go-unconditional-skip: 3"

  @CHK-3
  Scenario: go-unconditional-skip flags unconditional skips and allows conditional skips
    Given a repository with file "go.mod":
      """
      module example.com/app

      go 1.22
      """
    And file "skip_test.go":
      """
      package app

      import "testing"

      func TestUnconditional(t *testing.T) {
      	t.Skip("always")
      }

      func BenchmarkUnconditional(b *testing.B) {
      	b.Skipf("always %d", 1)
      }

      func FuzzUnconditional(f *testing.F) {
      	f.SkipNow()
      }

      func helperSkip(tb testing.TB) {
      	tb.Skip("helper")
      }

      func TestConditional(t *testing.T) {
      	flag := true
      	if flag {
      		t.Skip("in if")
      	}
      	switch flag {
      	case true:
      		t.Skip("in switch")
      	}
      	ch := make(chan struct{})
      	select {
      	case <-ch:
      		t.Skip("in select")
      	default:
      	}
      }
      """
    When I run kogen-canon check on the repository
    Then the exit code is 1
    And stdout equals:
      """
      go-unconditional-skip skip_test.go:6 t.Skip outside an if statement
      go-unconditional-skip skip_test.go:10 b.Skipf outside an if statement
      go-unconditional-skip skip_test.go:14 f.SkipNow outside an if statement
      go-unconditional-skip skip_test.go:18 tb.Skip outside an if statement
      go-unconditional-skip: 4
      go-getenv: 0
      go-init: 0
      go-direct-provider-api: 0
      """

  @CHK-4
  Scenario: go-getenv flags operation, test-only, and backend env reads while allowing exemptions
    Given a repository with file "go.mod":
      """
      module example.com/app

      go 1.22
      """
    And file "server.go":
      """
      package app

      import (
      	"net/http"
      	"os"
      )

      var backend = os.Getenv("API_BACKEND")

      func handleRequest() string {
      	return os.LookupEnv("PORT")
      }

      func render(w http.ResponseWriter) {
      	_ = os.Environ()
      	_ = os.ExpandEnv("$TEST_MODE")
      }

      func shadowed() string {
      	os := struct{ Getenv func(string) string }{Getenv: func(string) string { return "" }}
      	return os.Getenv("TEST_MODE")
      }
      """
    And file "config/load.go":
      """
      package config

      import "os"

      func handleConfig() string {
      	return os.Getenv("PORT")
      }
      """
    And file "testdata/fixture.go":
      """
      package testdata

      import "os"

      func handleFixture() string {
      	return os.Getenv("TEST_ONLY")
      }
      """
    When I run kogen-canon check on the repository
    Then the exit code is 1
    And stdout equals:
      """
      go-getenv server.go:8 environment read in operation or test-only switch in production
      go-getenv server.go:11 environment read in operation or test-only switch in production
      go-getenv server.go:15 environment read in operation or test-only switch in production
      go-getenv server.go:16 environment read in operation or test-only switch in production
      go-unconditional-skip: 0
      go-getenv: 4
      go-init: 0
      go-direct-provider-api: 0
      """

  @CHK-5
  Scenario: go-init flags side-effecting non-main init and allows pure, main, and method init
    Given a repository with file "go.mod":
      """
      module example.com/app

      go 1.22
      """
    And file "pkg/hook.go":
      """
      package pkg

      var hook = func() {}
      """
    And file "pkg/side_effect.go":
      """
      package pkg

      import (
      	"errors"
      	"net/http"
      	"os"
      )

      var errPure = errors.New("ok")

      func init() {
      	_ = os.Setenv("A", "B")
      }

      func init() {
      	http.DefaultClient.Timeout = 0
      }

      func init() {
      	hook = func() {}
      }

      func init() {
      	errPure = errors.New("pure")
      }

      type svc struct{}

      func (svc) init() {
      	_ = os.Setenv("A", "B")
      }
      """
    And file "cmd/main.go":
      """
      package main

      import "os"

      func init() {
      	_ = os.Setenv("A", "B")
      }

      func main() {}
      """
    When I run kogen-canon check on the repository
    Then the exit code is 1
    And stdout equals:
      """
      go-init pkg/side_effect.go:11 init performs import side effects or installs global hooks
      go-init pkg/side_effect.go:15 init performs import side effects or installs global hooks
      go-init pkg/side_effect.go:19 init performs import side effects or installs global hooks
      go-unconditional-skip: 0
      go-getenv: 0
      go-init: 3
      go-direct-provider-api: 0
      """

  @CHK-6
  Scenario: go-direct-provider-api flags kogen components and ignores kogen-executor and third-party modules
    Given a repository with file "comp/go.mod":
      """
      module github.com/KogenWorks/kogen-foo/v2

      go 1.22
      """
    And file "comp/client.go":
      """
      package comp

      const host = "api.openai.com"
      const envKey = "ANTHROPIC_API_KEY"
      """
    And file "exec/go.mod":
      """
      module github.com/KogenWorks/kogen-executor

      go 1.22
      """
    And file "exec/client.go":
      """
      package exec

      const host = "api.openai.com"
      """
    And file "other/go.mod":
      """
      module example.com/other

      go 1.22
      """
    And file "other/client.go":
      """
      package other

      const envKey = "OPENAI_API_KEY"
      """
    When I run kogen-canon check on the repository
    Then the exit code is 1
    And stdout equals:
      """
      go-direct-provider-api comp/client.go:3 direct model provider API or key reference
      go-direct-provider-api comp/client.go:4 direct model provider API or key reference
      go-unconditional-skip: 0
      go-getenv: 0
      go-init: 0
      go-direct-provider-api: 2
      """

  @CHK-7
  Scenario: Repository without go.mod exits 0 with empty stdout
    Given an empty repository
    When I run kogen-canon check on the repository
    Then the exit code is 0
    And stdout is empty

  @CHK-7
  Scenario: Findings precede fixed-order counts across all four checks
    Given a repository with file "go.mod":
      """
      module github.com/KogenWorks/kogen-demo

      go 1.22
      """
    And file "a_test.go":
      """
      package demo
      import "testing"
      func TestA(t *testing.T) { t.Skip("x") }
      """
    And file "b.go":
      """
      package demo

      import "os"

      func init() {
      	_ = os.Setenv("K", "V")
      }

      func handleAll() string {
      	_ = "api.anthropic.com"
      	return os.Getenv("PORT")
      }
      """
    When I run kogen-canon check on the repository
    Then the exit code is 1
    And stdout equals:
      """
      go-unconditional-skip a_test.go:3 t.Skip outside an if statement
      go-init b.go:5 init performs import side effects or installs global hooks
      go-getenv b.go:11 environment read in operation or test-only switch in production
      go-direct-provider-api b.go:10 direct model provider API or key reference
      go-unconditional-skip: 1
      go-getenv: 1
      go-init: 1
      go-direct-provider-api: 1
      """
