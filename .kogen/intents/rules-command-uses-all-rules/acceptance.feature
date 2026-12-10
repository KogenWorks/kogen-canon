Feature: kogen-canon rules answers from the complete canon with ordered coded checks
  This feature runs the built kogen-canon rules command on fixture repositories
  with a phase and an optional task file, and observes its stdout and exit code.

  Scenario: A Phoenix task gets Phoenix rules from the canon
    Given rules-command-uses-all-rules: a fixture repository with the file "mix.exs" containing:
      """
      defmodule Shop.MixProject do
        use Mix.Project
        defp deps, do: [{:phoenix, "~> 1.8"}]
      end
      """
    And rules-command-uses-all-rules: a task file containing:
      """
      Add a migration that adds a column to the orders table.
      """
    When rules-command-uses-all-rules: I run kogen-canon rules on the repository with phase "build" and the task file
    Then rules-command-uses-all-rules: the exit code is 0
    And rules-command-uses-all-rules: stdout is not empty and at most 1500 bytes
    And rules-command-uses-all-rules: stdout has a line containing "never hand-write a migration timestamp"

  Scenario: A static-site task gets static-site rules or recipes from the canon
    Given rules-command-uses-all-rules: a fixture repository with the file "package.json" containing:
      """
      {"scripts": {"build": "vite build"}}
      """
    And rules-command-uses-all-rules: a task file containing:
      """
      Add a second page to the site.
      """
    When rules-command-uses-all-rules: I run kogen-canon rules on the repository with phase "build" and the task file
    Then rules-command-uses-all-rules: the exit code is 0
    And rules-command-uses-all-rules: stdout is not empty and at most 1500 bytes
    And rules-command-uses-all-rules: stdout has a line containing "build.rollupOptions.input"

  Scenario: An Elixir task reaches rules outside the curated ten
    Given rules-command-uses-all-rules: a fixture repository with the empty file "mix.exs"
    And rules-command-uses-all-rules: a task file containing:
      """
      Restart the worker under a Supervisor when init fails.
      """
    When rules-command-uses-all-rules: I run kogen-canon rules on the repository with phase "build" and the task file
    Then rules-command-uses-all-rules: the exit code is 0
    And rules-command-uses-all-rules: stdout is not empty and at most 1500 bytes
    And rules-command-uses-all-rules: stdout has a line containing "`init/1` returns fast"

  Scenario: The answer for a stack, phase and task stays short
    Given rules-command-uses-all-rules: a fixture repository with the file "mix.exs" containing:
      """
      defmodule Shop.MixProject do
        use Mix.Project
        defp deps, do: [{:phoenix, "~> 1.8"}]
      end
      """
    And rules-command-uses-all-rules: a task file containing:
      """
      Add a migration that adds a column to the orders table.
      """
    When rules-command-uses-all-rules: I run kogen-canon rules on the repository with phase "doctor" and the task file
    Then rules-command-uses-all-rules: the exit code is 0
    And rules-command-uses-all-rules: stdout has a line containing "never hand-write a migration timestamp"
    And rules-command-uses-all-rules: stdout is not empty and at most 1500 bytes

  Scenario: Coded checks are listed by real problems found, most first
    Given rules-command-uses-all-rules: a fixture repository with the empty file "go.mod"
    And rules-command-uses-all-rules: a fixture repository with the empty file "mix.exs"
    When rules-command-uses-all-rules: I run kogen-canon rules on the repository with phase "build"
    Then rules-command-uses-all-rules: the exit code is 0
    And rules-command-uses-all-rules: stdout is not empty and at most 1500 bytes
    And rules-command-uses-all-rules: the check ids appear in stdout in the order "exunit-serial-without-reason, go-test-fixed-sleep, go-unconditional-skip, elixir-env-in-lib"

  Scenario: An Elixir repository lists its coded checks by real problems found
    Given rules-command-uses-all-rules: a fixture repository with the empty file "mix.exs"
    When rules-command-uses-all-rules: I run kogen-canon rules on the repository with phase "review"
    Then rules-command-uses-all-rules: the exit code is 0
    And rules-command-uses-all-rules: stdout is not empty and at most 1500 bytes
    And rules-command-uses-all-rules: the check ids appear in stdout in the order "exunit-serial-without-reason, elixir-env-in-lib"
    And rules-command-uses-all-rules: stdout has no line containing "go-test-fixed-sleep"
