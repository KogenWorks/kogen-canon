Feature: Report handwritten database setup in Elixir interpolations
  Background:
    Given canon-handwritten-db-elixir-interpolation: a Mix repository defining DataCase

  Scenario: Find checkout in a double-quoted string
    Given canon-handwritten-db-elixir-interpolation: test source:
      """
      defmodule App.DemoTest do
        use ExUnit.Case, async: true
        def value(conn), do: "#{MyApp.Repo.checkout(conn)}"
      end
      """
    When canon-handwritten-db-elixir-interpolation: I run the check command
    Then canon-handwritten-db-elixir-interpolation: the command exits with 1 and reports exactly these handwritten database check lines:
      """
      handwritten-test-db test/demo_test.exs:3 test manages its own database connection
      handwritten-test-db: 1
      """

  Scenario: Find Sandbox checkout in a charlist
    Given canon-handwritten-db-elixir-interpolation: test source:
      """
      defmodule App.DemoTest do
        use ExUnit.Case, async: true
        def value, do: '#{Ecto.Adapters.SQL.Sandbox.checkout(MyApp.Repo)}'
      end
      """
    When canon-handwritten-db-elixir-interpolation: I run the check command
    Then canon-handwritten-db-elixir-interpolation: the command exits with 1 and reports exactly these handwritten database check lines:
      """
      handwritten-test-db test/demo_test.exs:3 test manages its own database connection
      handwritten-test-db: 1
      """

  Scenario: Find Repo startup in a string heredoc
    Given canon-handwritten-db-elixir-interpolation: test source:
      ```
      defmodule App.DemoTest do
        use ExUnit.Case, async: true
        def value do
          """
          #{MyApp.Repo.start_link()}
          """
        end
      end
      ```
    When canon-handwritten-db-elixir-interpolation: I run the check command
    Then canon-handwritten-db-elixir-interpolation: the command exits with 1 and reports exactly these handwritten database check lines:
      """
      handwritten-test-db test/demo_test.exs:5 test manages its own database connection
      handwritten-test-db: 1
      """

  Scenario: Find Repo startup in a charlist heredoc
    Given canon-handwritten-db-elixir-interpolation: test source:
      """
      defmodule App.DemoTest do
        use ExUnit.Case, async: true
        def value do
          '''
          #{MyApp.Repo.start_link()}
          '''
        end
      end
      """
    When canon-handwritten-db-elixir-interpolation: I run the check command
    Then canon-handwritten-db-elixir-interpolation: the command exits with 1 and reports exactly these handwritten database check lines:
      """
      handwritten-test-db test/demo_test.exs:5 test manages its own database connection
      handwritten-test-db: 1
      """

  Scenario: Find checkout in a lowercase quoted sigil
    Given canon-handwritten-db-elixir-interpolation: test source:
      """
      defmodule App.DemoTest do
        use ExUnit.Case, async: true
        def value(conn), do: ~s"#{MyApp.Repo.checkout(conn)}"
      end
      """
    When canon-handwritten-db-elixir-interpolation: I run the check command
    Then canon-handwritten-db-elixir-interpolation: the command exits with 1 and reports exactly these handwritten database check lines:
      """
      handwritten-test-db test/demo_test.exs:3 test manages its own database connection
      handwritten-test-db: 1
      """

  Scenario: Find Postgrex startup after a nested expression in a lowercase sigil
    Given canon-handwritten-db-elixir-interpolation: test source:
      """
      defmodule App.DemoTest do
        use ExUnit.Case, async: true
        def value do
          ~s(#{[{:ok, :ok}, Postgrex.start_link()]})
        end
      end
      """
    When canon-handwritten-db-elixir-interpolation: I run the check command
    Then canon-handwritten-db-elixir-interpolation: the command exits with 1 and reports exactly these handwritten database check lines:
      """
      handwritten-test-db test/demo_test.exs:4 test manages its own database connection
      handwritten-test-db: 1
      """

  Scenario: Find checkout in a lowercase heredoc sigil
    Given canon-handwritten-db-elixir-interpolation: test source:
      ```
      defmodule App.DemoTest do
        use ExUnit.Case, async: true
        def value(conn) do
          ~s"""
          #{MyApp.Repo.checkout(conn)}
          """
        end
      end
      ```
    When canon-handwritten-db-elixir-interpolation: I run the check command
    Then canon-handwritten-db-elixir-interpolation: the command exits with 1 and reports exactly these handwritten database check lines:
      """
      handwritten-test-db test/demo_test.exs:5 test manages its own database connection
      handwritten-test-db: 1
      """

  Scenario: Ignore literal mentions of database setup
    Given canon-handwritten-db-elixir-interpolation: test source:
      ```
      defmodule App.DemoTest do
        use ExUnit.Case, async: true
        @string "#{:ok} MyApp.Repo.checkout(conn)"
        @charlist 'Ecto.Adapters.SQL.Sandbox.checkout(MyApp.Repo)'
        @heredoc """
        MyApp.Repo.start_link()
        """
        @sigil ~s"Postgrex.start_link()"
        @nested "#{inspect("MyApp.Repo.start_link()") }"
      end
      ```
    When canon-handwritten-db-elixir-interpolation: I run the check command
    Then canon-handwritten-db-elixir-interpolation: the command exits with 0 and reports exactly these handwritten database check lines:
      """
      handwritten-test-db: 0
      """

  Scenario: Ignore escaped interpolation
    Given canon-handwritten-db-elixir-interpolation: test source:
      ```
      defmodule App.DemoTest do
        use ExUnit.Case, async: true
        @string "\#{MyApp.Repo.checkout(conn)}"
        @charlist '\#{Ecto.Adapters.SQL.Sandbox.checkout(MyApp.Repo)}'
        @heredoc """
        \#{MyApp.Repo.start_link()}
        """
        @sigil ~s"\#{Postgrex.start_link()}"
      end
      ```
    When canon-handwritten-db-elixir-interpolation: I run the check command
    Then canon-handwritten-db-elixir-interpolation: the command exits with 0 and reports exactly these handwritten database check lines:
      """
      handwritten-test-db: 0
      """

  Scenario: Ignore interpolation-shaped text in uppercase raw sigils
    Given canon-handwritten-db-elixir-interpolation: test source:
      ```
      defmodule App.DemoTest do
        use ExUnit.Case, async: true
        @string ~S"#{MyApp.Repo.checkout(conn)}"
        @heredoc ~S"""
        #{MyApp.Repo.start_link()}
        """
        @sigil ~R/#{Postgrex.start_link()}/
      end
      ```
    When canon-handwritten-db-elixir-interpolation: I run the check command
    Then canon-handwritten-db-elixir-interpolation: the command exits with 0 and reports exactly these handwritten database check lines:
      """
      handwritten-test-db: 0
      """

  Scenario: Exempt only the enclosing module that uses DataCase
    Given canon-handwritten-db-elixir-interpolation: test source:
      ```
      defmodule App.SharedTest do
        use DataCase, async: true
        def value(conn) do
          _ = "#{MyApp.Repo.checkout(conn)}"
          _ = '#{Ecto.Adapters.SQL.Sandbox.checkout(MyApp.Repo)}'
          _ = """
          #{MyApp.Repo.start_link()}
          """
          ~s"#{MyApp.Repo.checkout(conn)}"
        end
      end
      defmodule App.DemoTest do
        use ExUnit.Case, async: true
        def value, do: "#{Postgrex.start_link()}"
      end
      ```
    When canon-handwritten-db-elixir-interpolation: I run the check command
    Then canon-handwritten-db-elixir-interpolation: the command exits with 1 and reports exactly these handwritten database check lines:
      """
      handwritten-test-db test/demo_test.exs:14 test manages its own database connection
      handwritten-test-db: 1
      """
