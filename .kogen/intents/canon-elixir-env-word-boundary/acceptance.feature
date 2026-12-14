Feature: Match exact Elixir environment names
  This feature corrects the three false findings reproduced on main (981766b)
  with go run . check <dir> against lib/worker.ex. At elixir.go:167-175,
  the old checker used strings.Index for "System.get_env", "System.fetch_env", and "Mix.env".

  Scenario: The reported lookalikes produce no findings
    Given canon-elixir-env-word-boundary: lib/worker.ex contains:
      """
      defmodule Worker do
        def get, do: MySystem.get_env("X")
        def env, do: CustomMix.env()
        def map, do: System.get_env_map()
      end
      """
    When canon-elixir-env-word-boundary: I check the repository
    Then canon-elixir-env-word-boundary: the checker exits 0 with this environment output:
      """
      elixir-env-in-lib: 0
      """

  Scenario: Longer receivers and function names are ignored
    Given canon-elixir-env-word-boundary: lib/worker.ex contains:
      """
      defmodule Worker do
        def reads(_éSystem) do
          _éSystem.get_env("X")
          Other.System.get_env("X")
          Other.Mix.env()
          Other.Elixir.System.fetch_env!("X")
          System.get_env!()
          System.get_envé()
          System.fetch_env1()
          System.fetch_env?("X")
          Mix.env!()
          Mix.env_extra()
        end
      end
      """
    When canon-elixir-env-word-boundary: I check the repository
    Then canon-elixir-env-word-boundary: the checker exits 0 with this environment output:
      """
      elixir-env-in-lib: 0
      """

  Scenario: Lookalikes do not hide real calls or set their scope
    Given canon-elixir-env-word-boundary: lib/worker.ex contains:
      """
      defmodule Worker do
        def reads do
          MySystem.get_env("Y"); System.get_env("X")
          MySystem.get_env("Y"); System.fetch_env("X")
          MySystem.get_env("Y"); System.fetch_env!("X")
          MySystem.get_env("Y"); Mix.env()
        end
      end
      defmodule Worker.Config do MySystem.get_env("Y") end; defmodule Worker do System.get_env("X") end
      defmodule Worker do MySystem.get_env("Y") end; defmodule Worker.Config do System.fetch_env!("X") end
      defmodule Worker do MySystem.get_env("Y") end; defmodule Worker.Release do Mix.env() end
      defmodule Worker do
        def root_get, do: Elixir.System.get_env("X")
        def root_mix, do: Elixir.Mix.env()
        def twice, do: {System.get_env("X"), Mix.env()}
        def without_parens, do: System.fetch_env! "X"
      end
      """
    When canon-elixir-env-word-boundary: I check the repository
    Then canon-elixir-env-word-boundary: the checker exits 1 with this environment output:
      """
      elixir-env-in-lib lib/worker.ex:3 environment access outside a Config or Release module
      elixir-env-in-lib lib/worker.ex:4 environment access outside a Config or Release module
      elixir-env-in-lib lib/worker.ex:5 environment access outside a Config or Release module
      elixir-env-in-lib lib/worker.ex:6 environment access outside a Config or Release module
      elixir-env-in-lib lib/worker.ex:9 environment access outside a Config or Release module
      elixir-env-in-lib lib/worker.ex:13 environment access outside a Config or Release module
      elixir-env-in-lib lib/worker.ex:14 environment access outside a Config or Release module
      elixir-env-in-lib lib/worker.ex:15 environment access outside a Config or Release module
      elixir-env-in-lib lib/worker.ex:16 environment access outside a Config or Release module
      elixir-env-in-lib: 9
      """
