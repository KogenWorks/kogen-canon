Feature: Ignore database calls written inside Elixir heredocs
  Background:
    Given canon-handwritten-db-heredoc-sigils: a repository file "mix.exs" containing:
      ```
      defmodule Demo.MixProject do
        use Mix.Project
      end
      ```
    And canon-handwritten-db-heredoc-sigils: a repository file "test/support/data_case.ex" containing:
      ```
      defmodule App.DataCase do
      end
      ```

  Scenario Outline: Ignore the database call after a false closer in <form>
    Given canon-handwritten-db-heredoc-sigils: a repository file "test/demo_test.exs" containing:
      ```
      defmodule DemoTest do
        use ExUnit.Case, async: true
        test "example" do
          _ = <open>
          <body>
          MyApp.Repo.start_link()
          <close>
        end
      end
      ```
    When canon-handwritten-db-heredoc-sigils: I run the check command
    Then canon-handwritten-db-heredoc-sigils: the check exits 0 with exactly these handwritten database output lines:
      ```
      handwritten-test-db: 0
      ```

    Examples:
      | form                 | open  | body            | close |
      | raw double sigil     | ~S""" | inline """ text | """   |
      | raw single sigil     | ~S''' | inline ''' text | '''   |
      | double heredoc       | """   | \\"""           | """   |
      | double string sigil  | ~s""" | \\"""           | """   |
      | single heredoc       | '''   | \\'''           | '''   |
      | single string sigil  | ~s''' | \\'''           | '''   |

  Scenario Outline: Report only the real database call immediately after <form>
    Given canon-handwritten-db-heredoc-sigils: a repository file "test/demo_test.exs" containing:
      ```
      defmodule DemoTest do
        use ExUnit.Case, async: true
        test "example" do
          _ = <open>
          	<body>
          	MyApp.Repo.start_link()
          	<close>
          MyApp.Repo.start_link()
        end
      end
      ```
    When canon-handwritten-db-heredoc-sigils: I run the check command
    Then canon-handwritten-db-heredoc-sigils: the check exits 1 with exactly these handwritten database output lines:
      ```
      handwritten-test-db test/demo_test.exs:8 test manages its own database connection
      handwritten-test-db: 1
      ```

    Examples:
      | form                 | open  | body            | close |
      | raw double sigil     | ~S""" | inline """ text | """   |
      | raw single sigil     | ~S''' | inline ''' text | '''   |
      | double heredoc       | """   | \\"""           | """   |
      | double string sigil  | ~s""" | \\"""           | """   |
      | single heredoc       | '''   | \\'''           | '''   |
      | single string sigil  | ~s''' | \\'''           | '''   |
