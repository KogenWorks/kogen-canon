Feature: Paired Elixir sigils do not hide following environment calls
  This feature checks Elixir library source through the canon CLI without evaluating the source.

  Scenario: Calls after the first closing delimiter are reported
    Given canon-elixir-env-non-nesting-sigil: the library source is:
      """
      defmodule Demo.Worker do
        def a, do: ~s(a (b) <> System.get_env("SECRET")
        def b, do: ~S(a (b) <> System.get_env("SECRET")
        def c, do: ~r[a [b] |> System.get_env("SECRET")
        def d, do: ~R[a [b] |> System.get_env("SECRET")
        def e, do: ~s{a {b} <> System.get_env("SECRET")
        def f, do: ~S{a {b} <> System.get_env("SECRET")
        def g, do: ~r<a <b> |> System.get_env("SECRET")
        def h, do: ~R<a <b> |> System.get_env("SECRET")
      end
      """
    When canon-elixir-env-non-nesting-sigil: I run the check on that repository
    Then canon-elixir-env-non-nesting-sigil: the checker exits 1 with this environment output:
      """
      elixir-env-in-lib lib/app.ex:2 environment access outside a Config or Release module
      elixir-env-in-lib lib/app.ex:3 environment access outside a Config or Release module
      elixir-env-in-lib lib/app.ex:4 environment access outside a Config or Release module
      elixir-env-in-lib lib/app.ex:5 environment access outside a Config or Release module
      elixir-env-in-lib lib/app.ex:6 environment access outside a Config or Release module
      elixir-env-in-lib lib/app.ex:7 environment access outside a Config or Release module
      elixir-env-in-lib lib/app.ex:8 environment access outside a Config or Release module
      elixir-env-in-lib lib/app.ex:9 environment access outside a Config or Release module
      elixir-env-in-lib: 8
      """

  Scenario: Literal sigil text and calls in exempt modules are not reported
    Given canon-elixir-env-non-nesting-sigil: the library source is:
      """
      defmodule Demo.Worker do
        def a, do: ~s(System.get_env("SECRET"))
      end
      defmodule Demo.Config do
        def a, do: ~s(a (b) <> System.get_env("SECRET")
      end
      defmodule Demo.Release do
        def a, do: ~S(a (b) <> System.get_env("SECRET")
      end
      """
    When canon-elixir-env-non-nesting-sigil: I run the check on that repository
    Then canon-elixir-env-non-nesting-sigil: the checker exits 0 with this environment output:
      """
      elixir-env-in-lib: 0
      """

  Scenario: Interpolation still exposes environment calls
    Given canon-elixir-env-non-nesting-sigil: the library source is:
      """
      defmodule Demo.Worker do
        def a, do: ~s(#{System.get_env("SECRET")})
      end
      """
    When canon-elixir-env-non-nesting-sigil: I run the check on that repository
    Then canon-elixir-env-non-nesting-sigil: the checker exits 1 with this environment output:
      """
      elixir-env-in-lib lib/app.ex:2 environment access outside a Config or Release module
      elixir-env-in-lib: 1
      """

  Scenario: Only an unescaped closer terminates a paired sigil
    Given canon-elixir-env-non-nesting-sigil: the library source is:
      """
      defmodule Demo.Worker do
        def a, do: ~s[a [b\] System.get_env("SECRET")]
        def b, do: ~S[a [b\] System.get_env("SECRET")]
        def c, do: ~s[a [b\\] <> System.get_env("SECRET")
        def d, do: ~S[a [b\\] <> System.get_env("SECRET")
      end
      """
    When canon-elixir-env-non-nesting-sigil: I run the check on that repository
    Then canon-elixir-env-non-nesting-sigil: the checker exits 1 with this environment output:
      """
      elixir-env-in-lib lib/app.ex:4 environment access outside a Config or Release module
      elixir-env-in-lib lib/app.ex:5 environment access outside a Config or Release module
      elixir-env-in-lib: 2
      """
