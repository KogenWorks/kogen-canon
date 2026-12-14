Feature: Report fetch_env calls in Elixir lib modules
  This feature runs the actual kogen-canon check command on local synthetic Elixir projects whose files only contain literal text.

  Scenario Outline: A fetch_env call in a lib module outside Config or Release is reported
    Given canon-elixir-fetch-env-in-lib: a repository file "mix.exs" containing:
      """
      """
    And canon-elixir-fetch-env-in-lib: a repository file "lib/demo.ex" containing:
      """
      defmodule Demo do
        def secret, do: <call>
      end
      """
    When canon-elixir-fetch-env-in-lib: I run the check command
    Then canon-elixir-fetch-env-in-lib: the output line "elixir-env-in-lib lib/demo.ex:2 environment access outside a Config or Release module" appears 1 time
    And canon-elixir-fetch-env-in-lib: the output line "elixir-env-in-lib: 1" appears 1 time
    And canon-elixir-fetch-env-in-lib: the exit code is 1

    Examples:
      | call                            |
      | System.fetch_env!("SECRET_KEY") |
      | System.fetch_env("SECRET_KEY")  |
      | System.get_env("SECRET_KEY")    |

  Scenario Outline: A fetch_env call inside a Config or Release module is not reported
    Given canon-elixir-fetch-env-in-lib: a repository file "mix.exs" containing:
      """
      """
    And canon-elixir-fetch-env-in-lib: a repository file "lib/demo.ex" containing:
      """
      defmodule <module> do
        def secret, do: <call>
      end
      """
    When canon-elixir-fetch-env-in-lib: I run the check command
    Then canon-elixir-fetch-env-in-lib: the output line "elixir-env-in-lib: 0" appears 1 time
    And canon-elixir-fetch-env-in-lib: the exit code is 0

    Examples:
      | module       | call                            |
      | Demo.Config  | System.fetch_env!("SECRET_KEY") |
      | Demo.Config  | System.fetch_env("SECRET_KEY")  |
      | Demo.Release | System.fetch_env!("SECRET_KEY") |
      | Demo.Release | System.fetch_env("SECRET_KEY")  |

  Scenario Outline: A fetch_env call inside a comment, string or sigil is not reported
    Given canon-elixir-fetch-env-in-lib: a repository file "mix.exs" containing:
      """
      """
    And canon-elixir-fetch-env-in-lib: a repository file "lib/demo.ex" containing:
      """
      defmodule Demo do
        <line>
      end
      """
    When canon-elixir-fetch-env-in-lib: I run the check command
    Then canon-elixir-fetch-env-in-lib: the output line "elixir-env-in-lib: 0" appears 1 time
    And canon-elixir-fetch-env-in-lib: the exit code is 0

    Examples:
      | line                                       |
      | # System.fetch_env!("SECRET_KEY")          |
      | # System.fetch_env("SECRET_KEY")           |
      | @note "System.fetch_env!(SECRET_KEY)"      |
      | @note "System.fetch_env(SECRET_KEY)"       |
      | @note ~s/System.fetch_env!("SECRET_KEY")/  |
      | @note ~s/System.fetch_env("SECRET_KEY")/   |

  Scenario: Only the fetch_env call outside Config or Release is reported when both appear in one file
    Given canon-elixir-fetch-env-in-lib: a repository file "mix.exs" containing:
      """
      """
    And canon-elixir-fetch-env-in-lib: a repository file "lib/demo.ex" containing:
      """
      defmodule Demo.Config do
        def a, do: System.fetch_env!("A")
      end
      defmodule Demo do
        def b, do: System.fetch_env("B")
      end
      """
    When canon-elixir-fetch-env-in-lib: I run the check command
    Then canon-elixir-fetch-env-in-lib: the output line "elixir-env-in-lib lib/demo.ex:5 environment access outside a Config or Release module" appears 1 time
    And canon-elixir-fetch-env-in-lib: the output line "elixir-env-in-lib: 1" appears 1 time
    And canon-elixir-fetch-env-in-lib: the exit code is 1
