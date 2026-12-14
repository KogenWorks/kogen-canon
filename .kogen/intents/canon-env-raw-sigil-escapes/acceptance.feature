Feature: Honor escaped closers in raw Elixir sigils
  This feature checks the source text through kogen-canon, without evaluating it.

  Scenario: Call text after escaped raw closers is not code
    Given canon-env-raw-sigil-escapes: the library source is:
      """
      defmodule Demo.Worker do
        def f, do: ~S(a \) System.get_env("SECRET"))
        def g, do: ~SQL|a \\\| Mix.env()|
      end
      """
    When canon-env-raw-sigil-escapes: I run the repository check
    Then canon-env-raw-sigil-escapes: the checker exits 0 with exactly this environment output:
      """
      elixir-env-in-lib: 0
      """

  Scenario: An even backslash run closes the raw sigil
    Given canon-env-raw-sigil-escapes: the library source is:
      """
      defmodule Demo.Worker do
        def f, do: ~S(a \\) <> System.get_env("SECRET")
        def g, do: ~SQL|a \\\\| <> System.get_env("SECRET")
        def hidden, do: ~SQL|a \| Mix.env()|
      end
      """
    When canon-env-raw-sigil-escapes: I run the repository check
    Then canon-env-raw-sigil-escapes: the checker exits 1 with exactly this environment output:
      """
      elixir-env-in-lib lib/a.ex:2 environment access outside a Config or Release module
      elixir-env-in-lib lib/a.ex:3 environment access outside a Config or Release module
      elixir-env-in-lib: 2
      """
