Feature: Report more environment reads in production Go

  Background:
    Given canon-go-getenv-environ-and-expandenv: a repository file "go.mod" containing:
      """
      module sample
      """

  Scenario: Flag expansion and enumeration in operation handlers
    Given canon-go-getenv-environ-and-expandenv: a repository file "service/expand/handler.go" containing:
      """
      package service
      import "os"
      func handleReq() string { return os.ExpandEnv("$FOO") }
      """
    And canon-go-getenv-environ-and-expandenv: a repository file "service/environ/handler.go" containing:
      """
      package service
      import "os"
      func handleReq() []string { return os.Environ() }
      """
    And canon-go-getenv-environ-and-expandenv: a repository file "server/http.go" containing:
      """
      package server
      import (env "os"; "net/http")
      func Run(_ http.ResponseWriter, _ *http.Request) {
        _ = env.ExpandEnv("$FOO")
        _ = env.Environ()
      }
      func serve() { _ = env.Environ() }
      func backend() { _ = env.ExpandEnv("$FOO") }
      """
    When canon-go-getenv-environ-and-expandenv: I run the check command
    Then canon-go-getenv-environ-and-expandenv: the check exits 1 and prints:
      """
      go-getenv server/http.go:4 environment read in operation or test-only switch in production
      go-getenv server/http.go:5 environment read in operation or test-only switch in production
      go-getenv server/http.go:7 environment read in operation or test-only switch in production
      go-getenv server/http.go:8 environment read in operation or test-only switch in production
      go-getenv service/environ/handler.go:3 environment read in operation or test-only switch in production
      go-getenv service/expand/handler.go:3 environment read in operation or test-only switch in production
      go-test-fixed-sleep: 0
      go-unconditional-skip: 0
      go-getenv: 6
      go-init: 0
      go-direct-provider-api: 0
      duplicate-code-block: 0
      """

  Scenario: Flag only actual test-only references outside operations
    Given canon-go-getenv-environ-and-expandenv: a repository file "library/file.go" containing:
      """
      package library
      import o "os"
      var first = o.ExpandEnv("$TEST_FLAG")
      func Load(value string) {
        _ = o.ExpandEnv(`color=$COLOR, flag=${TEST_FLAG}`)
        _ = o.ExpandEnv("$B_TEST")
        _ = o.ExpandEnv("prefix/${A_TEST_B}/$TEST_FLAG")
        _ = o.ExpandEnv("TEST_FLAG A_TEST_B B_TEST $COLOR")
        _ = o.ExpandEnv(value)
        _ = o.Environ()
      }
      """
    When canon-go-getenv-environ-and-expandenv: I run the check command
    Then canon-go-getenv-environ-and-expandenv: the check exits 1 and prints:
      """
      go-getenv library/file.go:3 environment read in operation or test-only switch in production
      go-getenv library/file.go:5 environment read in operation or test-only switch in production
      go-getenv library/file.go:6 environment read in operation or test-only switch in production
      go-getenv library/file.go:7 environment read in operation or test-only switch in production
      go-test-fixed-sleep: 0
      go-unconditional-skip: 0
      go-getenv: 4
      go-init: 0
      go-direct-provider-api: 0
      duplicate-code-block: 0
      """

  Scenario: Preserve configuration, release and harness exemptions
    Given canon-go-getenv-environ-and-expandenv: a repository file "settings/config.go" containing:
      """
      package config
      import "os"
      func Handle() { _, _ = os.ExpandEnv("$FOO"), os.Environ() }
      func Load() string { return os.ExpandEnv("$TEST_CONFIG") }
      """
    And canon-go-getenv-environ-and-expandenv: a repository file "configuration/env.go" containing:
      """
      package configuration
      import "os"
      func Handle() { _, _ = os.ExpandEnv("$FOO"), os.Environ() }
      """
    And canon-go-getenv-environ-and-expandenv: a repository file "cmd/release/main.go" containing:
      """
      package main
      import "os"
      func main() { backend() }
      func backend() { _, _ = os.ExpandEnv("$FOO"), os.Environ() }
      func Load() string { return os.ExpandEnv("$TEST_RELEASE") }
      """
    And canon-go-getenv-environ-and-expandenv: a repository file "testdata/env.go" containing:
      """
      package sample
      import "os"
      func Handle() { _, _ = os.ExpandEnv("$FOO"), os.Environ() }
      """
    And canon-go-getenv-environ-and-expandenv: a repository file "test/env.go" containing:
      """
      package sample
      import "os"
      func Handle() { _, _ = os.ExpandEnv("$FOO"), os.Environ() }
      """
    And canon-go-getenv-environ-and-expandenv: a repository file "tests/env.go" containing:
      """
      package sample
      import "os"
      func Handle() { _, _ = os.ExpandEnv("$FOO"), os.Environ() }
      """
    And canon-go-getenv-environ-and-expandenv: a repository file "harness/env.go" containing:
      """
      package sample
      import "os"
      func Handle() { _, _ = os.ExpandEnv("$FOO"), os.Environ() }
      """
    When canon-go-getenv-environ-and-expandenv: I run the check command
    Then canon-go-getenv-environ-and-expandenv: the check exits 1 and prints:
      """
      go-getenv cmd/release/main.go:5 environment read in operation or test-only switch in production
      go-getenv settings/config.go:4 environment read in operation or test-only switch in production
      go-test-fixed-sleep: 0
      go-unconditional-skip: 0
      go-getenv: 2
      go-init: 0
      go-direct-provider-api: 0
      duplicate-code-block: 0
      """
