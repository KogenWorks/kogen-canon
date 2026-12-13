Feature: Detect indirect global hook initializers in go-init
  This feature checks, through the built check command on real temporary Go files, that go-init reports a library init that installs a package function hook declared through another variable or an explicit conversion.

  Scenario: A hook variable initialised with a declared function is still reported
    Given detect-indirect-global-hook-initializers: a repository file "go.mod" containing:
      """
      module example.com/sample
      """
    And detect-indirect-global-hook-initializers: a repository file "hook.go" containing:
      """
      package sample
      func noop() {}
      var hook = noop
      func init() { hook = func() {} }
      """
    When detect-indirect-global-hook-initializers: I run the check command
    Then detect-indirect-global-hook-initializers: the go-init findings are exactly:
      | hook.go:4 |
    And detect-indirect-global-hook-initializers: the output contains the line "go-init: 1"
    And detect-indirect-global-hook-initializers: the exit code is 1

  Scenario: A hook variable initialised with another hook variable is reported
    Given detect-indirect-global-hook-initializers: a repository file "go.mod" containing:
      """
      module example.com/sample
      """
    And detect-indirect-global-hook-initializers: a repository file "hook.go" containing:
      """
      package sample
      func noop() {}
      var first = noop
      var hook = first
      func init() { hook = func() {} }
      """
    When detect-indirect-global-hook-initializers: I run the check command
    Then detect-indirect-global-hook-initializers: the go-init findings are exactly:
      | hook.go:5 |

  Scenario: A hook variable initialised through a chain of variables is reported once
    Given detect-indirect-global-hook-initializers: a repository file "go.mod" containing:
      """
      module example.com/sample
      """
    And detect-indirect-global-hook-initializers: a repository file "hook.go" containing:
      """
      package sample
      func noop() {}
      var first = noop
      var second = first
      var hook = second
      var other = second
      func init() {
          hook = func() {}
          other = func() {}
      }
      """
    When detect-indirect-global-hook-initializers: I run the check command
    Then detect-indirect-global-hook-initializers: the go-init findings are exactly:
      | hook.go:7 |

  Scenario: A hook variable initialised with an explicit function conversion is reported
    Given detect-indirect-global-hook-initializers: a repository file "go.mod" containing:
      """
      module example.com/sample
      """
    And detect-indirect-global-hook-initializers: a repository file "hook.go" containing:
      """
      package sample
      func noop() {}
      var hook = (func())(noop)
      func init() { hook = func() {} }
      """
    When detect-indirect-global-hook-initializers: I run the check command
    Then detect-indirect-global-hook-initializers: the go-init findings are exactly:
      | hook.go:4 |

  Scenario: A hook variable initialised with an explicit named function type conversion is reported
    Given detect-indirect-global-hook-initializers: a repository file "go.mod" containing:
      """
      module example.com/sample
      """
    And detect-indirect-global-hook-initializers: a repository file "hook.go" containing:
      """
      package sample
      type Handler func()
      func noop() {}
      var hook = Handler(noop)
      func init() { hook = func() {} }
      """
    When detect-indirect-global-hook-initializers: I run the check command
    Then detect-indirect-global-hook-initializers: the go-init findings are exactly:
      | hook.go:5 |

  Scenario: Declarations split across sibling files are followed
    Given detect-indirect-global-hook-initializers: a repository file "go.mod" containing:
      """
      module example.com/sample
      """
    And detect-indirect-global-hook-initializers: a repository file "funcs.go" containing:
      """
      package sample
      func noop() {}
      """
    And detect-indirect-global-hook-initializers: a repository file "chain.go" containing:
      """
      package sample
      var first = noop
      var second = first
      """
    And detect-indirect-global-hook-initializers: a repository file "hook.go" containing:
      """
      package sample
      var hook = second
      var converted = (func())(first)
      """
    And detect-indirect-global-hook-initializers: a repository file "register.go" containing:
      """
      package sample
      func init() { hook = func() {} }
      """
    When detect-indirect-global-hook-initializers: I run the check command
    Then detect-indirect-global-hook-initializers: the go-init findings are exactly:
      | register.go:2 |

  Scenario: The value at the name own position in a grouped declaration decides
    Given detect-indirect-global-hook-initializers: a repository file "go.mod" containing:
      """
      module example.com/sample
      """
    And detect-indirect-global-hook-initializers: a repository file "hook.go" containing:
      """
      package sample
      func noop() {}
      var (
          count, first = 1, noop
          hook, total = first, count
          scalar = count
      )
      func init() { hook = func() {} }
      """
    When detect-indirect-global-hook-initializers: I run the check command
    Then detect-indirect-global-hook-initializers: the go-init findings are exactly:
      | hook.go:8 |

  Scenario: Grouped data names stay clean
    Given detect-indirect-global-hook-initializers: a repository file "go.mod" containing:
      """
      module example.com/sample
      """
    And detect-indirect-global-hook-initializers: a repository file "hook.go" containing:
      """
      package sample
      func noop() {}
      var (
          count, first = 1, noop
          hook, total = first, count
          scalar = count
      )
      func init() {
          count = 2
          total = 3
          scalar = 4
      }
      """
    When detect-indirect-global-hook-initializers: I run the check command
    Then detect-indirect-global-hook-initializers: there are no go-init findings
    And detect-indirect-global-hook-initializers: the exit code is 0

  Scenario: Cycles and unknown names stop without a finding
    Given detect-indirect-global-hook-initializers: a repository file "go.mod" containing:
      """
      module example.com/sample
      """
    And detect-indirect-global-hook-initializers: a repository file "hook.go" containing:
      """
      package sample
      var a = b
      var b = a
      var c = missing
      func init() {
          a = nil
          b = nil
          c = nil
      }
      """
    When detect-indirect-global-hook-initializers: I run the check command
    Then detect-indirect-global-hook-initializers: there are no go-init findings
    And detect-indirect-global-hook-initializers: the exit code is 0

  Scenario: Scalar chains and local shadows stay clean
    Given detect-indirect-global-hook-initializers: a repository file "go.mod" containing:
      """
      module example.com/sample
      """
    And detect-indirect-global-hook-initializers: a repository file "hook.go" containing:
      """
      package sample
      func noop() {}
      var size = 3
      var limit = size
      var again = limit
      var first = noop
      var hook = first
      func init() {
          limit = 2
          again = 4
          hook := func() {}
          hook()
          var first func()
          first = func() {}
          first()
      }
      """
    When detect-indirect-global-hook-initializers: I run the check command
    Then detect-indirect-global-hook-initializers: there are no go-init findings
    And detect-indirect-global-hook-initializers: the exit code is 0

  Scenario: Test files, main packages and isolated harnesses stay clean
    Given detect-indirect-global-hook-initializers: a repository file "go.mod" containing:
      """
      module example.com/sample
      """
    And detect-indirect-global-hook-initializers: a repository file "testfile/hook.go" containing:
      """
      package testfile
      func noop() {}
      var first = noop
      var hook = first
      """
    And detect-indirect-global-hook-initializers: a repository file "testfile/register_test.go" containing:
      """
      package testfile
      func init() { hook = func() {} }
      """
    And detect-indirect-global-hook-initializers: a repository file "app/main.go" containing:
      """
      package main
      func noop() {}
      var first = noop
      var hook = first
      func init() { hook = func() {} }
      func main() {}
      """
    And detect-indirect-global-hook-initializers: a repository file "harness/hook.go" containing:
      """
      package harness
      func noop() {}
      var first = noop
      var hook = first
      func init() { hook = func() {} }
      """
    When detect-indirect-global-hook-initializers: I run the check command
    Then detect-indirect-global-hook-initializers: there are no go-init findings
    And detect-indirect-global-hook-initializers: the exit code is 0
