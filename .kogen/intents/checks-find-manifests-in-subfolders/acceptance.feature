Feature: Find manifests in subfolders
  This feature runs kogen-canon check on fixture repositories whose manifests sit in subfolders or at the root.

  Scenario: go.mod only in cli runs the Go checks on the files under cli
    Given checks-find-manifests-in-subfolders: a repository file "cli/go.mod" containing:
      """
      module example.com/studio/cli

      go 1.22
      """
    And checks-find-manifests-in-subfolders: a repository file "cli/wait_test.go" containing:
      """
      package cli

      import "time"

      func wait() {
          time.Sleep(time.Second)
      }
      """
    And checks-find-manifests-in-subfolders: a repository file "cli/skip_test.go" containing:
      """
      package cli

      func skip(t interface{ Skip(...any) }) {
          t.Skip("later")
      }
      """
    And checks-find-manifests-in-subfolders: a repository file "scripts/wait_test.go" containing:
      """
      package scripts

      import "time"

      func wait() {
          time.Sleep(time.Second)
      }
      """
    When checks-find-manifests-in-subfolders: I run the check command on the repository
    Then checks-find-manifests-in-subfolders: the findings are exactly:
      | go-test-fixed-sleep cli/wait_test.go:6 |
      | go-unconditional-skip cli/skip_test.go:4 |
    And checks-find-manifests-in-subfolders: the output contains the line "go-test-fixed-sleep: 1"
    And checks-find-manifests-in-subfolders: the output contains the line "go-unconditional-skip: 1"
    And checks-find-manifests-in-subfolders: the output has no line starting with "exunit-serial-without-reason"
    And checks-find-manifests-in-subfolders: the exit code is 1

  Scenario: a manifest in a deeply nested folder is found
    Given checks-find-manifests-in-subfolders: a repository file "services/billing/api/internal/worker/go.mod" containing:
      """
      module example.com/worker

      go 1.22
      """
    And checks-find-manifests-in-subfolders: a repository file "services/billing/api/internal/worker/pkg/wait_test.go" containing:
      """
      package pkg

      import "time"

      func wait() {
          time.Sleep(time.Second)
      }
      """
    When checks-find-manifests-in-subfolders: I run the check command on the repository
    Then checks-find-manifests-in-subfolders: the findings are exactly:
      | go-test-fixed-sleep services/billing/api/internal/worker/pkg/wait_test.go:6 |
    And checks-find-manifests-in-subfolders: the output contains the line "go-test-fixed-sleep: 1"
    And checks-find-manifests-in-subfolders: the exit code is 1

  Scenario: go.mod in one subfolder and mix.exs in another run their own stack's checks
    Given checks-find-manifests-in-subfolders: a repository file "cli/go.mod" containing:
      """
      module example.com/studio/cli

      go 1.22
      """
    And checks-find-manifests-in-subfolders: a repository file "cli/wait_test.go" containing:
      """
      package cli

      import "time"

      func wait() {
          time.Sleep(time.Second)
      }
      """
    And checks-find-manifests-in-subfolders: a repository file "cli/lib/app/worker.ex" containing:
      """
      defmodule App.Worker do
        def url do
          System.get_env("WORKER_URL")
        end
      end
      """
    And checks-find-manifests-in-subfolders: a repository file "web/mix.exs" containing:
      """
      defmodule Web.MixProject do
      end
      """
    And checks-find-manifests-in-subfolders: a repository file "web/test/serial_test.exs" containing:
      """
      defmodule Web.SerialTest do
        use ExUnit.Case

        test "serial" do
          assert true
        end
      end
      """
    And checks-find-manifests-in-subfolders: a repository file "web/test/listed_test.exs" containing:
      """
      defmodule Web.ListedTest do
        use ExUnit.Case

        test "listed" do
          assert true
        end
      end
      """
    And checks-find-manifests-in-subfolders: a repository file "web/test/serial_reasons.txt" containing:
      """
      test/listed_test.exs needs global state
      """
    And checks-find-manifests-in-subfolders: a repository file "web/lib/app/worker.ex" containing:
      """
      defmodule App.Worker do
        def url do
          System.get_env("WORKER_URL")
        end
      end
      """
    And checks-find-manifests-in-subfolders: a repository file "web/wait_test.go" containing:
      """
      package web

      import "time"

      func wait() {
          time.Sleep(time.Second)
      }
      """
    When checks-find-manifests-in-subfolders: I run the check command on the repository
    Then checks-find-manifests-in-subfolders: the findings are exactly:
      | go-test-fixed-sleep cli/wait_test.go:6 |
      | exunit-serial-without-reason web/test/serial_test.exs:2 |
      | elixir-env-in-lib web/lib/app/worker.ex:3 |
    And checks-find-manifests-in-subfolders: the output contains the line "go-test-fixed-sleep: 1"
    And checks-find-manifests-in-subfolders: the output contains the line "exunit-serial-without-reason: 1"
    And checks-find-manifests-in-subfolders: the output contains the line "elixir-env-in-lib: 1"
    And checks-find-manifests-in-subfolders: the exit code is 1

  Scenario: manifests at the root behave as before
    Given checks-find-manifests-in-subfolders: a repository file "go.mod" containing:
      """
      module example.com/root

      go 1.22
      """
    And checks-find-manifests-in-subfolders: a repository file "pkg/wait_test.go" containing:
      """
      package pkg

      import "time"

      func wait() {
          time.Sleep(time.Second)
      }
      """
    And checks-find-manifests-in-subfolders: a repository file "mix.exs" containing:
      """
      defmodule Root.MixProject do
      end
      """
    And checks-find-manifests-in-subfolders: a repository file "test/serial_test.exs" containing:
      """
      defmodule Root.SerialTest do
        use ExUnit.Case

        test "serial" do
          assert true
        end
      end
      """
    And checks-find-manifests-in-subfolders: a repository file "test/listed_test.exs" containing:
      """
      defmodule Root.ListedTest do
        use ExUnit.Case

        test "listed" do
          assert true
        end
      end
      """
    And checks-find-manifests-in-subfolders: a repository file "test/serial_reasons.txt" containing:
      """
      test/listed_test.exs needs global state
      """
    And checks-find-manifests-in-subfolders: a repository file "lib/root/worker.ex" containing:
      """
      defmodule Root.Worker do
        def url do
          System.get_env("WORKER_URL")
        end
      end
      """
    When checks-find-manifests-in-subfolders: I run the check command on the repository
    Then checks-find-manifests-in-subfolders: the findings are exactly:
      | go-test-fixed-sleep pkg/wait_test.go:6 |
      | exunit-serial-without-reason test/serial_test.exs:2 |
      | elixir-env-in-lib lib/root/worker.ex:3 |
    And checks-find-manifests-in-subfolders: the output contains the line "go-test-fixed-sleep: 1"
    And checks-find-manifests-in-subfolders: the output contains the line "exunit-serial-without-reason: 1"
    And checks-find-manifests-in-subfolders: the output contains the line "elixir-env-in-lib: 1"
    And checks-find-manifests-in-subfolders: the exit code is 1

  Scenario: Existing checks
    Then checks-find-manifests-in-subfolders: the project's configured checks pass
