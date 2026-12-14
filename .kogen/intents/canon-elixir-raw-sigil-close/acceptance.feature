Feature: The Elixir environment check sees code after raw paired sigils
  This feature checks source text through the canon CLI without compiling Elixir.

  Scenario: The reported trailing backslash does not hide the next line
    Given canon-elixir-raw-sigil-close: the library source is:
      """
      _ = ~S(trailing\)
      System.get_env("SECRET")
      """
    When canon-elixir-raw-sigil-close: I run the repository check
    Then canon-elixir-raw-sigil-close: the checker exits 1 with exactly this environment output:
      """
      elixir-env-in-lib lib/worker.ex:2 environment access outside a Config or Release module
      elixir-env-in-lib: 1
      """

  Scenario Outline: Raw and lowercase sigils close differently across paired delimiters
    Given canon-elixir-raw-sigil-close: the library source is:
      """
      _ = ~s<open>escaped\<close>
      System.get_env "SECRET"
      <close>
      _ = ~r<open>escaped\<close>
      System.get_env "SECRET"
      <close>
      _ = ~S<open>trailing\<close>
      System.get_env("SECRET")
      _ = ~R<open>trailing\<close>
      System.get_env("SECRET")
      """
    When canon-elixir-raw-sigil-close: I run the repository check
    Then canon-elixir-raw-sigil-close: the checker exits 1 with exactly this environment output:
      """
      elixir-env-in-lib lib/worker.ex:8 environment access outside a Config or Release module
      elixir-env-in-lib lib/worker.ex:10 environment access outside a Config or Release module
      elixir-env-in-lib: 2
      """

    Examples:
      | open | close |
      | (    | )     |
      | [    | ]     |
      | {    | }     |
      | <    | >     |
