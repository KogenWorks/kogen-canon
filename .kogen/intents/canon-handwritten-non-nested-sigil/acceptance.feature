Feature: Handwritten database calls after non-nesting Elixir sigils
  This feature checks source text without evaluating it. An opening delimiter
  inside a paired sigil is literal content, not a nested delimiter.

  Background:
    Given canon-handwritten-non-nested-sigil: a repository file "mix.exs" containing:
      """
      defmodule App.MixProject do
        use Mix.Project
      end
      """
    And canon-handwritten-non-nested-sigil: a repository file "test/support/data_case.ex" containing:
      """
      defmodule App.DataCase do
      end
      """

  Scenario Outline: Report a live call after a paired sigil
    Given canon-handwritten-non-nested-sigil: a repository file "test/example_test.exs" containing:
      """
      defmodule App.ExampleTest do
        use ExUnit.Case, async: true
        test "database call" do
          <assignment>
          Repo.start_link()
        end
      end
      """
    When canon-handwritten-non-nested-sigil: I run the check command
    Then canon-handwritten-non-nested-sigil: the check exits 1 with exactly these handwritten database output lines:
      """
      handwritten-test-db test/example_test.exs:5 test manages its own database connection
      handwritten-test-db: 1
      """

    Examples:
      | assignment     |
      | _ = ~s((hello) |
      | _ = ~s[[x]     |
      | _ = ~s{{x}     |
      | _ = ~s<<x>     |
      | _ = ~S((x)     |

  Scenario: Ignore a database call mentioned inside a sigil
    Given canon-handwritten-non-nested-sigil: a repository file "test/example_test.exs" containing:
      """
      defmodule App.ExampleTest do
        use ExUnit.Case, async: true
        test "database call mention" do
          _ = ~s(Repo.start_link())
        end
      end
      """
    When canon-handwritten-non-nested-sigil: I run the check command
    Then canon-handwritten-non-nested-sigil: the check exits 0 with exactly these handwritten database output lines:
      """
      handwritten-test-db: 0
      """
