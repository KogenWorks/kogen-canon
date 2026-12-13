Feature: Canon rules find Go modules below the repository root
  This feature runs the actual kogen-canon rules and kogen-canon check commands on isolated fixture repositories and compares the rules answer for a nested Go module with the answer for the same module at the root of a control repository.

  Scenario: A Go module under cli selects the same rules in every phase as that module at the root
    Given canon-rules-find-nested-go-modules: the repository file "cli/go.mod" containing:
      """
      module example.com/cli
      go 1.22
      """
    And canon-rules-find-nested-go-modules: the repository file "cli/sleep_test.go" containing:
      """
      package cli
      import ("testing"; "time")
      func TestSleep(t *testing.T) {
      	time.Sleep(10 * time.Millisecond)
      }
      """
    And canon-rules-find-nested-go-modules: the control file "go.mod" containing:
      """
      module example.com/cli
      go 1.22
      """
    And canon-rules-find-nested-go-modules: the control file "sleep_test.go" containing:
      """
      package cli
      import ("testing"; "time")
      func TestSleep(t *testing.T) {
      	time.Sleep(10 * time.Millisecond)
      }
      """
    When canon-rules-find-nested-go-modules: I run kogen-canon check on the repository and kogen-canon rules for build, review and doctor on the repository and on the control repository
    Then canon-rules-find-nested-go-modules: kogen-canon check reports "go-test-fixed-sleep" at "cli/sleep_test.go:4"
    And canon-rules-find-nested-go-modules: the rules answer of every phase for the repository equals the control answer and is not empty
    And canon-rules-find-nested-go-modules: the advertised checks of every phase are the checks counted by kogen-canon check

  Scenario: A Go module several directories deep and a nested package.json select the Go rules only
    Given canon-rules-find-nested-go-modules: the repository file "services/api/cli/go.mod" containing:
      """
      module example.com/api/cli
      go 1.22
      """
    And canon-rules-find-nested-go-modules: the repository file "services/api/cli/package.json" containing:
      """
      {}
      """
    And canon-rules-find-nested-go-modules: the control file "go.mod" containing:
      """
      module example.com/api/cli
      go 1.22
      """
    When canon-rules-find-nested-go-modules: I run kogen-canon check on the repository and kogen-canon rules for build, review and doctor on the repository and on the control repository
    Then canon-rules-find-nested-go-modules: the rules answer of every phase for the repository equals the control answer and is not empty
    And canon-rules-find-nested-go-modules: the advertised checks of every phase are the checks counted by kogen-canon check

  Scenario: A Mix root with a Go module under cli keeps both stacks in the documented order
    Given canon-rules-find-nested-go-modules: the repository file "mix.exs" containing:
      """
      defmodule App.MixProject do
      end
      """
    And canon-rules-find-nested-go-modules: the repository file "cli/go.mod" containing:
      """
      module example.com/cli
      go 1.22
      """
    And canon-rules-find-nested-go-modules: the control file "mix.exs" containing:
      """
      defmodule App.MixProject do
      end
      """
    And canon-rules-find-nested-go-modules: the control file "go.mod" containing:
      """
      module example.com/cli
      go 1.22
      """
    When canon-rules-find-nested-go-modules: I run kogen-canon check on the repository and kogen-canon rules for build, review and doctor on the repository and on the control repository
    Then canon-rules-find-nested-go-modules: the rules answer of every phase for the repository equals the control answer and is not empty
    And canon-rules-find-nested-go-modules: the doctor answer has a line starting with "GT1." before a line starting with "ES1."
    And canon-rules-find-nested-go-modules: the advertised checks of every phase are the checks counted by kogen-canon check

  Scenario: Several Go modules select each entry once
    Given canon-rules-find-nested-go-modules: the repository file "cli/go.mod" containing:
      """
      module example.com/cli
      go 1.22
      """
    And canon-rules-find-nested-go-modules: the repository file "tools/lint/go.mod" containing:
      """
      module example.com/lint
      go 1.22
      """
    And canon-rules-find-nested-go-modules: the repository file "tools/release/go.mod" containing:
      """
      module example.com/release
      go 1.22
      """
    And canon-rules-find-nested-go-modules: the control file "go.mod" containing:
      """
      module example.com/cli
      go 1.22
      """
    When canon-rules-find-nested-go-modules: I run kogen-canon check on the repository and kogen-canon rules for build, review and doctor on the repository and on the control repository
    Then canon-rules-find-nested-go-modules: the rules answer of every phase for the repository equals the control answer and is not empty
    And canon-rules-find-nested-go-modules: the advertised checks of every phase are the checks counted by kogen-canon check

  Scenario: Go manifests in the Git directory and in Mix dependency and build copies select nothing
    Given canon-rules-find-nested-go-modules: the repository file "mix.exs" containing:
      """
      defmodule App.MixProject do
      end
      """
    And canon-rules-find-nested-go-modules: the repository file "deps/libfoo/go.mod" containing:
      """
      module example.com/libfoo
      go 1.22
      """
    And canon-rules-find-nested-go-modules: the repository file "_build/dev/lib/libfoo/go.mod" containing:
      """
      module example.com/libfoo
      go 1.22
      """
    And canon-rules-find-nested-go-modules: the repository file ".git/hooks/go.mod" containing:
      """
      module example.com/hooks
      go 1.22
      """
    And canon-rules-find-nested-go-modules: the control file "mix.exs" containing:
      """
      defmodule App.MixProject do
      end
      """
    When canon-rules-find-nested-go-modules: I run kogen-canon check on the repository and kogen-canon rules for build, review and doctor on the repository and on the control repository
    Then canon-rules-find-nested-go-modules: the rules answer of every phase for the repository equals the control answer and is not empty
    And canon-rules-find-nested-go-modules: the advertised checks of every phase are the checks counted by kogen-canon check

  Scenario: A Go manifest only in the Git directory leaves the repository without a stack
    Given canon-rules-find-nested-go-modules: the repository file ".git/hooks/go.mod" containing:
      """
      module example.com/hooks
      go 1.22
      """
    And canon-rules-find-nested-go-modules: the repository file "README.md" containing:
      """
      Nothing to detect.
      """
    When canon-rules-find-nested-go-modules: I run kogen-canon check on the repository and kogen-canon rules for build, review and doctor on the repository and on the control repository
    Then canon-rules-find-nested-go-modules: the rules answer of every phase for the repository is empty
