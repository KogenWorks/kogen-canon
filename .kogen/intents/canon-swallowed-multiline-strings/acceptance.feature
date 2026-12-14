Feature: Ignore regular multiline Elixir literals in swallowed-errors
  This feature distinguishes literal text in ordinary "..." strings and '...' charlists from executable clauses.

  Scenario: A multiline double-quoted string contains an error tuple example
    Given canon-swallowed-multiline-strings: a Mix repository with this source in lib/app.ex:
      """
      defmodule App do
        def example do
          "example
          {:error, _} -> :ok
          "
        end
      end
      """
    When canon-swallowed-multiline-strings: I run kogen-canon check on the repository
    Then canon-swallowed-multiline-strings: the check exits 0 with exactly these swallowed-errors lines:
      """
      swallowed-errors: 0
      """

  Scenario: A multiline double-quoted string in rescue contains a wildcard example
    Given canon-swallowed-multiline-strings: a Mix repository with this source in lib/app.ex:
      """
      defmodule App do
        def example do
          risky()
        rescue
          RuntimeError ->
            "example
            _ -> :ok
            "
        end
      end
      """
    When canon-swallowed-multiline-strings: I run kogen-canon check on the repository
    Then canon-swallowed-multiline-strings: the check exits 0 with exactly these swallowed-errors lines:
      """
      swallowed-errors: 0
      """

  Scenario: A multiline single-quoted charlist contains an error tuple example
    Given canon-swallowed-multiline-strings: a Mix repository with this source in lib/app.ex:
      """
      defmodule App do
        def example do
          'example
          {:error, _} -> :ok
          '
        end
      end
      """
    When canon-swallowed-multiline-strings: I run kogen-canon check on the repository
    Then canon-swallowed-multiline-strings: the check exits 0 with exactly these swallowed-errors lines:
      """
      swallowed-errors: 0
      """

  Scenario: A real discarded error tuple returning ok is reported
    Given canon-swallowed-multiline-strings: a Mix repository with this source in lib/app.ex:
      """
      defmodule App do
        def fetch do
          case read() do
            {:error, _} -> :ok
          end
        end
      end
      """
    When canon-swallowed-multiline-strings: I run kogen-canon check on the repository
    Then canon-swallowed-multiline-strings: the check exits 1 with exactly these swallowed-errors lines:
      """
      swallowed-errors lib/app.ex:4 clause discards the failure cause
      swallowed-errors: 1
      """

  Scenario: A real discarded error tuple returning a string is reported
    Given canon-swallowed-multiline-strings: a Mix repository with this source in lib/app.ex:
      """
      defmodule App do
        def fetch do
          case read() do
            {:error, _} -> "not available"
          end
        end
      end
      """
    When canon-swallowed-multiline-strings: I run kogen-canon check on the repository
    Then canon-swallowed-multiline-strings: the check exits 1 with exactly these swallowed-errors lines:
      """
      swallowed-errors lib/app.ex:4 clause discards the failure cause
      swallowed-errors: 1
      """
