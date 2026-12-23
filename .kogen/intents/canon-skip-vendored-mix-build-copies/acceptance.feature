Feature: Git internals, Mix dependency trees and Mix build copies are not checked
  This feature keeps third-party and generated files out of the code checks, while authored Go tests elsewhere stay checked.

  Scenario: An empty Mix project with a dependency, its build copy and ignored Git copy is clean
    Given canon-skip-vendored-mix-build-copies: the repository file "mix.exs" contains:
      """
      defmodule Sample.MixProject do
        use Mix.Project
        def project, do: [app: :sample, version: "0.1.0"]
      end
      """
    And canon-skip-vendored-mix-build-copies: the repository file "deps/libfoo/mix.exs" contains:
      """
      defmodule Libfoo.MixProject do
        use Mix.Project
        def project, do: [app: :libfoo, version: "1.0.0"]
      end
      """
    And canon-skip-vendored-mix-build-copies: the repository file "go.mod" contains:
      """
      module sample
      """
    And canon-skip-vendored-mix-build-copies: the repository files "deps/libfoo/later_test.go, _build/dev/lib/libfoo/later_test.go, .git/ignored/later_test.go" contain:
      """
      package libfoo
      import "testing"
      func TestLater(t *testing.T) {
          t.Skip("later")
      }
      """
    When canon-skip-vendored-mix-build-copies: I run the check command
    Then canon-skip-vendored-mix-build-copies: the check finished with exit code 0
    And canon-skip-vendored-mix-build-copies: there are no findings
    And canon-skip-vendored-mix-build-copies: the count line of go-unconditional-skip reports 0

  Scenario: A Mix root nested in an owning repository skips its own dependency and build copies
    Given canon-skip-vendored-mix-build-copies: the repository file "go.mod" contains:
      """
      module sample
      """
    And canon-skip-vendored-mix-build-copies: the repository file "services/billing/mix.exs" contains:
      """
      defmodule Billing.MixProject do
        use Mix.Project
        def project, do: [app: :billing, version: "0.1.0"]
      end
      """
    And canon-skip-vendored-mix-build-copies: the repository file "services/billing/deps/libfoo/mix.exs" contains:
      """
      defmodule Libfoo.MixProject do
        use Mix.Project
        def project, do: [app: :libfoo, version: "1.0.0"]
      end
      """
    And canon-skip-vendored-mix-build-copies: the repository files "services/billing/deps/libfoo/later_test.go, services/billing/_build/dev/lib/libfoo/later_test.go, .git/modules/billing/later_test.go" contain:
      """
      package libfoo
      import "testing"
      func TestLater(t *testing.T) {
          t.Skip("later")
      }
      """
    When canon-skip-vendored-mix-build-copies: I run the check command
    Then canon-skip-vendored-mix-build-copies: the check finished with exit code 0
    And canon-skip-vendored-mix-build-copies: there are no findings
    And canon-skip-vendored-mix-build-copies: the count line of go-unconditional-skip reports 0

  Scenario: Authored umbrella apps are still checked beside a dependency tree and build copies
    Given canon-skip-vendored-mix-build-copies: the repository file "mix.exs" contains:
      """
      defmodule Umbrella.MixProject do
        use Mix.Project
        def project, do: [apps_path: "apps"]
      end
      """
    And canon-skip-vendored-mix-build-copies: the repository file "apps/web/mix.exs" contains:
      """
      defmodule Web.MixProject do
        use Mix.Project
        def project, do: [app: :web, version: "0.1.0"]
      end
      """
    And canon-skip-vendored-mix-build-copies: the repository file "apps/core/mix.exs" contains:
      """
      defmodule Core.MixProject do
        use Mix.Project
        def project, do: [app: :core, version: "0.1.0"]
      end
      """
    And canon-skip-vendored-mix-build-copies: the repository file "deps/libfoo/mix.exs" contains:
      """
      defmodule Libfoo.MixProject do
        use Mix.Project
        def project, do: [app: :libfoo, version: "1.0.0"]
      end
      """
    And canon-skip-vendored-mix-build-copies: the repository file "go.mod" contains:
      """
      module sample
      """
    And canon-skip-vendored-mix-build-copies: the repository files "apps/web/later_test.go, apps/core/later_test.go, deps/libfoo/later_test.go, _build/dev/lib/libfoo/later_test.go, .git/ignored/later_test.go" contain:
      """
      package later
      import "testing"
      func TestLater(t *testing.T) {
          t.Skip("later")
      }
      """
    When canon-skip-vendored-mix-build-copies: I run the check command
    Then canon-skip-vendored-mix-build-copies: the check finished with exit code 1
    And canon-skip-vendored-mix-build-copies: the findings are exactly, in this order:
      """
      go-unconditional-skip apps/core/later_test.go:4 t.Skip outside an if statement
      go-unconditional-skip apps/web/later_test.go:4 t.Skip outside an if statement
      """
    And canon-skip-vendored-mix-build-copies: the count line of go-unconditional-skip reports 2

  Scenario: Similarly named directories outside the Mix root's own dependency and build directories stay checked
    Given canon-skip-vendored-mix-build-copies: the repository file "services/app/mix.exs" contains:
      """
      defmodule App.MixProject do
        use Mix.Project
        def project, do: [app: :app, version: "0.1.0"]
      end
      """
    And canon-skip-vendored-mix-build-copies: the repository file "go.mod" contains:
      """
      module sample
      """
    And canon-skip-vendored-mix-build-copies: the repository files "deps/a_test.go, _build/b_test.go, .gitops/c_test.go, services/app/lib/deps/d_test.go, .git/e_test.go" contain:
      """
      package later
      import "testing"
      func TestLater(t *testing.T) {
          t.Skip("later")
      }
      """
    When canon-skip-vendored-mix-build-copies: I run the check command
    Then canon-skip-vendored-mix-build-copies: the check finished with exit code 1
    And canon-skip-vendored-mix-build-copies: the findings are exactly, in this order:
      """
      go-unconditional-skip .gitops/c_test.go:4 t.Skip outside an if statement
      go-unconditional-skip _build/b_test.go:4 t.Skip outside an if statement
      go-unconditional-skip deps/a_test.go:4 t.Skip outside an if statement
      go-unconditional-skip services/app/lib/deps/d_test.go:4 t.Skip outside an if statement
      """
    And canon-skip-vendored-mix-build-copies: the count line of go-unconditional-skip reports 4
