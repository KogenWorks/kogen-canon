Feature: kogen-canon rules

  @RUL-1
  Scenario Outline: Invalid arguments or phases exit 2 with usage on stderr
    Given an empty repository
    When I run kogen-canon with args "<args>"
    Then the exit code is 2
    And stdout is empty
    And stderr has one line containing "usage: kogen-canon rules <repo-dir> --phase <build|review|doctor> [--task <file>]"

    Examples:
      | args                                |
      | rules --phase build                 |
      | rules <repo> --phase unknown        |
      | rules <repo> --phase                |
      | rules <repo> --phase build --task   |
      | rules <repo> --unknown              |
      | rules <repo> <repo> --phase build   |

  @RUL-1
  Scenario: Missing task file exits 2
    Given an empty repository
    When I run kogen-canon with args "rules <repo> --phase build --task <missing>"
    Then the exit code is 2
    And stdout is empty
    And stderr has one non-empty line

  @RUL-1
  Scenario: Missing repository path exits 2
    Given an empty repository
    When I run kogen-canon with args "rules <missing> --phase build"
    Then the exit code is 2
    And stdout is empty
    And stderr has one non-empty line

  @RUL-1
  Scenario: Non-directory repository path exits 2
    Given a repository with file "plain.txt":
      """
      hello
      """
    When I run kogen-canon with args "rules <repo>/plain.txt --phase build"
    Then the exit code is 2
    And stdout is empty
    And stderr has one non-empty line

  @RUL-1
  Scenario: Unreadable repository subdirectory exits 2
    Given a repository with file "go.mod":
      """
      module example.com/app

      go 1.22
      """
    And an unreadable directory "secret"
    When I run kogen-canon rules on the repository with phase "build"
    Then the exit code is 2
    And stdout is empty
    And stderr has one non-empty line

  @RUL-1
  Scenario: Unreadable evidence file exits 2
    Given an empty repository
    And an unreadable file "go.mod"
    When I run kogen-canon rules on the repository with phase "build"
    Then the exit code is 2
    And stdout is empty
    And stderr has one non-empty line

  @RUL-2
  Scenario: Unreadable skipped directories are ignored
    Given a repository with file "go.mod":
      """
      module example.com/app

      go 1.22
      """
    And file "mix.exs":
      """
      defmodule App.MixProject do
      end
      """
    And file "package.json":
      """
      {"name":"app"}
      """
    And an unreadable directory ".git"
    And an unreadable directory ".kogen/local"
    And an unreadable directory "deps"
    And an unreadable directory "_build"
    And an unreadable directory "node_modules"
    When I run kogen-canon rules on the repository with phase "build"
    Then the exit code is 0
    And stdout contains a line starting with "GT1."

  @RUL-3
  Scenario: Unrecognized empty repository produces no output
    Given an empty repository
    When I run kogen-canon rules on the repository with phase "build"
    Then the exit code is 0
    And stdout is empty

  @RUL-3
  Scenario: Go, PostgreSQL, and any stacks are detected
    Given a repository with file "go.mod":
      """
      module example.com/app

      go 1.22

      require github.com/jackc/pgx/v5 v5.5.0
      """
    When I run kogen-canon rules on the repository with phase "build"
    Then the exit code is 0
    And stdout contains a line starting with "GT1."
    And stdout contains a line starting with "PR1."
    And stdout contains a line starting with "AC2."

  @RUL-3
  Scenario: Elixir, Phoenix, Ecto, and PostgreSQL stacks are detected
    Given a repository with file "mix.exs":
      """
      defmodule App.MixProject do
        def deps do
          [
            {:phoenix, "~> 1.7"},
            {:ecto_sql, "~> 3.11"},
            {:postgrex, ">= 0.0.0"}
          ]
        end
      end
      """
    When I run kogen-canon rules on the repository with phase "build"
    Then the exit code is 0
    And stdout contains a line starting with "ES1."
    And stdout contains a line starting with "PS1."
    And stdout contains a line starting with "Recipe isolate-sandbox-owners:"
    And stdout contains a line starting with "PR1."
    And stdout contains a line starting with "AC2."

  @RUL-3
  Scenario: Static-site and Cucumber stacks are detected from root package.json without Astro
    Given a repository with file "package.json":
      """
      {"devDependencies":{"@cucumber/cucumber":"^10.0.0"}}
      """
    When I run kogen-canon rules on the repository with phase "build"
    Then the exit code is 0
    And stdout contains a line starting with "WB2."
    And stdout contains a line starting with "CS1."
    And stdout contains a line starting with "AC2."
    And stdout does not contain a line starting with "AS1."

  @RUL-3
  Scenario: Astro stack is detected without static-site
    Given a repository with file "package.json":
      """
      {"dependencies":{"astro":"^5.0.0"}}
      """
    When I run kogen-canon rules on the repository with phase "build"
    Then the exit code is 0
    And stdout contains a line starting with "AS1."
    And stdout contains a line starting with "AC2."
    And stdout does not contain a line starting with "WB2."

  @RUL-3
  Scenario: iOS stack is detected from project.yml
    Given a repository with file "project.yml":
      """
      name: Demo
      targets:
        Demo:
          type: application
      """
    When I run kogen-canon rules on the repository with phase "build"
    Then the exit code is 0
    And stdout contains a line starting with "IX1."
    And stdout contains a line starting with "AC2."

  @RUL-3
  Scenario: Symlinked repository root detects the same stacks and output
    Given a repository with file "go.mod":
      """
      module example.com/app

      go 1.22
      """
    And a symlink to the repository
    When I run kogen-canon rules on the repository with phase "build"
    And I run kogen-canon rules on the symlinked repository with phase "build"
    Then the exit code is 0
    And the symlinked run matches the repository run

  @RUL-4
  Scenario: Build phase prints rules, single-line recipes, and checks without breaches
    Given a repository with file "go.mod":
      """
      module example.com/app

      go 1.22
      """
    When I run kogen-canon rules on the repository with phase "build"
    Then the exit code is 0
    And stdout contains a line starting with "GT1."
    And stdout contains a line starting with "Recipe table-driven-tests:"
    And stdout contains a line starting with "Check: go-getenv (19 real problems)"
    And stdout does not contain a line starting with "Breach:"

  @RUL-4
  Scenario: Review phase prints breaches and checks without recipes
    Given a repository with file "go.mod":
      """
      module example.com/app

      go 1.22
      """
    When I run kogen-canon rules on the repository with phase "review"
    Then the exit code is 0
    And stdout contains a line starting with "Breach: GT1. tests omit table-driven cases with named subtests."
    And stdout contains a line starting with "Breach: AC2."
    And stdout contains a line starting with "Check: go-getenv (19 real problems)"
    And stdout does not contain a line starting with "Recipe "

  @RUL-4
  Scenario: Doctor phase prints build lines before review lines and ends with checks
    Given a repository with file "go.mod":
      """
      module example.com/app

      go 1.22
      """
    When I run kogen-canon rules on the repository with phase "doctor"
    Then the exit code is 0
    And stdout line "GT1." appears before "Breach: GT1."
    And stdout line "Recipe table-driven-tests:" appears before "Breach: GT1."
    And stdout line "Breach: GT1." appears before "Check: go-getenv (19 real problems)"

  @RUL-5
  Scenario: Task ranking prioritizes matching entries and build filters recipes while doctor keeps all recipes
    Given a repository with file "go.mod":
      """
      module example.com/app

      go 1.22
      """
    And a task file:
      """
      Fix flaky tests and use errors.Is when checking errors.
      """
    When I run kogen-canon rules on the repository with phase "build" and the task file
    Then the exit code is 0
    And stdout line "GT4." appears before "GT1."
    And stdout contains a line starting with "Recipe fix-slow-or-flaky-go-tests:"
    And stdout does not contain a line starting with "Recipe table-driven-tests:"
    When I run kogen-canon rules on the repository with phase "doctor" and the task file
    Then the exit code is 0
    And stdout line "GT4." appears before "GT1."
    And stdout contains a line starting with "Recipe fix-slow-or-flaky-go-tests:"
    And stdout contains a line starting with "Recipe table-driven-tests:"

  @RUL-6
  Scenario: File-glob lookup prints matching rule files once in INDEX.tsv order without reading disk
    Given an empty repository
    When I run kogen-canon with args "rules a_test.go b_test.go"
    Then the exit code is 0
    And stdout equals the concatenation of canon files:
      | rules/any/code.md  |
      | rules/any/tests.md |
      | rules/any/reuse.md |
      | rules/go/tests.md  |
      | rules/go/code.md   |

  @RUL-6
  Scenario: Slash and doublestar globs match nested paths
    Given an empty repository
    When I run kogen-canon with args "rules priv/repo/migrations/001_init.exs"
    Then the exit code is 0
    And stdout equals the concatenation of canon files:
      | rules/any/code.md           |
      | rules/any/reuse.md          |
      | rules/elixir/style.md       |
      | rules/elixir/idioms.md      |
      | rules/elixir/errors.md      |
      | rules/phoenix/ecto.md       |
      | rules/phoenix/migrations.md |

  @RUL-7
  Scenario: INDEX.tsv byte counts and rules/checks.tsv parity hold
    Given a repository with file "go.mod":
      """
      module example.com/app

      go 1.22
      """
    When I run kogen-canon rules on the repository with phase "build"
    Then the exit code is 0
    And every file-backed row in INDEX.tsv matches its file byte count
    And rules/checks.tsv matches INDEX.tsv check rows and rules output order
