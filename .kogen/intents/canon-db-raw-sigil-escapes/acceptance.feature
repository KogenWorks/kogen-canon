Feature: Escaped closers in raw Elixir sigils

  Background:
    Given canon-db-raw-sigil-escapes: a repository file "mix.exs" containing:
      """
      defmodule App.MixProject do
        use Mix.Project
      end
      """
    And canon-db-raw-sigil-escapes: a repository file "test/support/data_case.ex" containing:
      """
      defmodule App.DataCase do
      end
      """

  Scenario: An escaped closer keeps the call inside the sigil
    Given canon-db-raw-sigil-escapes: a repository file "test/a_test.exs" containing:
      """
      defmodule App.RawSTest do
        use ExUnit.Case, async: true
        test "raw sigil" do
          _ = ~S(a \) Repo.start_link())
        end
      end
      """
    When canon-db-raw-sigil-escapes: I run kogen-canon check on the repository
    Then canon-db-raw-sigil-escapes: check exits 0 with these handwritten database lines:
      """
      handwritten-test-db: 0
      """

  Scenario: Even backslashes leave the call visible
    Given canon-db-raw-sigil-escapes: a repository file "test/a_test.exs" containing:
      """
      defmodule App.RawSTest do
        use ExUnit.Case, async: true
        test "raw sigil" do
          _ = ~S(a \\); Repo.start_link()
        end
      end
      """
    When canon-db-raw-sigil-escapes: I run kogen-canon check on the repository
    Then canon-db-raw-sigil-escapes: check exits 1 with these handwritten database lines:
      """
      handwritten-test-db test/a_test.exs:4 test manages its own database connection
      handwritten-test-db: 1
      """
