Feature: Scope inline Elixir module environment checks

  Scenario: Inline Config allows System.get_env
    Given canon-elixir-inline-defmodule-config: the Elixir file "lib/config.ex" contains:
      """
      defmodule Demo.Config, do: def(port, do: System.get_env("PORT"))
      """
    When canon-elixir-inline-defmodule-config: I check the repository
    Then canon-elixir-inline-defmodule-config: the checker exits 0 with this environment output:
      """
      elixir-env-in-lib: 0
      """

  Scenario: Inline Release allows Mix.env
    Given canon-elixir-inline-defmodule-config: the Elixir file "lib/release.ex" contains:
      """
      defmodule Demo.Release, do: def(mode, do: Mix.env())
      """
    When canon-elixir-inline-defmodule-config: I check the repository
    Then canon-elixir-inline-defmodule-config: the checker exits 0 with this environment output:
      """
      elixir-env-in-lib: 0
      """

  Scenario: Inline Worker still reports System.get_env
    Given canon-elixir-inline-defmodule-config: the Elixir file "lib/worker.ex" contains:
      """
      defmodule Demo.Worker, do: def(port, do: System.get_env("PORT"))
      """
    When canon-elixir-inline-defmodule-config: I check the repository
    Then canon-elixir-inline-defmodule-config: the checker exits 1 with this environment output:
      """
      elixir-env-in-lib lib/worker.ex:1 environment access outside a Config or Release module
      elixir-env-in-lib: 1
      """

  Scenario: Inline Config does not exempt the following line
    Given canon-elixir-inline-defmodule-config: the Elixir file "lib/following.ex" contains:
      """
      defmodule Demo.Worker do
        defmodule Demo.Config, do: :ok
        def port, do: System.get_env("PORT")
      end
      """
    When canon-elixir-inline-defmodule-config: I check the repository
    Then canon-elixir-inline-defmodule-config: the checker exits 1 with this environment output:
      """
      elixir-env-in-lib lib/following.ex:3 environment access outside a Config or Release module
      elixir-env-in-lib: 1
      """

  Scenario: Block Config exempts its own call but not the nested Worker call
    Given canon-elixir-inline-defmodule-config: the Elixir file "lib/blocks.ex" contains:
      """
      defmodule Demo.Config do
        defmodule Worker do
          def port, do: System.get_env("PORT")
        end
        def port, do: System.get_env("PORT")
      end
      """
    When canon-elixir-inline-defmodule-config: I check the repository
    Then canon-elixir-inline-defmodule-config: the checker exits 1 with this environment output:
      """
      elixir-env-in-lib lib/blocks.ex:3 environment access outside a Config or Release module
      elixir-env-in-lib: 1
      """
