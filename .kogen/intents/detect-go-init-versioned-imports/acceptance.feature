Feature: Report init side effects through versioned Go imports
  This feature checks that an unaliased import whose path ends in a canonical major version suffix is named by the path element before the suffix, so the go-init check sees its calls in init, through the actual check command.

  Scenario: An unaliased /v2 import is named by the path element before the suffix
    Given detect-go-init-versioned-imports: a repository file "go.mod" containing:
      """
      module example.com/sample
      """
    And detect-go-init-versioned-imports: a repository file "library/register.go" containing:
      """
      package library
      import "example.com/metrics/v2"
      func init() { metrics.Register() }
      """
    When detect-go-init-versioned-imports: I run the check command
    Then detect-go-init-versioned-imports: the go-init findings are exactly:
      | library/register.go:3 |
    And detect-go-init-versioned-imports: the output contains the line "go-init: 1"
    And detect-go-init-versioned-imports: the exit code is 1

  Scenario: An unaliased /v10 import is named by the path element before the suffix
    Given detect-go-init-versioned-imports: a repository file "go.mod" containing:
      """
      module example.com/sample
      """
    And detect-go-init-versioned-imports: a repository file "library/register.go" containing:
      """
      package library
      import "example.com/metrics/v10"
      func init() { metrics.Register() }
      """
    When detect-go-init-versioned-imports: I run the check command
    Then detect-go-init-versioned-imports: the go-init findings are exactly:
      | library/register.go:3 |
    And detect-go-init-versioned-imports: the output contains the line "go-init: 1"
    And detect-go-init-versioned-imports: the exit code is 1

  Scenario: An init with several calls to a versioned import is reported once
    Given detect-go-init-versioned-imports: a repository file "go.mod" containing:
      """
      module example.com/sample
      """
    And detect-go-init-versioned-imports: a repository file "library/register.go" containing:
      """
      package library
      import "example.com/metrics/v2"
      func init() { metrics.Register(); metrics.Flush() }
      """
    When detect-go-init-versioned-imports: I run the check command
    Then detect-go-init-versioned-imports: the go-init findings are exactly:
      | library/register.go:3 |
    And detect-go-init-versioned-imports: the output contains the line "go-init: 1"

  Scenario: An explicitly aliased versioned import is reported and unsuffixed and aliased imports keep their findings
    Given detect-go-init-versioned-imports: a repository file "go.mod" containing:
      """
      module example.com/sample
      """
    And detect-go-init-versioned-imports: a repository file "library/aliased.go" containing:
      """
      package library
      import m "example.com/metrics/v2"
      func init() { m.Register() }
      """
    And detect-go-init-versioned-imports: a repository file "library/plain.go" containing:
      """
      package library
      import "example.com/metrics"
      func init() { metrics.Register() }
      """
    When detect-go-init-versioned-imports: I run the check command
    Then detect-go-init-versioned-imports: the go-init findings are exactly:
      | library/aliased.go:3 |
      | library/plain.go:3 |
    And detect-go-init-versioned-imports: the output contains the line "go-init: 2"

  Scenario: A local metrics variable is clean when the package has a different explicit alias
    Given detect-go-init-versioned-imports: a repository file "go.mod" containing:
      """
      module example.com/sample
      """
    And detect-go-init-versioned-imports: a repository file "library/register.go" containing:
      """
      package library
      import m "example.com/metrics/v2"
      type registry struct{}
      func (registry) Register() {}
      func Name() string { return m.Name }
      func init() { var metrics registry; metrics.Register() }
      """
    When detect-go-init-versioned-imports: I run the check command
    Then detect-go-init-versioned-imports: there are no go-init findings
    And detect-go-init-versioned-imports: the exit code is 0

  Scenario: Explicit blank and dot names override inference
    Given detect-go-init-versioned-imports: a repository file "go.mod" containing:
      """
      module example.com/sample
      """
    And detect-go-init-versioned-imports: a repository file "library/blank.go" containing:
      """
      package library
      import _ "example.com/metrics/v2"
      type registry struct{}
      func (registry) Register() {}
      func init() { var metrics registry; metrics.Register() }
      """
    And detect-go-init-versioned-imports: a repository file "library/dot.go" containing:
      """
      package library
      import . "example.com/stats/v3"
      type registry struct{}
      func (registry) Register() {}
      func init() { var stats registry; stats.Register() }
      """
    When detect-go-init-versioned-imports: I run the check command
    Then detect-go-init-versioned-imports: there are no go-init findings
    And detect-go-init-versioned-imports: the exit code is 0

  Scenario: v1, v02 and other trailing numbers are not major version suffixes
    Given detect-go-init-versioned-imports: a repository file "go.mod" containing:
      """
      module example.com/sample
      """
    And detect-go-init-versioned-imports: a repository file "library/one.go" containing:
      """
      package library
      import "example.com/metrics/v1"
      func init() { metrics.Register() }
      """
    And detect-go-init-versioned-imports: a repository file "library/zero.go" containing:
      """
      package library
      import "example.com/stats/v02"
      func init() { stats.Register() }
      """
    And detect-go-init-versioned-imports: a repository file "library/digit.go" containing:
      """
      package library
      import "example.com/queue3"
      func init() { queue.Register() }
      """
    When detect-go-init-versioned-imports: I run the check command
    Then detect-go-init-versioned-imports: there are no go-init findings
    And detect-go-init-versioned-imports: the exit code is 0

  Scenario: The path element itself still names a v1, v02 or trailing-number import
    Given detect-go-init-versioned-imports: a repository file "go.mod" containing:
      """
      module example.com/sample
      """
    And detect-go-init-versioned-imports: a repository file "library/one.go" containing:
      """
      package library
      import "example.com/metrics/v1"
      func init() { v1.Register() }
      """
    And detect-go-init-versioned-imports: a repository file "library/zero.go" containing:
      """
      package library
      import "example.com/stats/v02"
      func init() { v02.Register() }
      """
    And detect-go-init-versioned-imports: a repository file "library/digit.go" containing:
      """
      package library
      import "example.com/queue3"
      func init() { queue3.Register() }
      """
    When detect-go-init-versioned-imports: I run the check command
    Then detect-go-init-versioned-imports: the go-init findings are exactly:
      | library/digit.go:3 |
      | library/one.go:3 |
      | library/zero.go:3 |
    And detect-go-init-versioned-imports: the output contains the line "go-init: 3"

  Scenario: Exclusions and local calls keep their results beside versioned imports
    Given detect-go-init-versioned-imports: a repository file "go.mod" containing:
      """
      module example.com/sample
      """
    And detect-go-init-versioned-imports: a repository file "cmd/tool/main.go" containing:
      """
      package main
      import "example.com/metrics/v2"
      func init() { metrics.Register() }
      func main() {}
      """
    And detect-go-init-versioned-imports: a repository file "testdata/harness/h.go" containing:
      """
      package library
      import "example.com/metrics/v2"
      func init() { metrics.Register() }
      """
    And detect-go-init-versioned-imports: a repository file "library/local.go" containing:
      """
      package library
      import "example.com/metrics/v2"
      func register() {}
      func Name() string { return metrics.Name }
      func init() { register() }
      """
    And detect-go-init-versioned-imports: a repository file "library/real.go" containing:
      """
      package library
      import "example.com/metrics/v2"
      func init() { metrics.Register() }
      """
    When detect-go-init-versioned-imports: I run the check command
    Then detect-go-init-versioned-imports: the go-init findings are exactly:
      | library/real.go:3 |
    And detect-go-init-versioned-imports: the output contains the line "go-init: 1"
