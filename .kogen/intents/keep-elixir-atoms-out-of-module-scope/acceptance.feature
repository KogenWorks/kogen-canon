Feature: Elixir environment check keeps atoms, keys and fields out of block accounting
  This feature runs the actual kogen-canon check command on Elixir fixture repositories whose Config module contains words named do, fn and end that are not blocks.

  Scenario Outline: A key, atom or field named end keeps a valid Config read
    Given keep-elixir-atoms-out-of-module-scope: a repository file "mix.exs" containing:
      """
      defmodule Env.MixProject do
      end
      """
    And keep-elixir-atoms-out-of-module-scope: a repository file "lib/app.ex" containing:
      """
      defmodule App.Config do
        <line>
        def port, do: System.get_env("PORT")
      end
      """
    When keep-elixir-atoms-out-of-module-scope: I run the check command
    Then keep-elixir-atoms-out-of-module-scope: the exit code is 0
    And keep-elixir-atoms-out-of-module-scope: there are no findings

    Examples:
      | line                          |
      | @bounds %{start: 0, end: 10}  |
      | @kind :end                    |
      | def last(m), do: m.end        |

  Scenario Outline: An atom named do or fn does not hide a later read
    Given keep-elixir-atoms-out-of-module-scope: a repository file "mix.exs" containing:
      """
      defmodule Env.MixProject do
      end
      """
    And keep-elixir-atoms-out-of-module-scope: a repository file "lib/app.ex" containing:
      """
      defmodule App.Config do
        <line>
        def port, do: System.get_env("PORT")
      end
      Mix.env()
      """
    When keep-elixir-atoms-out-of-module-scope: I run the check command
    Then keep-elixir-atoms-out-of-module-scope: the exit code is 1
    And keep-elixir-atoms-out-of-module-scope: the findings are exactly:
      | elixir-env-in-lib lib/app.ex:5 |

    Examples:
      | line       |
      | @kind :do  |
      | @kind :fn  |

  Scenario: Nested modules, do, fn and end keep their scope
    Given keep-elixir-atoms-out-of-module-scope: a repository file "mix.exs" containing:
      """
      defmodule Env.MixProject do
      end
      """
    And keep-elixir-atoms-out-of-module-scope: a repository file "lib/app.ex" containing:
      """
      defmodule App.Config do
        @bounds %{start: 0, end: 10}
        defmodule Inner do
          @kind :do
          def a, do: System.get_env("A")
        end
        def b, do: Enum.map([1], fn x -> System.get_env("B") end)
        def c do
          System.get_env("C")
        end
      end
      Mix.env()
      """
    When keep-elixir-atoms-out-of-module-scope: I run the check command
    Then keep-elixir-atoms-out-of-module-scope: the exit code is 1
    And keep-elixir-atoms-out-of-module-scope: the findings are exactly:
      | elixir-env-in-lib lib/app.ex:5  |
      | elixir-env-in-lib lib/app.ex:12 |
