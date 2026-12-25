Feature: Canon rules delivery
  kogen-canon rules detects stacks, formats rules and recipes by phase, ranks by task, and looks up rule files by glob.

  @RUL-1
  Scenario Outline: Wrong rules arguments or unknown phase exit 2 naming valid phases
    When I run kogen-canon with args "<args>"
    Then the exit code is 2
    And stdout is empty
    And stderr has 1 line containing "build", "review", and "doctor"

    Examples:
      | args                           |
      | rules --phase build            |
      | rules . --phase shape          |
      | rules . --phase                |
      | rules . --phase build --task   |
      | rules . . --phase build        |

  @RUL-1
  Scenario: Missing, non-directory, or unreadable repository paths exit 2
    Given a fixture file "mix.exs" containing:
      """
      defmodule Demo.MixProject do
      end
      """
    When I run kogen-canon rules on a missing path for phase "build"
    Then the exit code is 2
    And stdout is empty
    And stderr has 1 line containing "no such file or directory"
    When I run kogen-canon rules on fixture file "mix.exs" for phase "build"
    Then the exit code is 2
    And stdout is empty
    And stderr has 1 line containing "not a directory"
    When I run kogen-canon rules on the fixture with an unreadable subfolder "lib/private" for phase "build"
    Then the exit code is 2
    And stdout is empty
    And stderr has 1 line containing "lib/private"

  @RUL-1
  Scenario: Unreadable skipped directories are ignored
    Given a fixture file "mix.exs" containing:
      """
      defmodule Demo.MixProject do
      end
      """
    And a fixture file "web/package.json" containing:
      """
      {}
      """
    When I run kogen-canon rules on the fixture with unreadable skipped folders for phase "build"
    Then the exit code is 0
    And stderr is empty
    And stdout is not empty

  @RUL-2
  Scenario: Stack detection covers Go, Elixir, Phoenix, Ecto, PostgreSQL, Astro, iOS, and symlinks
    Given a fixture file "go.mod" containing:
      """
      module example.com/app

      go 1.24

      require github.com/jackc/pgx/v5 v5.0.0
      """
    And a fixture file "mix.exs" containing:
      """
      defmodule App.MixProject do
        def deps, do: [{:phoenix, "~> 1.8"}, {:ecto_sql, "~> 3.12"}]
      end
      """
    And a fixture file "astro.config.mjs" containing:
      """
      export default {};
      """
    And a fixture file "project.yml" containing:
      """
      name: Demo
      targets:
        Demo:
          type: application
      """
    When I run kogen-canon rules through a symlink to the fixture for phase "build"
    Then the exit code is 0
    And stdout contains lines with prefixes:
      | GT1. |
      | PS1. |
      | ES1. |
      | AS1. |
      | Recipe isolate-sandbox-owners: |
      | PR1. |
      | IX1. |
      | AC2. |
    And stdout has no line starting with "WB2."
    And stdout matches running rules on the physical fixture for phase "build"

  @RUL-2
  Scenario: Root package.json without Astro detects static-site and Cucumber
    Given a fixture file "package.json" containing:
      """
      {
        "devDependencies": {
          "@cucumber/cucumber": "^12.0.0"
        }
      }
      """
    When I run kogen-canon rules on the fixture for phase "build"
    Then the exit code is 0
    And stdout contains lines with prefixes:
      | WB2. |
      | CS1. |
      | AC2. |
    And stdout has no line starting with "AS1."

  @RUL-2
  Scenario: Unrecognized repository prints nothing for every phase
    Given a fixture file "README.md" containing:
      """
      plain repository
      """
    When I run kogen-canon rules on the fixture for phase "build"
    Then the exit code is 0
    And stdout is empty
    When I run kogen-canon rules on the fixture for phase "review"
    Then the exit code is 0
    And stdout is empty
    When I run kogen-canon rules on the fixture for phase "doctor"
    Then the exit code is 0
    And stdout is empty

  @RUL-3 @RUL-5
  Scenario: Build, review, and doctor phases format rules, breaches, recipes, and check summaries
    Given a fixture file "go.mod" containing:
      """
      module example.com/service

      go 1.24
      """
    When I run kogen-canon rules on the fixture for phase "build"
    Then the exit code is 0
    And stdout has a line starting with "GT1."
    And stdout has a line starting with "Recipe "
    And stdout has no line starting with "Breach: "
    And stdout ends with check summary lines in descending real-problem order for stack "go"
    When I run kogen-canon rules on the fixture for phase "review"
    Then the exit code is 0
    And stdout has a line starting with "Breach: GT1."
    And stdout has no line starting with "Recipe "
    And stdout ends with check summary lines in descending real-problem order for stack "go"
    When I run kogen-canon rules on the fixture for phase "doctor"
    Then the exit code is 0
    And doctor output prints build lines before review lines for the same rule ids
    And stdout ends with check summary lines in descending real-problem order for stack "go"

  @RUL-4
  Scenario: Task words rank matching rules first and filter recipes in build but not doctor
    Given a fixture file "mix.exs" containing:
      """
      defmodule App.MixProject do
        def deps, do: [{:phoenix, "~> 1.8"}]
      end
      """
    And a task file containing:
      """
      Add a migration column to orders and fix on_exit cleanup.
      """
    When I run kogen-canon rules on the fixture for phase "build" with the task file
    Then the exit code is 0
    And the first stdout line starts with "PM1."
    And stdout has a line starting with "Recipe add-reversible-migration:"
    And stdout has no line starting with "Recipe split-slow-test-module:"
    When I run kogen-canon rules on the fixture for phase "doctor" with the task file
    Then the exit code is 0
    And stdout has a line starting with "Recipe add-reversible-migration:"
    And stdout has a line starting with "Recipe split-slow-test-module:"

  @RUL-6
  Scenario: File-glob lookup prints matching rule files in INDEX.tsv order without reading them
    When I run kogen-canon with args "rules pkg/store_test.go main.go"
    Then the exit code is 0
    And stderr is empty
    And stdout equals the concatenation of repo files:
      | rules/any/code.md |
      | rules/any/tests.md |
      | rules/any/reuse.md |
      | rules/go/tests.md |
      | rules/go/code.md |

  @RUL-7
  Scenario: INDEX.tsv byte counts and rules/checks.tsv match the repository files
    Then every INDEX.tsv file path exists with its exact recorded byte count
    And every check in rules/checks.tsv has a matching check row in INDEX.tsv
