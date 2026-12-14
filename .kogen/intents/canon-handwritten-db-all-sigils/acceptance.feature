Feature: Ignore database call text in Elixir sigils

  Background:
    Given canon-handwritten-db-all-sigils: a repository file "mix.exs" containing:
      """
      defmodule App.MixProject do
        use Mix.Project
      end
      """
    And canon-handwritten-db-all-sigils: a repository file "test/support/data_case.ex" containing:
      """
      defmodule App.DataCase do
      end
      """

  Scenario: Ignore the reproduced word and regex sigil mentions
    The reported Go reproduction was `checkHandwrittenDB("test/demo_test.exs", "defmodule DemoTest do\n  def x, do: ~w(Repo.start_link)\n  def y, do: ~r/Sandbox.checkout/\nend\n")`.
    The old result was `[{check:"handwritten-test-db", file:"test/demo_test.exs", line:2, reason:"test manages its own database connection"}]`.

    Given canon-handwritten-db-all-sigils: a repository file "test/demo_test.exs" containing:
      """
      defmodule DemoTest do
        def x, do: ~w(Repo.start_link)
        def y, do: ~r/Sandbox.checkout/
      end
      """
    When canon-handwritten-db-all-sigils: I run the check command
    Then canon-handwritten-db-all-sigils: the check exits 0 with exactly these handwritten database output lines:
      """
      handwritten-test-db: 0
      """

  Scenario Outline: Ignore sigil text but report the real call after it
    Given canon-handwritten-db-all-sigils: a repository file "test/literal_test.exs" containing:
      """
      defmodule LiteralTest do
        def value, do: <sigil>
      end
      """
    And canon-handwritten-db-all-sigils: a repository file "test/live_test.exs" containing:
      """
      defmodule LiveTest do
        def value do
          value = <sigil>
          {value, <call>}
        end
      end
      """
    And canon-handwritten-db-all-sigils: a repository file "test/same_line_test.exs" containing:
      """
      defmodule SameLineTest do
        def value, do: {<sigil>, <call>}
      end
      """
    When canon-handwritten-db-all-sigils: I run the check command
    Then canon-handwritten-db-all-sigils: the check exits 1 with exactly these handwritten database output lines:
      """
      handwritten-test-db test/live_test.exs:4 test manages its own database connection
      handwritten-test-db test/same_line_test.exs:2 test manages its own database connection
      handwritten-test-db: 2
      """

    Examples:
      | sigil                         | call                       |
      | ~w(Repo.start_link)            | Sandbox.checkout(App.Repo) |
      | ~W(Sandbox.checkout)          | Repo.start_link()          |
      | ~r/Sandbox.checkout/          | Repo.start_link()          |
      | ~R/Repo.start_link/            | Sandbox.checkout(App.Repo) |
      | ~SQL[MyXQL.start_link]         | Repo.start_link()          |
      | ~q{Exqlite.Sqlite3.open}       | Sandbox.checkout(App.Repo) |
      | ~r/prefix\\/Sandbox.checkout/i | Repo.start_link()          |
