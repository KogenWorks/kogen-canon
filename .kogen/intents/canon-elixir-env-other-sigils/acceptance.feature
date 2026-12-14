Feature: Elixir environment findings ignore literal sigil text
  This feature runs the repository check on Elixir source without compiling Elixir.

  Scenario: The three reported literal sigils produce no findings
    Given canon-elixir-env-other-sigils: the Elixir library source is:
      """
      defmodule App do
        @words ~w(System.get_env Mix.env)
        @chars ~c(System.get_env)
        @query ~SQL(System.get_env)
      end
      """
    When canon-elixir-env-other-sigils: I run kogen-canon check
    Then canon-elixir-env-other-sigils: the check exits 0 with exactly this environment output:
      """
      elixir-env-in-lib: 0
      """

  Scenario: Sigil names work with all eight delimiters
    Given canon-elixir-env-other-sigils: the Elixir library source is:
      """
      defmodule App do
        @slash {~w/System.get_env/, ~W/Mix.env/}
        @pipe {~x|System.get_env|, ~SQL2Q|Mix.env|}
        @paren {~c(System.get_env), ~C(Mix.env)}
        @bracket {~w[System.get_env], ~SQL[Mix.env]}
        @brace {~c{System.get_env}, ~W{Mix.env}}
        @angle {~w<System.get_env>, ~C<Mix.env>}
        @double {~c"System.get_env", ~SQL"Mix.env"}
        @single {~w'System.get_env', ~C'Mix.env'}
      end
      """
    When canon-elixir-env-other-sigils: I run kogen-canon check
    Then canon-elixir-env-other-sigils: the check exits 0 with exactly this environment output:
      """
      elixir-env-in-lib: 0
      """

  Scenario: Only real interpolation and code after raw sigils are reported
    Given canon-elixir-env-other-sigils: the Elixir library source is:
      """
      defmodule App do
        def words, do: ~w(#{System.get_env("A")})
        @raw_words ~W|#{System.get_env("A")}|
        @raw_chars ~C|#{Mix.env()}|
        @raw_query ~SQL|#{System.get_env("A")}|
        @escaped ~w(before\) Mix.env)
        def after_ordinary, do: {~SQL(\q), System.get_env("A")}
        def after_backslash, do: {~W(trailing\), Mix.env()}
        @double ~c"#{Mix.env()}"
        @single ~w'#{Mix.env()}'
      end
      """
    When canon-elixir-env-other-sigils: I run kogen-canon check
    Then canon-elixir-env-other-sigils: the check exits 1 with exactly this environment output:
      """
      elixir-env-in-lib lib/app.ex:2 environment access outside a Config or Release module
      elixir-env-in-lib lib/app.ex:7 environment access outside a Config or Release module
      elixir-env-in-lib lib/app.ex:8 environment access outside a Config or Release module
      elixir-env-in-lib lib/app.ex:9 environment access outside a Config or Release module
      elixir-env-in-lib lib/app.ex:10 environment access outside a Config or Release module
      elixir-env-in-lib: 5
      """
