Feature: kogen-canon check reports canon problems in a repository
  This feature runs the built kogen-canon command on fixture repositories and
  observes its output lines and exit code.

  Scenario: Go findings
    Given kogen-canon-check-command: a repository file "go.mod" containing:
      """
      module example.com/sample

      go 1.22
      """
    And kogen-canon-check-command: a repository file "sleep_test.go" containing:
      """
      package sample

      import (
          "testing"
          "time"
      )

      func TestFixedSleep(t *testing.T) {
          time.Sleep(10 * time.Millisecond)
      }

      func TestPollingLoop(t *testing.T) {
          for i := 0; i < 50; i++ {
              if ready() {
                  return
              }
              time.Sleep(10 * time.Millisecond)
          }
      }

      func ready() bool { return true }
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
    And kogen-canon-check-command: a repository file "lib/app/worker.ex" containing:
      """
      defmodule App.Worker do
        def url, do: System.get_env("WORKER_URL")
      end
      """
    When kogen-canon-check-command: I run kogen-canon check on the repository
    Then kogen-canon-check-command: the findings are exactly:
      | check                 | location        |
      | go-test-fixed-sleep   | sleep_test.go:9 |
      | go-unconditional-skip | skip_test.go:6  |
    And kogen-canon-check-command: the count for "go-test-fixed-sleep" is 1 and follows every finding
    And kogen-canon-check-command: the count for "go-unconditional-skip" is 1 and follows every finding
    And kogen-canon-check-command: the exit code is 1

  Scenario: Elixir findings
    Given kogen-canon-check-command: a repository file "mix.exs" containing:
      """
      defmodule App.MixProject do
      end
      """
    And kogen-canon-check-command: a repository file "test/slow_test.exs" containing:
      """
      defmodule App.SlowTest do
        use ExUnit.Case, async: false

        test "slow" do
          assert true
        end
      end
      """
    And kogen-canon-check-command: a repository file "test/listed_test.exs" containing:
      """
      defmodule App.ListedTest do
        use ExUnit.Case, async: false

        test "listed" do
          assert true
        end
      end
      """
    And kogen-canon-check-command: a repository file "test/serial_reasons.txt" containing:
      """
      test/listed_test.exs
      """
    And kogen-canon-check-command: a repository file "test/fast_test.exs" containing:
      """
      defmodule App.FastTest do
        use ExUnit.Case, async: true

        test "fast" do
          assert true
        end
      end
      """
    And kogen-canon-check-command: a repository file "lib/app/worker.ex" containing:
      """
      defmodule App.Worker do
        def url do
          System.get_env("WORKER_URL")
        end
      end
      """
    And kogen-canon-check-command: a repository file "lib/app/config.ex" containing:
      """
      defmodule App.Config do
        def url do
          System.get_env("APP_URL")
        end
      end
      """
    And kogen-canon-check-command: a repository file "legacy_test.go" containing:
      """
      package legacy

      import (
          "testing"
          "time"
      )

      func TestLegacy(t *testing.T) {
          time.Sleep(time.Second)
          t.Skip("no go.mod here, so the Go checks do not apply")
      }
      """
    When kogen-canon-check-command: I run kogen-canon check on the repository
    Then kogen-canon-check-command: the findings are exactly:
      | check                        | location             |
      | exunit-serial-without-reason | test/slow_test.exs:2 |
      | elixir-env-in-lib            | lib/app/worker.ex:3  |
    And kogen-canon-check-command: the count for "exunit-serial-without-reason" is 1 and follows every finding
    And kogen-canon-check-command: the count for "elixir-env-in-lib" is 1 and follows every finding
    And kogen-canon-check-command: the exit code is 1

  Scenario: Clean repository
    Given kogen-canon-check-command: a repository file "go.mod" containing:
      """
      module example.com/clean

      go 1.22
      """
    And kogen-canon-check-command: a repository file "poll_test.go" containing:
      """
      package clean

      import (
          "testing"
          "time"
      )

      func TestPolling(t *testing.T) {
          for !ready() {
              time.Sleep(10 * time.Millisecond)
          }
          if testing.Short() {
              t.Skip("short mode")
          }
      }

      func ready() bool { return true }
      """
    And kogen-canon-check-command: a repository file "mix.exs" containing:
      """
      defmodule Clean.MixProject do
      end
      """
    And kogen-canon-check-command: a repository file "test/fast_test.exs" containing:
      """
      defmodule Clean.FastTest do
        use ExUnit.Case, async: true

        test "fast" do
          assert true
        end
      end
      """
    And kogen-canon-check-command: a repository file "lib/clean/release.ex" containing:
      """
      defmodule Clean.Release do
        def env do
          Mix.env()
        end
      end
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

      import (
          "testing"
          "time"
      )

      func TestFixedSleep(t *testing.T) {
          time.Sleep(10 * time.Millisecond)
      }

      func TestAlwaysSkipped(t *testing.T) {
          t.Skip("not now")
      }
      """
    And kogen-canon-check-command: a repository file "mix.exs" containing:
      """
      defmodule All.MixProject do
      end
      """
    And kogen-canon-check-command: a repository file "test/serial_test.exs" containing:
      """
      defmodule All.SerialTest do
        use ExUnit.Case

        test "serial" do
          assert true
        end
      end
      """
    And kogen-canon-check-command: a repository file "lib/all/worker.ex" containing:
      """
      defmodule All.Worker do
        def env, do: Mix.env()
      end
      """
    When kogen-canon-check-command: I run kogen-canon check on the repository
    Then kogen-canon-check-command: the findings are exactly:
      | check                        | location               |
      | go-test-fixed-sleep          | all_test.go:9          |
      | go-unconditional-skip        | all_test.go:13         |
      | exunit-serial-without-reason | test/serial_test.exs:2 |
      | elixir-env-in-lib            | lib/all/worker.ex:2    |
    And kogen-canon-check-command: the count for "go-test-fixed-sleep" is 1 and follows every finding
    And kogen-canon-check-command: the count for "go-unconditional-skip" is 1 and follows every finding
    And kogen-canon-check-command: the count for "exunit-serial-without-reason" is 1 and follows every finding
    And kogen-canon-check-command: the count for "elixir-env-in-lib" is 1 and follows every finding
    And kogen-canon-check-command: the exit code is 1
    And kogen-canon-check-command: each check has one INDEX.tsv line and is named in its stack's checks file:
      | check                        | stack  |
      | go-test-fixed-sleep          | go     |
      | go-unconditional-skip        | go     |
      | exunit-serial-without-reason | elixir |
      | elixir-env-in-lib            | elixir |

  Scenario: Existing checks
    Then kogen-canon-check-command: the project's configured checks pass
