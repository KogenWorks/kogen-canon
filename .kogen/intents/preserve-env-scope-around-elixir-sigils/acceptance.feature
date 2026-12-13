Feature: Preserve env scope around Elixir sigils
  This feature runs the actual kogen-canon check command on Elixir fixture repositories whose library files hold literal sigil content next to real environment calls.

  Scenario: Slash sigils and plain strings never close a Config module early
    Given preserve-env-scope-around-elixir-sigils: a repository file "mix.exs" containing:
      """
      defmodule App.MixProject do
      end
      """
    And preserve-env-scope-around-elixir-sigils: a repository file "lib/slash.ex" containing:
      """
      defmodule App.Config do
        @pat ~r/end/
        def port, do: System.get_env("PORT")
      end
      Mix.env()
      """
    And preserve-env-scope-around-elixir-sigils: a repository file "lib/escaped.ex" containing:
      """
      defmodule App.Config do
        @pat ~r/a\/end/i
        def port, do: System.get_env("PORT")
      end
      Mix.env()
      """
    And preserve-env-scope-around-elixir-sigils: a repository file "lib/pipe.ex" containing:
      """
      defmodule App.Config do
        @pat ~s|end|
        def port, do: System.get_env("PORT")
      end
      Mix.env()
      """
    And preserve-env-scope-around-elixir-sigils: a repository file "lib/word.ex" containing:
      """
      defmodule App.Config do
        @pat ~r/\bend\b/
        def port, do: System.get_env("PORT")
      end
      Mix.env()
      """
    And preserve-env-scope-around-elixir-sigils: a repository file "lib/string.ex" containing:
      """
      defmodule App.Config do
        @pat "end"
        def port, do: System.get_env("PORT")
      end
      Mix.env()
      """
    When preserve-env-scope-around-elixir-sigils: I run the check command
    Then preserve-env-scope-around-elixir-sigils: the exit code is 1
    And preserve-env-scope-around-elixir-sigils: the findings are exactly:
      | elixir-env-in-lib lib/slash.ex:5 |
      | elixir-env-in-lib lib/escaped.ex:5 |
      | elixir-env-in-lib lib/pipe.ex:5 |
      | elixir-env-in-lib lib/word.ex:5 |
      | elixir-env-in-lib lib/string.ex:5 |

  Scenario: Pipe sigils hide literal environment calls in a Helper module
    Given preserve-env-scope-around-elixir-sigils: a repository file "mix.exs" containing:
      """
      defmodule App.MixProject do
      end
      """
    And preserve-env-scope-around-elixir-sigils: a repository file "lib/get_env.ex" containing:
      """
      defmodule App.Helper do
        @text ~s|System.get_env("PORT")|
        def port, do: System.get_env("PORT")
      end
      Mix.env()
      """
    And preserve-env-scope-around-elixir-sigils: a repository file "lib/mix_env.ex" containing:
      """
      defmodule App.Helper do
        @text ~S|Mix.env()|
        def port, do: System.get_env("PORT")
      end
      Mix.env()
      """
    And preserve-env-scope-around-elixir-sigils: a repository file "lib/hello.ex" containing:
      """
      defmodule App.Helper do
        @text ~s|hello|
        def port, do: System.get_env("PORT")
      end
      Mix.env()
      """
    When preserve-env-scope-around-elixir-sigils: I run the check command
    Then preserve-env-scope-around-elixir-sigils: the exit code is 1
    And preserve-env-scope-around-elixir-sigils: the findings are exactly:
      | elixir-env-in-lib lib/get_env.ex:3 |
      | elixir-env-in-lib lib/get_env.ex:5 |
      | elixir-env-in-lib lib/mix_env.ex:3 |
      | elixir-env-in-lib lib/mix_env.ex:5 |
      | elixir-env-in-lib lib/hello.ex:3 |
      | elixir-env-in-lib lib/hello.ex:5 |

  Scenario: Interpolated calls and real code after a sigil stay reported
    Given preserve-env-scope-around-elixir-sigils: a repository file "mix.exs" containing:
      """
      defmodule App.MixProject do
      end
      """
    And preserve-env-scope-around-elixir-sigils: a repository file "lib/interpolated.ex" containing:
      """
      defmodule App.Helper do
        @text ~s|#{Mix.env()}|
        @raw ~S|#{Mix.env()}|
        def a, do: {~s|x|, Mix.env()}
      end
      """
    When preserve-env-scope-around-elixir-sigils: I run the check command
    Then preserve-env-scope-around-elixir-sigils: the exit code is 1
    And preserve-env-scope-around-elixir-sigils: the findings are exactly:
      | elixir-env-in-lib lib/interpolated.ex:2 |
      | elixir-env-in-lib lib/interpolated.ex:4 |
    And preserve-env-scope-around-elixir-sigils: the existing Go test TestElixirEnvBlockWords passes
