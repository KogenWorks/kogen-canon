Feature: Parse go.mod with golang.org/x/mod/modfile
  This feature runs the built kogen-canon binary on fixture folders and checks
  that go.mod parsing uses Go's own strict modfile parser in both rules and check.

  Scenario: Excluded PostgreSQL dependency does not enable PostgreSQL rules
    Given canon-reads-go-modules-with-gos-own-parser: a fixture file "go.mod" containing:
      """
      module example.com/app

      exclude (
      	github.com/lib/pq v1.10.9
      )
      """
    When canon-reads-go-modules-with-gos-own-parser: I run kogen-canon rules on the fixture for phase "build"
    Then canon-reads-go-modules-with-gos-own-parser: it exits 0 with no stdout line starting with "PR1."

  Scenario: Replaced and commented PostgreSQL dependencies do not enable PostgreSQL rules
    Given canon-reads-go-modules-with-gos-own-parser: a fixture file "go.mod" containing:
      """
      module example.com/app

      // require github.com/lib/pq v1.10.9
      replace github.com/lib/pq v1.10.9 => example.com/other v1.0.0
      """
    When canon-reads-go-modules-with-gos-own-parser: I run kogen-canon rules on the fixture for phase "build"
    Then canon-reads-go-modules-with-gos-own-parser: it exits 0 with no stdout line starting with "PR1."

  Scenario: Quoted PostgreSQL require enables PostgreSQL rules
    Given canon-reads-go-modules-with-gos-own-parser: a fixture file "go.mod" containing:
      """
      module example.com/app

      require "github.com/lib/pq" v1.10.9
      """
    When canon-reads-go-modules-with-gos-own-parser: I run kogen-canon rules on the fixture for phase "build"
    Then canon-reads-go-modules-with-gos-own-parser: it exits 0 with a stdout line starting with "PR1."

  Scenario Outline: Unquoted single-line, block and indirect requires enable PostgreSQL and Cucumber rules
    Given canon-reads-go-modules-with-gos-own-parser: a fixture file "go.mod" containing:
      """
      <manifest>
      """
    When canon-reads-go-modules-with-gos-own-parser: I run kogen-canon rules on the fixture for phase "build"
    Then canon-reads-go-modules-with-gos-own-parser: it exits 0 with a stdout line starting with "<prefix>"

    Examples:
      | manifest                                                                          | prefix |
      | module example.com/app\nrequire github.com/lib/pq v1.10.9                         | PR1.   |
      | module example.com/app\nrequire (\n\tgithub.com/jackc/pgx/v5 v5.2.0 // indirect\n) | PR1.   |
      | module example.com/app\nrequire github.com/cucumber/godog v0.14.0                 | CS1.   |
      | module example.com/app\nrequire (\n\tgithub.com/cucumber/godog v0.14.0\n)         | CS1.   |

  Scenario: Quoted module name is treated like an unquoted module name by check
    Given canon-reads-go-modules-with-gos-own-parser: a fixture file "go.mod" containing:
      """
      module "github.com/KogenWorks/kogen-doctor"
      """
    And canon-reads-go-modules-with-gos-own-parser: a fixture file "client.go" containing:
      """
      package client
      const endpoint = "https://api.openai.com/v1"
      """
    When canon-reads-go-modules-with-gos-own-parser: I run kogen-canon check on the fixture
    Then canon-reads-go-modules-with-gos-own-parser: check exits 1 and reports provider finding "client.go:2"

  Scenario: Syntax error in go.mod fails both rules and check with exit 2
    Given canon-reads-go-modules-with-gos-own-parser: a fixture file "go.mod" containing:
      """
      module example.com/app
      require (
      	github.com/lib/pq
      """
    When canon-reads-go-modules-with-gos-own-parser: I run kogen-canon rules on the fixture for phase "build"
    And canon-reads-go-modules-with-gos-own-parser: I run kogen-canon check on the fixture
    Then canon-reads-go-modules-with-gos-own-parser: rules exits 2 with empty stdout and stderr naming "go.mod"
    And canon-reads-go-modules-with-gos-own-parser: check exits 2 with empty stdout and stderr naming "go.mod"

  Scenario: Empty go.mod and go.mod without a module line still succeed
    Given canon-reads-go-modules-with-gos-own-parser: an empty fixture file "go.mod"
    When canon-reads-go-modules-with-gos-own-parser: I run kogen-canon rules on the fixture for phase "build"
    Then canon-reads-go-modules-with-gos-own-parser: it exits 0 with a stdout line starting with "GT1."
    Given canon-reads-go-modules-with-gos-own-parser: a fixture file "go.mod" containing:
      """
      require github.com/lib/pq v1.10.9
      """
    When canon-reads-go-modules-with-gos-own-parser: I run kogen-canon rules on the fixture for phase "build"
    Then canon-reads-go-modules-with-gos-own-parser: it exits 0 with a stdout line starting with "PR1."

  Scenario: Legacy go.mod regexes are removed and golang.org/x/mod/modfile is recorded
    Then canon-reads-go-modules-with-gos-own-parser: goDep and goModule are absent and no non-test Go file applies a regexp to go.mod content
    And canon-reads-go-modules-with-gos-own-parser: go.mod requires "golang.org/x/mod", go.sum exists, and no vendor directory exists

  Scenario: The repository's own checks pass
    Then canon-reads-go-modules-with-gos-own-parser: make check passes in the repository
