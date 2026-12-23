Feature: Canon rules find Mix and Phoenix apps below the repository root
  This feature runs the actual kogen-canon rules and kogen-canon check commands on isolated fixture repositories and compares the rules answer for nested manifests with the answer for the equivalent root manifests of a control repository.

  Scenario: A plain Mix app under apps selects Elixir like a root Mix app
    Given canon-rules-find-nested-mix-apps: the repository file "apps/demo/mix.exs" containing:
      """
      defmodule Demo.MixProject do
      end
      """
    And canon-rules-find-nested-mix-apps: the control file "mix.exs" containing:
      """
      defmodule Demo.MixProject do
      end
      """
    And canon-rules-find-nested-mix-apps: the repository file "apps/demo/go.mod" containing:
      """
      module example.com/demo
      go 1.22
      """
    And canon-rules-find-nested-mix-apps: the repository file "apps/demo/skip_test.go" containing:
      """
      package demo
      import "testing"
      func TestSkip(t *testing.T) {
          t.Skip("later")
      }
      """
    And canon-rules-find-nested-mix-apps: the control file "go.mod" containing:
      """
      module example.com/demo
      go 1.22
      """
    When canon-rules-find-nested-mix-apps: I run kogen-canon check on the repository and kogen-canon rules for build, review and doctor on the repository and on the control repository
    Then canon-rules-find-nested-mix-apps: kogen-canon check reports "go-unconditional-skip" at "apps/demo/skip_test.go:4"
    And canon-rules-find-nested-mix-apps: the rules answer of every phase for the repository equals the control answer and is not empty
    And canon-rules-find-nested-mix-apps: no line of any rules answer for the repository appears twice
    And canon-rules-find-nested-mix-apps: the advertised checks of every phase are the checks counted by kogen-canon check
    And canon-rules-find-nested-mix-apps: the doctor answer has a line starting with "ES1."
    And canon-rules-find-nested-mix-apps: the doctor answer has no line starting with "PS1."

  Scenario: A Phoenix app under apps adds Phoenix and retains Elixir
    Given canon-rules-find-nested-mix-apps: the repository file "apps/demo/mix.exs" containing:
      """
      defmodule Demo.MixProject do
        defp deps, do: [{:phoenix, "~> 1.7"}]
      end
      """
    And canon-rules-find-nested-mix-apps: the control file "mix.exs" containing:
      """
      defmodule Demo.MixProject do
        defp deps, do: [{:phoenix, "~> 1.7"}]
      end
      """
    And canon-rules-find-nested-mix-apps: the repository file "apps/demo/go.mod" containing:
      """
      module example.com/demo
      go 1.22
      """
    And canon-rules-find-nested-mix-apps: the repository file "apps/demo/skip_test.go" containing:
      """
      package demo
      import "testing"
      func TestSkip(t *testing.T) {
          t.Skip("later")
      }
      """
    And canon-rules-find-nested-mix-apps: the control file "go.mod" containing:
      """
      module example.com/demo
      go 1.22
      """
    When canon-rules-find-nested-mix-apps: I run kogen-canon check on the repository and kogen-canon rules for build, review and doctor on the repository and on the control repository
    Then canon-rules-find-nested-mix-apps: kogen-canon check reports "go-unconditional-skip" at "apps/demo/skip_test.go:4"
    And canon-rules-find-nested-mix-apps: the rules answer of every phase for the repository equals the control answer and is not empty
    And canon-rules-find-nested-mix-apps: no line of any rules answer for the repository appears twice
    And canon-rules-find-nested-mix-apps: the advertised checks of every phase are the checks counted by kogen-canon check
    And canon-rules-find-nested-mix-apps: the doctor answer has a line starting with "PS1."
    And canon-rules-find-nested-mix-apps: the doctor answer has a line starting with "ES1."

  Scenario: A Go module before a Phoenix app keeps both stacks
    Given canon-rules-find-nested-mix-apps: the repository file "cli/go.mod" containing:
      """
      module example.com/cli
      go 1.22
      """
    And canon-rules-find-nested-mix-apps: the repository file "web/mix.exs" containing:
      """
      defmodule Demo.MixProject do
        defp deps, do: [{:phoenix, "~> 1.7"}]
      end
      """
    And canon-rules-find-nested-mix-apps: the control file "go.mod" containing:
      """
      module example.com/cli
      go 1.22
      """
    And canon-rules-find-nested-mix-apps: the control file "mix.exs" containing:
      """
      defmodule Demo.MixProject do
        defp deps, do: [{:phoenix, "~> 1.7"}]
      end
      """
    When canon-rules-find-nested-mix-apps: I run kogen-canon check on the repository and kogen-canon rules for build, review and doctor on the repository and on the control repository
    Then canon-rules-find-nested-mix-apps: the rules answer of every phase for the repository equals the control answer and is not empty
    And canon-rules-find-nested-mix-apps: no line of any rules answer for the repository appears twice
    And canon-rules-find-nested-mix-apps: the advertised checks of every phase are the checks counted by kogen-canon check
    And canon-rules-find-nested-mix-apps: the doctor answer has a line starting with "GT1." before a line starting with "PS1."
    And canon-rules-find-nested-mix-apps: the doctor answer has a line starting with "GT1." before a line starting with "ES1."

  Scenario: A Phoenix app before a Go module keeps both stacks
    Given canon-rules-find-nested-mix-apps: the repository file "api/mix.exs" containing:
      """
      defmodule Demo.MixProject do
        defp deps, do: [{:phoenix, "~> 1.7"}]
      end
      """
    And canon-rules-find-nested-mix-apps: the repository file "cli/go.mod" containing:
      """
      module example.com/cli
      go 1.22
      """
    And canon-rules-find-nested-mix-apps: the control file "go.mod" containing:
      """
      module example.com/cli
      go 1.22
      """
    And canon-rules-find-nested-mix-apps: the control file "mix.exs" containing:
      """
      defmodule Demo.MixProject do
        defp deps, do: [{:phoenix, "~> 1.7"}]
      end
      """
    When canon-rules-find-nested-mix-apps: I run kogen-canon check on the repository and kogen-canon rules for build, review and doctor on the repository and on the control repository
    Then canon-rules-find-nested-mix-apps: the rules answer of every phase for the repository equals the control answer and is not empty
    And canon-rules-find-nested-mix-apps: no line of any rules answer for the repository appears twice
    And canon-rules-find-nested-mix-apps: the advertised checks of every phase are the checks counted by kogen-canon check
    And canon-rules-find-nested-mix-apps: the doctor answer has a line starting with "GT1." before a line starting with "PS1."

  Scenario: A Phoenix app declared after a plain Mix app and Go modules is found once
    Given canon-rules-find-nested-mix-apps: the repository file "a-api/mix.exs" containing:
      """
      defmodule Demo.MixProject do
      end
      """
    And canon-rules-find-nested-mix-apps: the repository file "b-cli/go.mod" containing:
      """
      module example.com/cli
      go 1.22
      """
    And canon-rules-find-nested-mix-apps: the repository file "c-tools/go.mod" containing:
      """
      module example.com/tools
      go 1.22
      """
    And canon-rules-find-nested-mix-apps: the repository file "z-web/mix.exs" containing:
      """
      defmodule Demo.MixProject do
        defp deps, do: [{:phoenix, "~> 1.7"}]
      end
      """
    And canon-rules-find-nested-mix-apps: the control file "go.mod" containing:
      """
      module example.com/cli
      go 1.22
      """
    And canon-rules-find-nested-mix-apps: the control file "mix.exs" containing:
      """
      defmodule Demo.MixProject do
        defp deps, do: [{:phoenix, "~> 1.7"}]
      end
      """
    When canon-rules-find-nested-mix-apps: I run kogen-canon check on the repository and kogen-canon rules for build, review and doctor on the repository and on the control repository
    Then canon-rules-find-nested-mix-apps: the rules answer of every phase for the repository equals the control answer and is not empty
    And canon-rules-find-nested-mix-apps: no line of any rules answer for the repository appears twice
    And canon-rules-find-nested-mix-apps: the advertised checks of every phase are the checks counted by kogen-canon check
    And canon-rules-find-nested-mix-apps: the doctor answer has a line starting with "PS1."

  Scenario: A Phoenix app declared before plain Mix apps lists each entry once
    Given canon-rules-find-nested-mix-apps: the repository file "apps/a/mix.exs" containing:
      """
      defmodule Demo.MixProject do
        defp deps, do: [{:phoenix, "~> 1.7"}]
      end
      """
    And canon-rules-find-nested-mix-apps: the repository file "apps/b/mix.exs" containing:
      """
      defmodule Demo.MixProject do
      end
      """
    And canon-rules-find-nested-mix-apps: the repository file "apps/c/mix.exs" containing:
      """
      defmodule Demo.MixProject do
      end
      """
    And canon-rules-find-nested-mix-apps: the control file "mix.exs" containing:
      """
      defmodule Demo.MixProject do
        defp deps, do: [{:phoenix, "~> 1.7"}]
      end
      """
    When canon-rules-find-nested-mix-apps: I run kogen-canon check on the repository and kogen-canon rules for build, review and doctor on the repository and on the control repository
    Then canon-rules-find-nested-mix-apps: the rules answer of every phase for the repository equals the control answer and is not empty
    And canon-rules-find-nested-mix-apps: no line of any rules answer for the repository appears twice
    And canon-rules-find-nested-mix-apps: no phase advertises a check and kogen-canon check prints nothing
    And canon-rules-find-nested-mix-apps: the doctor answer has a line starting with "PS1."

  Scenario: Mix manifests in dependency and build copies and in the Git directory select nothing more
    Given canon-rules-find-nested-mix-apps: the repository file "web/mix.exs" containing:
      """
      defmodule Demo.MixProject do
      end
      """
    And canon-rules-find-nested-mix-apps: the repository file "web/deps/libfoo/mix.exs" containing:
      """
      defmodule Demo.MixProject do
        defp deps, do: [{:phoenix, "~> 1.7"}]
      end
      """
    And canon-rules-find-nested-mix-apps: the repository file "web/_build/dev/lib/libfoo/mix.exs" containing:
      """
      defmodule Demo.MixProject do
        defp deps, do: [{:phoenix, "~> 1.7"}]
      end
      """
    And canon-rules-find-nested-mix-apps: the repository file ".git/hooks/mix.exs" containing:
      """
      defmodule Demo.MixProject do
        defp deps, do: [{:phoenix, "~> 1.7"}]
      end
      """
    And canon-rules-find-nested-mix-apps: the control file "mix.exs" containing:
      """
      defmodule Demo.MixProject do
      end
      """
    When canon-rules-find-nested-mix-apps: I run kogen-canon check on the repository and kogen-canon rules for build, review and doctor on the repository and on the control repository
    Then canon-rules-find-nested-mix-apps: the rules answer of every phase for the repository equals the control answer and is not empty
    And canon-rules-find-nested-mix-apps: no line of any rules answer for the repository appears twice
    And canon-rules-find-nested-mix-apps: no phase advertises a check and kogen-canon check prints nothing
    And canon-rules-find-nested-mix-apps: the doctor answer has a line starting with "ES1."
    And canon-rules-find-nested-mix-apps: the doctor answer has no line starting with "PS1."

  Scenario: Manifests only in excluded directories and a nested package.json leave the repository without a stack
    Given canon-rules-find-nested-mix-apps: the repository file ".git/hooks/mix.exs" containing:
      """
      defmodule Demo.MixProject do
        defp deps, do: [{:phoenix, "~> 1.7"}]
      end
      """
    And canon-rules-find-nested-mix-apps: the repository file ".git/hooks/go.mod" containing:
      """
      module example.com/cli
      go 1.22
      """
    And canon-rules-find-nested-mix-apps: the repository file "web/package.json" containing:
      """
      {}
      """
    And canon-rules-find-nested-mix-apps: the repository file "README.md" containing:
      """
      Nothing to detect.
      """
    When canon-rules-find-nested-mix-apps: I run kogen-canon check on the repository and kogen-canon rules for build, review and doctor on the repository and on the control repository
    Then canon-rules-find-nested-mix-apps: the rules answer of every phase for the repository is empty

  Scenario: A root package.json and a nested Phoenix app select static-site, Phoenix and Elixir
    Given canon-rules-find-nested-mix-apps: the repository file "package.json" containing:
      """
      {}
      """
    And canon-rules-find-nested-mix-apps: the repository file "web/mix.exs" containing:
      """
      defmodule Demo.MixProject do
        defp deps, do: [{:phoenix, "~> 1.7"}]
      end
      """
    And canon-rules-find-nested-mix-apps: the control file "package.json" containing:
      """
      {}
      """
    And canon-rules-find-nested-mix-apps: the control file "mix.exs" containing:
      """
      defmodule Demo.MixProject do
        defp deps, do: [{:phoenix, "~> 1.7"}]
      end
      """
    When canon-rules-find-nested-mix-apps: I run kogen-canon check on the repository and kogen-canon rules for build, review and doctor on the repository and on the control repository
    Then canon-rules-find-nested-mix-apps: the rules answer of every phase for the repository equals the control answer and is not empty
    And canon-rules-find-nested-mix-apps: no line of any rules answer for the repository appears twice
    And canon-rules-find-nested-mix-apps: no phase advertises a check and kogen-canon check prints nothing
    And canon-rules-find-nested-mix-apps: the doctor answer has a line starting with "PS1."

  Scenario: A link to the repository root finds nested Mix and Go manifests
    Given canon-rules-find-nested-mix-apps: the repository file "cli/go.mod" containing:
      """
      module example.com/cli
      go 1.22
      """
    And canon-rules-find-nested-mix-apps: the repository file "web/mix.exs" containing:
      """
      defmodule Demo.MixProject do
        defp deps, do: [{:phoenix, "~> 1.7"}]
      end
      """
    And canon-rules-find-nested-mix-apps: the control file "go.mod" containing:
      """
      module example.com/cli
      go 1.22
      """
    And canon-rules-find-nested-mix-apps: the control file "mix.exs" containing:
      """
      defmodule Demo.MixProject do
        defp deps, do: [{:phoenix, "~> 1.7"}]
      end
      """
    When canon-rules-find-nested-mix-apps: I run kogen-canon check on the repository and kogen-canon rules for build, review and doctor on a link to the repository and on the control repository
    Then canon-rules-find-nested-mix-apps: the rules answer of every phase for the repository equals the control answer and is not empty
    And canon-rules-find-nested-mix-apps: no line of any rules answer for the repository appears twice
    And canon-rules-find-nested-mix-apps: the advertised checks of every phase are the checks counted by kogen-canon check
    And canon-rules-find-nested-mix-apps: the doctor answer has a line starting with "PS1."

  Scenario: A link inside the repository to another tree is not followed
    Given canon-rules-find-nested-mix-apps: the repository file "mix.exs" containing:
      """
      defmodule Demo.MixProject do
      end
      """
    And canon-rules-find-nested-mix-apps: the outside file "app/mix.exs" containing:
      """
      defmodule Demo.MixProject do
        defp deps, do: [{:phoenix, "~> 1.7"}]
      end
      """
    And canon-rules-find-nested-mix-apps: the outside file "app/go.mod" containing:
      """
      module example.com/cli
      go 1.22
      """
    And canon-rules-find-nested-mix-apps: the repository link "shared" points to the outside tree
    And canon-rules-find-nested-mix-apps: the control file "mix.exs" containing:
      """
      defmodule Demo.MixProject do
      end
      """
    When canon-rules-find-nested-mix-apps: I run kogen-canon check on the repository and kogen-canon rules for build, review and doctor on the repository and on the control repository
    Then canon-rules-find-nested-mix-apps: the rules answer of every phase for the repository equals the control answer and is not empty
    And canon-rules-find-nested-mix-apps: no line of any rules answer for the repository appears twice
    And canon-rules-find-nested-mix-apps: no phase advertises a check and kogen-canon check prints nothing
    And canon-rules-find-nested-mix-apps: the doctor answer has no line starting with "PS1."
    And canon-rules-find-nested-mix-apps: the doctor answer has no line starting with "GT1."
