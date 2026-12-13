Feature: Database checks keep the real Elixir block around atoms, fields and keys
  This feature runs the actual kogen-canon check command on Elixir fixture repositories whose test files contain words named do, fn and end that are not blocks.

  Background:
    Given respect-elixir-blocks-in-database-checks: a repository file "mix.exs" containing:
      """
      defmodule App.MixProject do
      end
      """
    And respect-elixir-blocks-in-database-checks: a repository file "test/support/data_case.ex" containing:
      """
      defmodule App.DataCase do
        use ExUnit.CaseTemplate
      end
      """

  Scenario Outline: Atoms, fields and keys named end, do or fn keep the real test block
    Given respect-elixir-blocks-in-database-checks: a repository file "test/example_test.exs" containing:
      """
      defmodule App.ExampleTest do
        use App.DataCase, async: true
        @kind <kind>
        test "persists" do
          _edge = <edge>
          System.cmd("createdb", ["example"])
          Sandbox.checkout(App.Repo)
        end
      end
      """
    When respect-elixir-blocks-in-database-checks: I run the check command
    Then respect-elixir-blocks-in-database-checks: the per-test-db findings are exactly:
      | test/example_test.exs:6 |
    And respect-elixir-blocks-in-database-checks: there are no handwritten-test-db findings
    And respect-elixir-blocks-in-database-checks: the exit code is 1

    Examples:
      | kind  | edge                |
      | :end  | %{end: 1}.end       |
      | :do   | %{do: 1}.do         |
      | :fn   | %{fn: 1}.fn         |
      | :ok   | [do: 1, end: 2]     |
      | :ok   | 1                   |

  Scenario: A non-DataCase sibling module is still reported after atoms and fields
    Given respect-elixir-blocks-in-database-checks: a repository file "test/example_test.exs" containing:
      """
      defmodule App.ExampleTest do
        use App.DataCase, async: true
        @kind :end
        test "persists" do
          _edge = %{end: 1}.end
          System.cmd("createdb", ["example"])
          Sandbox.checkout(App.Repo)
        end
      end

      defmodule App.SiblingTest do
        use ExUnit.Case, async: true
        @kind :fn
        test "sibling" do
          _edge = %{fn: 1}.fn
          System.cmd("createdb", ["sibling"])
          Sandbox.checkout(App.Repo)
        end
      end
      """
    When respect-elixir-blocks-in-database-checks: I run the check command
    Then respect-elixir-blocks-in-database-checks: the per-test-db findings are exactly:
      | test/example_test.exs:6  |
      | test/example_test.exs:16 |
    And respect-elixir-blocks-in-database-checks: the handwritten-test-db findings are exactly:
      | test/example_test.exs:17 |
    And respect-elixir-blocks-in-database-checks: the exit code is 1

  Scenario: Real nesting, a non-DataCase sibling and exemption boundaries stay exact
    Given respect-elixir-blocks-in-database-checks: a repository file "test/example_test.exs" containing:
      """
      defmodule App.ExampleTest do
        use App.DataCase, async: true
        @kind :end
        describe "group" do
          test "persists" do
            Enum.each([1], fn x -> %{end: x}.end end)
            System.cmd("createdb", ["example"])
            Sandbox.checkout(App.Repo)
          end
        end
      end

      defmodule App.AfterTest do
        use ExUnit.Case, async: true
        test "after" do
          Sandbox.checkout(App.Repo)
        end
      end
      """
    And respect-elixir-blocks-in-database-checks: a repository file "test/listed_test.exs" containing:
      """
      defmodule App.ListedTest do
        use ExUnit.Case, async: true
        @kind :end
        test "listed" do
          Sandbox.checkout(App.Repo)
        end
      end
      """
    And respect-elixir-blocks-in-database-checks: a repository file "test/unlisted_test.exs" containing:
      """
      defmodule App.UnlistedTest do
        use ExUnit.Case, async: true
        @kind :end
        test "unlisted" do
          Sandbox.checkout(App.Repo)
        end
      end
      """
    And respect-elixir-blocks-in-database-checks: a repository file "test/serial_reasons.txt" containing:
      """
      test/listed_test.exs needs global state
      """
    When respect-elixir-blocks-in-database-checks: I run the check command
    Then respect-elixir-blocks-in-database-checks: the per-test-db findings are exactly:
      | test/example_test.exs:7 |
    And respect-elixir-blocks-in-database-checks: the handwritten-test-db findings are exactly:
      | test/example_test.exs:16 |
      | test/unlisted_test.exs:5 |
    And respect-elixir-blocks-in-database-checks: the exit code is 1
