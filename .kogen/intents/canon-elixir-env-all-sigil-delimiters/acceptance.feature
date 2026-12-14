Feature: Elixir environment findings distinguish sigil text from code
  This feature checks Elixir library source as text through kogen-canon.

  Background:
    Given canon-elixir-env-all-sigil-delimiters: an Elixir repository

  Scenario: Literal sigil text does not produce environment findings
    Given canon-elixir-env-all-sigil-delimiters: lib/app.ex contains:
      """
      defmodule App do
        def msg, do: ~s(System.get_env("X"))
        @paren ~S(System.get_env System.fetch_env Mix.env)
        @bracket ~s[System.get_env("X") System.fetch_env("X") Mix.env()]
        @raw_bracket ~S[System.get_env("X") System.fetch_env("X") Mix.env()]
        @brace ~s{System.get_env("X") System.fetch_env("X") Mix.env()}
        @raw_brace ~S{System.get_env("X") System.fetch_env("X") Mix.env()}
        @angle ~s<System.get_env("X") System.fetch_env("X") Mix.env()>
        @raw_angle ~S<System.get_env("X") System.fetch_env("X") Mix.env()>
        @double ~S"System.get_env('X') System.fetch_env('X') Mix.env()"
        @single ~S'System.get_env("X") System.fetch_env("X") Mix.env()'
        @escaped ~s(before\) System.fetch_env)
      end
      """
    When canon-elixir-env-all-sigil-delimiters: I run kogen-canon check
    Then canon-elixir-env-all-sigil-delimiters: the check exits 0 with exactly this environment output:
      """
      elixir-env-in-lib: 0
      """

  Scenario: Interpolating sigils expose calls inside interpolation
    Given canon-elixir-env-all-sigil-delimiters: lib/app.ex contains:
      """
      defmodule App do
        @paren ~s(#{System.get_env("X")})
        @bracket ~r[#{System.get_env("X")}]
        @brace ~s{#{System.get_env("X")}}
        @angle ~r<#{System.get_env("X")}>
        @double ~s"#{System.get_env("X")}"
        @single ~r'#{System.get_env("X")}'
        @slash ~r/#{System.get_env("X")}/
        @pipe ~s|#{System.get_env("X")}|
      end
      """
    When canon-elixir-env-all-sigil-delimiters: I run kogen-canon check
    Then canon-elixir-env-all-sigil-delimiters: the check exits 1 with exactly this environment output:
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

  Scenario: Raw sigils hide interpolation text but not calls after their closing delimiter
    Given canon-elixir-env-all-sigil-delimiters: lib/app.ex contains:
      """
      defmodule App do
        @slash ~S/#{System.get_env("X")}/
        @pipe ~R|#{System.get_env("X")}|
        @paren ~S(#{System.get_env("X")})
        @bracket ~R[#{System.get_env("X")}]
        @brace ~S{#{System.get_env("X")}}
        @angle ~R<#{System.get_env("X")}>
        @double ~S"#{System.get_env('X')}"
        @single ~S'#{System.get_env("X")}'
        def a, do: {~S/\/, System.get_env("X")}
        def b, do: {~R|\|, System.fetch_env("X")}
        def c, do: {~S(\), Mix.env()}
        def d, do: {~S[\], System.get_env("X")}
        def e, do: {~R{\}, System.fetch_env("X")}
        def f, do: {~S<\>, Mix.env()}
        def g, do: {~S"\", System.get_env("X")}
        def h, do: {~S'\', System.fetch_env("X")}
        def i, do: Mix.env()
      end
      defmodule App.Config do
        def a, do: System.get_env("X")
      end
      defmodule App.Release do
        def b, do: System.fetch_env("X")
        def c, do: Mix.env()
      end
      """
    When canon-elixir-env-all-sigil-delimiters: I run kogen-canon check
    Then canon-elixir-env-all-sigil-delimiters: the check exits 1 with exactly this environment output:
      """
      elixir-env-in-lib lib/app.ex:10 environment access outside a Config or Release module
      elixir-env-in-lib lib/app.ex:11 environment access outside a Config or Release module
      elixir-env-in-lib lib/app.ex:12 environment access outside a Config or Release module
      elixir-env-in-lib lib/app.ex:13 environment access outside a Config or Release module
      elixir-env-in-lib lib/app.ex:14 environment access outside a Config or Release module
      elixir-env-in-lib lib/app.ex:15 environment access outside a Config or Release module
      elixir-env-in-lib lib/app.ex:16 environment access outside a Config or Release module
      elixir-env-in-lib lib/app.ex:17 environment access outside a Config or Release module
      elixir-env-in-lib lib/app.ex:18 environment access outside a Config or Release module
      elixir-env-in-lib: 9
      """
