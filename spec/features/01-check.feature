Feature: Coded repository checks
  kogen-canon check inspects Go repositories for recurring test and production faults.

  @CHK-1
  Scenario Outline: Wrong check arguments exit 2 with usage
    When I run kogen-canon with args "<args>"
    Then the exit code is 2
    And stdout is empty
    And stderr equals "usage: kogen-canon check <repo-dir>"

    Examples:
      | args              |
      |                   |
      | check             |
      | unknown .         |
      | check . extra     |

  @CHK-1
  Scenario: Invalid go.mod exits 2 naming go.mod
    Given a fixture file "go.mod" containing:
      """
      module example.com/app
      require (
        github.com/lib/pq
      """
    When I run kogen-canon check on the fixture
    Then the exit code is 2
    And stdout is empty
    And stderr contains "go.mod"

  @CHK-2 @CHK-7
  Scenario: Clean Go repository prints zero counts in fixed order
    Given a fixture file "go.mod" containing:
      """
      module example.com/clean

      go 1.24
      """
    And a fixture file "clean_test.go" containing:
      """
      package clean

      import "testing"

      func TestShort(t *testing.T) {
        if testing.Short() {
          t.Skip("short mode")
        }
      }
      """
    When I run kogen-canon check on the fixture
    Then the exit code is 0
    And stderr is empty
    And stdout lines are exactly:
      | go-unconditional-skip: 0 |
      | go-getenv: 0 |
      | go-init: 0 |
      | go-direct-provider-api: 0 |

  @CHK-2
  Scenario: Repository without go.mod prints nothing and exits 0
    Given a fixture file "mix.exs" containing:
      """
      defmodule App.MixProject do
      end
      """
    And a fixture file "legacy_test.go" containing:
      """
      package legacy

      import "testing"

      func TestLegacy(t *testing.T) {
        t.Skip("outside go.mod")
      }
      """
    When I run kogen-canon check on the fixture
    Then the exit code is 0
    And stdout is empty
    And stderr is empty

  @CHK-2
  Scenario: Nested go.mod and symlinked root check only owned Go files
    Given a fixture file "cli/go.mod" containing:
      """
      module example.com/cli

      go 1.24
      """
    And a fixture file "cli/skip_test.go" containing:
      """
      package cli

      import "testing"

      func TestNested(t *testing.T) {
        t.Skip("nested")
      }
      """
    And a fixture file "outside_test.go" containing:
      """
      package outside

      import "testing"

      func TestOutside(t *testing.T) {
        t.Skip("outside")
      }
      """
    When I run kogen-canon check through a symlink to the fixture
    Then the exit code is 1
    And check findings are exactly:
      | check                 | location          |
      | go-unconditional-skip | cli/skip_test.go:6 |
    And stdout matches running check on the physical fixture

  @CHK-2
  Scenario: Skipped directories inside a Go module are not scanned
    Given a fixture file "go.mod" containing:
      """
      module example.com/root

      go 1.24
      """
    And a fixture file "mix.exs" containing:
      """
      defmodule App.MixProject do
      end
      """
    And a fixture file "package.json" containing:
      """
      {}
      """
    And a fixture file ".git/ignored_test.go" containing:
      """
      invalid go
      """
    And a fixture file ".kogen/local/ignored_test.go" containing:
      """
      invalid go
      """
    And a fixture file "deps/dep_test.go" containing:
      """
      package dep
      import "testing"
      func TestDep(t *testing.T) { t.Skip("vendored") }
      """
    And a fixture file "_build/build_test.go" containing:
      """
      package built
      import "testing"
      func TestBuilt(t *testing.T) { t.Skip("built") }
      """
    And a fixture file "node_modules/nm_test.go" containing:
      """
      package nm
      import "testing"
      func TestNodeModules(t *testing.T) { t.Skip("npm") }
      """
    When I run kogen-canon check on the fixture
    Then the exit code is 0
    And stderr is empty
    And stdout lines are exactly:
      | go-unconditional-skip: 0 |
      | go-getenv: 0 |
      | go-init: 0 |
      | go-direct-provider-api: 0 |

  @CHK-3 @CHK-7
  Scenario: Unconditional skips are caught across testing receivers while conditional and shadowed skips pass
    Given a fixture file "go.mod" containing:
      """
      module example.com/skips

      go 1.24
      """
    And a fixture file "skips_test.go" containing:
      """
      package skips

      import "testing"

      func TestCases(tt *testing.T, b *testing.B, f *testing.F, tb testing.TB, ch chan int) {
        tt.Skip("always")
        b.SkipNow()
        f.Skipf("always %d", 1)
        tb.Skip("tb")
        if true {
          tt.Skip("guarded")
        }
        switch 1 {
        case 1:
          tt.SkipNow()
        }
        select {
        case <-ch:
          tt.Skip("from select")
        }
        {
          tt := struct{ Skip func() }{Skip: func() {}}
          tt.Skip()
        }
      }
      """
    When I run kogen-canon check on the fixture
    Then the exit code is 1
    And check findings are exactly:
      | check                 | location         |
      | go-unconditional-skip | skips_test.go:6  |
      | go-unconditional-skip | skips_test.go:7  |
      | go-unconditional-skip | skips_test.go:8  |
      | go-unconditional-skip | skips_test.go:9  |
    And stdout ends with count lines:
      | go-unconditional-skip: 4 |
      | go-getenv: 0 |
      | go-init: 0 |
      | go-direct-provider-api: 0 |

  @CHK-4 @CHK-7
  Scenario: go-getenv catches forbidden production environment reads and allows config, release, harness, and shadowed os
    Given a fixture file "go.mod" containing:
      """
      module example.com/envcheck

      go 1.24
      """
    And a fixture file "server/handler.go" containing:
      """
      package server

      import (
        "net/http"
        "os"
      )

      func Handle(w http.ResponseWriter, r *http.Request) {
        _ = os.Getenv("SERVICE_URL")
        _ = os.Environ()
      }
      """
    And a fixture file "backend/pick.go" containing:
      """
      package backend

      import "os"

      func Select() string {
        if v, ok := os.LookupEnv("BACKEND_MODE"); ok {
          return v
        }
        return os.ExpandEnv("$BACKEND_FALLBACK")
      }
      """
    And a fixture file "service/auth.go" containing:
      """
      package service

      import "os"

      func Run() {
        _ = os.Getenv("TEST_ONLY_BYPASS")
      }
      """
    And a fixture file "config/config.go" containing:
      """
      package config

      import "os"

      func Load() string {
        return os.Getenv("SERVICE_URL")
      }
      """
    And a fixture file "cmd/release/main.go" containing:
      """
      package main

      import "os"

      func main() {
        _ = os.Getenv("RELEASE_TAG")
      }
      """
    And a fixture file "testdata/harness/main.go" containing:
      """
      package main

      import "os"

      func main() {
        _ = os.Getenv("TEST_HARNESS_FLAG")
      }
      """
    And a fixture file "shadow/shadow.go" containing:
      """
      package shadow

      import "os"

      var _ = os.Args

      func Handle() {
        os := struct{ Getenv func(string) string }{Getenv: func(string) string { return "" }}
        _ = os.Getenv("URL")
      }
      """
    When I run kogen-canon check on the fixture
    Then the exit code is 1
    And check findings are exactly:
      | check     | location          |
      | go-getenv | backend/pick.go:6 |
      | go-getenv | backend/pick.go:9 |
      | go-getenv | server/handler.go:9 |
      | go-getenv | server/handler.go:10 |
      | go-getenv | service/auth.go:6 |
    And stdout ends with count lines:
      | go-unconditional-skip: 0 |
      | go-getenv: 5 |
      | go-init: 0 |
      | go-direct-provider-api: 0 |

  @CHK-5 @CHK-7
  Scenario: go-init catches side effects and hook mutations while allowing pure tables, errors.New, main, and methods
    Given a fixture file "go.mod" containing:
      """
      module example.com/initcheck

      go 1.24
      """
    And a fixture file "library/register.go" containing:
      """
      package library

      import "database/sql"

      func init() {
        sql.Register("custom", nil)
      }
      """
    And a fixture file "library/global.go" containing:
      """
      package library

      import (
        "net/http"
        "time"
      )

      func init() {
        http.DefaultClient.Timeout = time.Second
      }
      """
    And a fixture file "hooks/decl.go" containing:
      """
      package hooks

      var OnStart func()
      """
    And a fixture file "hooks/set.go" containing:
      """
      package hooks

      func init() {
        OnStart = func() {}
      }
      """
    And a fixture file "clean/tables.go" containing:
      """
      package clean

      import "errors"

      var errEmpty = errors.New("empty")
      var squares [2]int

      type Server struct{}

      func (s *Server) init() {}

      func init() {
        errEmpty = errors.New("still empty")
        for i := range squares {
          squares[i] = i * i
        }
      }
      """
    And a fixture file "cmd/app/main.go" containing:
      """
      package main

      import "log"

      func init() {
        log.SetFlags(0)
      }

      func main() {}
      """
    When I run kogen-canon check on the fixture
    Then the exit code is 1
    And check findings are exactly:
      | check   | location             |
      | go-init | hooks/set.go:3       |
      | go-init | library/global.go:8  |
      | go-init | library/register.go:5 |
    And stdout ends with count lines:
      | go-unconditional-skip: 0 |
      | go-getenv: 0 |
      | go-init: 3 |
      | go-direct-provider-api: 0 |

  @CHK-6 @CHK-7
  Scenario: go-direct-provider-api checks Kogen modules and skips kogen-executor, non-Kogen modules, and tests
    Given a fixture file "go.mod" containing:
      """
      module github.com/KogenWorks/kogen-doctor/v2

      go 1.24
      """
    And a fixture file "client/api.go" containing:
      """
      package client

      const endpoint = "https://api.openai.com/v1/responses"
      const keyName = "ANTHROPIC_API_KEY"
      """
    And a fixture file "client/api_test.go" containing:
      """
      package client

      const testKey = "OPENAI_API_KEY"
      """
    And a fixture file "executor/go.mod" containing:
      """
      module github.com/KogenWorks/kogen-executor

      go 1.24
      """
    And a fixture file "executor/api.go" containing:
      """
      package executor

      const endpoint = "https://api.openai.com/v1/responses"
      """
    And a fixture file "other/go.mod" containing:
      """
      module example.com/other

      go 1.24
      """
    And a fixture file "other/api.go" containing:
      """
      package other

      const endpoint = "https://api.x.ai/v1"
      """
    When I run kogen-canon check on the fixture
    Then the exit code is 1
    And check findings are exactly:
      | check                  | location        |
      | go-direct-provider-api | client/api.go:3 |
      | go-direct-provider-api | client/api.go:4 |
    And stdout ends with count lines:
      | go-unconditional-skip: 0 |
      | go-getenv: 0 |
      | go-init: 0 |
      | go-direct-provider-api: 2 |
