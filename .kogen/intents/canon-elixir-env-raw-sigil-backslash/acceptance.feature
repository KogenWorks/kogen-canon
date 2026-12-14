Feature: Raw sigil closers expose following environment calls
  This feature checks Elixir library source through the canon CLI without evaluating the Elixir.

  Scenario: A trailing backslash in a raw parenthesized sigil does not hide the next line
    Given canon-elixir-env-raw-sigil-backslash: the library source is:
      """
      defmodule Demo.Worker do
        def read do
          _ = ~S(path\)
          System.get_env("SECRET")
        end
      end
      """
    When canon-elixir-env-raw-sigil-backslash: I run the repository check
    Then canon-elixir-env-raw-sigil-backslash: the checker exits 1 with exactly this environment output:
      """
      elixir-env-in-lib lib/app.ex:4 environment access outside a Config or Release module
      elixir-env-in-lib: 1
      """

  Scenario: A raw quoted sigil ends before a call on the same line
    Given canon-elixir-env-raw-sigil-backslash: the library source is:
      """
      defmodule Demo.Worker do
        def read, do: {~S"path\", System.fetch_env("SECRET")}
      end
      """
    When canon-elixir-env-raw-sigil-backslash: I run the repository check
    Then canon-elixir-env-raw-sigil-backslash: the checker exits 1 with exactly this environment output:
      """
      elixir-env-in-lib lib/app.ex:2 environment access outside a Config or Release module
      elixir-env-in-lib: 1
      """

  Scenario: A raw words sigil ends at the bracket after a backslash
    Given canon-elixir-env-raw-sigil-backslash: the library source is:
      """
      defmodule Demo.Worker do
        def read do
          _ = ~W[a\]
          Mix.env()
        end
      end
      """
    When canon-elixir-env-raw-sigil-backslash: I run the repository check
    Then canon-elixir-env-raw-sigil-backslash: the checker exits 1 with exactly this environment output:
      """
      elixir-env-in-lib lib/app.ex:4 environment access outside a Config or Release module
      elixir-env-in-lib: 1
      """

  Scenario: A raw regex sigil ends at the slash after a backslash
    Given canon-elixir-env-raw-sigil-backslash: the library source is:
      """
      defmodule Demo.Worker do
        def read, do: {~R/a\/, Mix.env()}
      end
      """
    When canon-elixir-env-raw-sigil-backslash: I run the repository check
    Then canon-elixir-env-raw-sigil-backslash: the checker exits 1 with exactly this environment output:
      """
      elixir-env-in-lib lib/app.ex:2 environment access outside a Config or Release module
      elixir-env-in-lib: 1
      """

  Scenario: Lowercase escaped closers keep environment mentions inside the literal
    Given canon-elixir-env-raw-sigil-backslash: the library source is:
      """
      defmodule Demo.Worker do
        @text ~s(a\) System.get_env("X"))
        @other ~s|a\| Mix.env()|
      end
      """
    When canon-elixir-env-raw-sigil-backslash: I run the repository check
    Then canon-elixir-env-raw-sigil-backslash: the checker exits 0 with exactly this environment output:
      """
      elixir-env-in-lib: 0
      """

  Scenario: Raw sigil bodies still hide environment mentions
    Given canon-elixir-env-raw-sigil-backslash: the library source is:
      """
      defmodule Demo.Worker do
        @text ~S|System.get_env("X")|
        @other ~S|Mix.env()|
      end
      """
    When canon-elixir-env-raw-sigil-backslash: I run the repository check
    Then canon-elixir-env-raw-sigil-backslash: the checker exits 0 with exactly this environment output:
      """
      elixir-env-in-lib: 0
      """
