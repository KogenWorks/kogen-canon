Feature: Report Go environment and init problems
  This feature checks Go source through the actual command, with allowed cases beside problems.

  Scenario: Environment reads and import side effects alongside other coded checks
    Given canon-checks-go-getenv-go-init: a repository file "go.mod" containing:
      """
      module example.com/sample
      go 1.22
      """
    And canon-checks-go-getenv-go-init: a repository file "server/handler.go" containing:
      """
      package server
      import ("net/http"; "os")
      func Handle(w http.ResponseWriter, r *http.Request) {
          w.Write([]byte(os.Getenv("SERVICE_URL")))
      }
      """
    And canon-checks-go-getenv-go-init: a repository file "config/config.go" containing:
      """
      package config
      import "os"
      func Load() string { return os.Getenv("SERVICE_URL") }
      """
    And canon-checks-go-getenv-go-init: a repository file "library/register.go" containing:
      """
      package library
      import "database/sql"
      func init() {
          sql.Register("custom", nil)
      }
      """
    And canon-checks-go-getenv-go-init: a repository file "library/tables.go" containing:
      """
      package library
      var table [2]int
      func init() {
          for i := range table { table[i] = i * i }
      }
      """
    And canon-checks-go-getenv-go-init: a repository file "old_test.go" containing:
      """
      package sample
      import ("testing"; "time")
      func TestOld(t *testing.T) {
          time.Sleep(time.Second)
          t.Skip("later")
      }
      """
    When canon-checks-go-getenv-go-init: I run the check command
    Then canon-checks-go-getenv-go-init: the findings are exactly:
      | go-getenv server/handler.go:4 |
      | go-init library/register.go:3 |
      | go-test-fixed-sleep old_test.go:4 |
      | go-unconditional-skip old_test.go:5 |
    And canon-checks-go-getenv-go-init: the exit code is 1
    And canon-checks-go-getenv-go-init: the output contains the line "go-getenv: 1"
    And canon-checks-go-getenv-go-init: the output contains the line "go-init: 1"
    And canon-checks-go-getenv-go-init: each check has one index row and is documented:
      | go-getenv |
      | go-init |

  Scenario: Backend selection, test-only variables and global hooks
    Given canon-checks-go-getenv-go-init: a repository file "go.mod" containing:
      """
      module example.com/sample
      go 1.22
      """
    And canon-checks-go-getenv-go-init: a repository file "backend/backend.go" containing:
      """
      package backend
      import "os"
      func SelectBackend() string {
          if backend, ok := os.LookupEnv("BACKEND"); ok { return backend }
          return "default"
      }
      """
    And canon-checks-go-getenv-go-init: a repository file "service/service.go" containing:
      """
      package service
      import "os"
      func Run() {
          if os.Getenv("TEST_ONLY_DISABLE_AUTH") == "1" { return }
      }
      """
    And canon-checks-go-getenv-go-init: a repository file "logging/hook.go" containing:
      """
      package logging
      import "log"
      func init() {
          log.SetFlags(0)
      }
      """
    When canon-checks-go-getenv-go-init: I run the check command
    Then canon-checks-go-getenv-go-init: the findings are exactly:
      | go-getenv backend/backend.go:4 |
      | go-getenv service/service.go:4 |
      | go-init logging/hook.go:3 |
    And canon-checks-go-getenv-go-init: the exit code is 1

  Scenario: Clean repository includes legitimate environment reads and init setup
    Given canon-checks-go-getenv-go-init: a repository file "go.mod" containing:
      """
      module example.com/clean
      go 1.22
      """
    And canon-checks-go-getenv-go-init: a repository file "config/config.go" containing:
      """
      package config
      import "os"
      func Load() (string, bool) { return os.LookupEnv("SERVICE_URL") }
      """
    And canon-checks-go-getenv-go-init: a repository file "cmd/release/main.go" containing:
      """
      package main
      import "os"
      func main() { _ = os.Getenv("RELEASE_VERSION") }
      """
    And canon-checks-go-getenv-go-init: a repository file "testdata/harness/main.go" containing:
      """
      package main
      import ("log"; "os")
      func init() { log.SetFlags(0) }
      func main() { _ = os.Getenv("HARNESS_MODE") }
      """
    And canon-checks-go-getenv-go-init: a repository file "library/tables.go" containing:
      """
      package library
      var squares [2]int
      func init() { for i := range squares { squares[i] = i * i } }
      """
    When canon-checks-go-getenv-go-init: I run the check command
    Then canon-checks-go-getenv-go-init: there are no findings
    And canon-checks-go-getenv-go-init: the exit code is 0
    And canon-checks-go-getenv-go-init: the output contains the line "go-getenv: 0"
    And canon-checks-go-getenv-go-init: the output contains the line "go-init: 0"

  Scenario: Rules command advertises both check counts
    Given canon-checks-go-getenv-go-init: a repository file "go.mod" containing:
      """
      module example.com/clean
      go 1.22
      """
    When canon-checks-go-getenv-go-init: I run the rules command for build
    Then canon-checks-go-getenv-go-init: the output contains the line "Check: go-getenv (19 real problems)"
    And canon-checks-go-getenv-go-init: the output contains the line "Check: go-init (8 real problems)"
    And canon-checks-go-getenv-go-init: the exit code is 0
