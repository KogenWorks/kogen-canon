Feature: Report init hooks declared in sibling Go files
  This feature checks that an init function assigning a package-level function variable declared in another file of the same package is reported, through the actual check command.

  Scenario: Assignment to a hook declared with a value in a sibling file
    Given detect-sibling-go-init-hook: a repository file "go.mod" containing:
      """
      module example.com/sample
      """
    And detect-sibling-go-init-hook: a repository file "library/hooks.go" containing:
      """
      package library
      var Hook = func() {}
      """
    And detect-sibling-go-init-hook: a repository file "library/register.go" containing:
      """
      package library
      func init() { Hook = func() {} }
      """
    When detect-sibling-go-init-hook: I run the check command
    Then detect-sibling-go-init-hook: the go-init findings are exactly:
      | library/register.go:2 |
    And detect-sibling-go-init-hook: the output contains the line "go-init: 1"
    And detect-sibling-go-init-hook: the exit code is 1

  Scenario: Assignment to a hook declared with only a function type in a sibling file
    Given detect-sibling-go-init-hook: a repository file "go.mod" containing:
      """
      module example.com/sample
      """
    And detect-sibling-go-init-hook: a repository file "library/hooks.go" containing:
      """
      package library
      var Hook func()
      """
    And detect-sibling-go-init-hook: a repository file "library/register.go" containing:
      """
      package library
      func init() { Hook = func() {} }
      """
    When detect-sibling-go-init-hook: I run the check command
    Then detect-sibling-go-init-hook: the go-init findings are exactly:
      | library/register.go:2 |

  Scenario: A local variable named like a sibling hook is clean
    Given detect-sibling-go-init-hook: a repository file "go.mod" containing:
      """
      module example.com/sample
      """
    And detect-sibling-go-init-hook: a repository file "library/hooks.go" containing:
      """
      package library
      var Hook = func() {}
      """
    And detect-sibling-go-init-hook: a repository file "library/register.go" containing:
      """
      package library
      func init() { Hook := func() {}; Hook() }
      """
    When detect-sibling-go-init-hook: I run the check command
    Then detect-sibling-go-init-hook: there are no go-init findings
    And detect-sibling-go-init-hook: the exit code is 0

  Scenario: Declarations from another directory or another package supply no match
    Given detect-sibling-go-init-hook: a repository file "go.mod" containing:
      """
      module example.com/sample
      """
    And detect-sibling-go-init-hook: a repository file "elsewhere/hooks.go" containing:
      """
      package library
      var Hook = func() {}
      """
    And detect-sibling-go-init-hook: a repository file "library/foreign.go" containing:
      """
      package foreign
      var Hook = func() {}
      """
    And detect-sibling-go-init-hook: a repository file "library/register.go" containing:
      """
      package library
      func init() { Hook = func() {} }
      """
    When detect-sibling-go-init-hook: I run the check command
    Then detect-sibling-go-init-hook: there are no go-init findings
    And detect-sibling-go-init-hook: the exit code is 0

  Scenario: Single-file findings and harmless initialization are unchanged beside a sibling
    Given detect-sibling-go-init-hook: a repository file "go.mod" containing:
      """
      module example.com/sample
      """
    And detect-sibling-go-init-hook: a repository file "library/hook.go" containing:
      """
      package library
      var Hook = func() {}
      func init() { Hook = func() {} }
      """
    And detect-sibling-go-init-hook: a repository file "tables/tables.go" containing:
      """
      package tables
      var table [2]int
      var ready bool
      """
    And detect-sibling-go-init-hook: a repository file "tables/init.go" containing:
      """
      package tables
      func init() {
          for i := range table { table[i] = i * i }
          ready = true
      }
      """
    When detect-sibling-go-init-hook: I run the check command
    Then detect-sibling-go-init-hook: the go-init findings are exactly:
      | library/hook.go:3 |
