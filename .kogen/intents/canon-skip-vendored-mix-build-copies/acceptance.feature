Feature: Git internals, Mix dependency trees and Mix build copies are not checked
  This feature keeps third-party and generated files out of the code checks and the repeated-code check, while authored Elixir source and ordinary source elsewhere stay checked.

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
    And canon-skip-vendored-mix-build-copies: the repository files "deps/libfoo/lib/libfoo.ex, _build/dev/lib/libfoo/lib/libfoo.ex, .git/ignored/libfoo.ex, .git/ignored/libfoo_again.ex" contain:
      """
      defmodule Libfoo.Client do
        def endpoint do
          System.get_env("LIBFOO_URL")
        end
        def timeout do
          System.get_env("LIBFOO_TIMEOUT")
        end
      end
      """
    When canon-skip-vendored-mix-build-copies: I run the check command
    Then canon-skip-vendored-mix-build-copies: the check finished with exit code 0
    And canon-skip-vendored-mix-build-copies: there are no findings
    And canon-skip-vendored-mix-build-copies: the count line of elixir-env-in-lib reports 0
    And canon-skip-vendored-mix-build-copies: the count line of duplicate-code-block reports 0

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
    And canon-skip-vendored-mix-build-copies: the repository files "services/billing/deps/libfoo/lib/libfoo.ex, services/billing/_build/dev/lib/libfoo/lib/libfoo.ex, .git/modules/billing/libfoo.ex, .git/modules/billing/libfoo_again.ex" contain:
      """
      defmodule Libfoo.Client do
        def endpoint do
          System.get_env("LIBFOO_URL")
        end
        def timeout do
          System.get_env("LIBFOO_TIMEOUT")
        end
      end
      """
    When canon-skip-vendored-mix-build-copies: I run the check command
    Then canon-skip-vendored-mix-build-copies: the check finished with exit code 0
    And canon-skip-vendored-mix-build-copies: there are no findings
    And canon-skip-vendored-mix-build-copies: the count line of elixir-env-in-lib reports 0
    And canon-skip-vendored-mix-build-copies: the count line of duplicate-code-block reports 0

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
    And canon-skip-vendored-mix-build-copies: the repository file "apps/web/lib/settings.ex" contains:
      """
      defmodule Web.Settings do
        def secret do
          System.get_env("WEB_SECRET")
        end
      end
      """
    And canon-skip-vendored-mix-build-copies: the repository file "apps/web/lib/report.ex" contains:
      """
      defmodule Web.Report do
        def rows(items) do
          Enum.map(items, fn item ->
            {item.id, item.name}
          end)
        end
      end
      """
    And canon-skip-vendored-mix-build-copies: the repository file "apps/core/lib/report.ex" contains:
      """
      defmodule Core.Report do
        def rows(items) do
          Enum.map(items, fn item ->
            {item.id, item.name}
          end)
        end
      end
      """
    And canon-skip-vendored-mix-build-copies: the repository file "deps/libfoo/mix.exs" contains:
      """
      defmodule Libfoo.MixProject do
        use Mix.Project
        def project, do: [app: :libfoo, version: "1.0.0"]
      end
      """
    And canon-skip-vendored-mix-build-copies: the repository files "deps/libfoo/lib/libfoo.ex, _build/dev/lib/libfoo/lib/libfoo.ex, .git/ignored/libfoo.ex, .git/ignored/libfoo_again.ex" contain:
      """
      defmodule Libfoo.Client do
        def endpoint do
          System.get_env("LIBFOO_URL")
        end
        def timeout do
          System.get_env("LIBFOO_TIMEOUT")
        end
      end
      """
    And canon-skip-vendored-mix-build-copies: the repository files "deps/libfoo/lib/report.ex, _build/dev/lib/libfoo/lib/report.ex" contain:
      """
      defmodule Libfoo.Report do
        def rows(items) do
          Enum.map(items, fn item ->
            {item.id, item.name}
          end)
        end
      end
      """
    When canon-skip-vendored-mix-build-copies: I run the check command
    Then canon-skip-vendored-mix-build-copies: the check finished with exit code 1
    And canon-skip-vendored-mix-build-copies: the findings are exactly, in this order:
      """
      elixir-env-in-lib apps/web/lib/settings.ex:3 environment access outside a Config or Release module
      duplicate-code-block apps/core/lib/report.ex:2 same block as apps/web/lib/report.ex:2
      """
    And canon-skip-vendored-mix-build-copies: the count line of elixir-env-in-lib reports 1
    And canon-skip-vendored-mix-build-copies: the count line of duplicate-code-block reports 1

  Scenario: Similarly named directories outside the Mix root's own dependency and build directories stay checked
    Given canon-skip-vendored-mix-build-copies: the repository file "services/app/mix.exs" contains:
      """
      defmodule App.MixProject do
        use Mix.Project
        def project, do: [app: :app, version: "0.1.0"]
      end
      """
    And canon-skip-vendored-mix-build-copies: the repository file "services/app/lib/deps/env.ex" contains:
      """
      defmodule App.Deps.Env do
        def token do
          System.get_env("TOKEN")
        end
      end
      """
    And canon-skip-vendored-mix-build-copies: the repository files "deps/a.ex, _build/b.ex, .gitops/c.ex, services/app/lib/deps/d.ex, .git/e.ex" contain:
      """
      defmodule Sample.Table do
        def rows(items) do
          Enum.map(items, fn item ->
            {item.id, item.name}
          end)
        end
      end
      """
    When canon-skip-vendored-mix-build-copies: I run the check command
    Then canon-skip-vendored-mix-build-copies: the check finished with exit code 1
    And canon-skip-vendored-mix-build-copies: the findings are exactly, in this order:
      """
      elixir-env-in-lib services/app/lib/deps/env.ex:3 environment access outside a Config or Release module
      duplicate-code-block .gitops/c.ex:1 same block as _build/b.ex:1
      duplicate-code-block .gitops/c.ex:1 same block as deps/a.ex:1
      duplicate-code-block .gitops/c.ex:1 same block as services/app/lib/deps/d.ex:1
      duplicate-code-block _build/b.ex:1 same block as deps/a.ex:1
      duplicate-code-block _build/b.ex:1 same block as services/app/lib/deps/d.ex:1
      duplicate-code-block deps/a.ex:1 same block as services/app/lib/deps/d.ex:1
      """
    And canon-skip-vendored-mix-build-copies: the count line of elixir-env-in-lib reports 1
    And canon-skip-vendored-mix-build-copies: the count line of duplicate-code-block reports 6
