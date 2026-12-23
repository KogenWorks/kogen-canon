Feature: kogen-canon check reports canon problems in a repository
  This feature runs the built kogen-canon command on fixture repositories and
  observes its output lines and exit code.

  Scenario: Go findings
    Given kogen-canon-check-command: a repository file "go.mod" containing:
      """
      module example.com/sample

      go 1.22
      """
    And kogen-canon-check-command: a repository file "skip_test.go" containing:
      """
      package sample

      import "testing"

      func TestAlwaysSkipped(t *testing.T) {
          t.Skip("not now")
      }

      func TestSkipInShortMode(t *testing.T) {
          if testing.Short() {
              t.Skip("short mode")
          }
      }
      """
    When kogen-canon-check-command: I run kogen-canon check on the repository
    Then kogen-canon-check-command: the findings are exactly:
      | check                 | location       |
      | go-unconditional-skip | skip_test.go:6 |
    And kogen-canon-check-command: the count for "go-unconditional-skip" is 1 and follows every finding
    And kogen-canon-check-command: the exit code is 1

  Scenario: Go tests without a go.mod
    Given kogen-canon-check-command: a repository file "mix.exs" containing:
      """
      defmodule App.MixProject do
      end
      """
    And kogen-canon-check-command: a repository file "legacy_test.go" containing:
      """
      package legacy

      import "testing"

      func TestLegacy(t *testing.T) {
          t.Skip("no go.mod here, so the Go checks do not apply")
      }
      """
    When kogen-canon-check-command: I run kogen-canon check on the repository
    Then kogen-canon-check-command: the output lists no findings
    And kogen-canon-check-command: the exit code is 0

  Scenario: Clean repository
    Given kogen-canon-check-command: a repository file "go.mod" containing:
      """
      module example.com/clean

      go 1.22
      """
    And kogen-canon-check-command: a repository file "short_test.go" containing:
      """
      package clean

      import "testing"

      func TestShort(t *testing.T) {
          if testing.Short() {
              t.Skip("short mode")
          }
      }
      """
    When kogen-canon-check-command: I run kogen-canon check on the repository
    Then kogen-canon-check-command: the output lists no findings
    And kogen-canon-check-command: the exit code is 0

  Scenario: Every finding in one run
    Given kogen-canon-check-command: a repository file "go.mod" containing:
      """
      module example.com/all

      go 1.22
      """
    And kogen-canon-check-command: a repository file "all_test.go" containing:
      """
      package all

      import "testing"

      func TestAlwaysSkipped(t *testing.T) {
          t.Skip("not now")
      }
      """
    And kogen-canon-check-command: a repository file "library/register.go" containing:
      """
      package library

      import "database/sql"

      func init() {
          sql.Register("custom", nil)
      }
      """
    When kogen-canon-check-command: I run kogen-canon check on the repository
    Then kogen-canon-check-command: the findings are exactly:
      | check                 | location              |
      | go-unconditional-skip | all_test.go:6         |
      | go-init               | library/register.go:5 |
    And kogen-canon-check-command: the count for "go-unconditional-skip" is 1 and follows every finding
    And kogen-canon-check-command: the count for "go-init" is 1 and follows every finding
    And kogen-canon-check-command: the exit code is 1
    And kogen-canon-check-command: each check has one INDEX.tsv line and is named in its stack's checks file:
      | check                 | stack |
      | go-unconditional-skip | go    |
      | go-init               | go    |

  Scenario: Existing checks
    Then kogen-canon-check-command: the project's configured checks pass
