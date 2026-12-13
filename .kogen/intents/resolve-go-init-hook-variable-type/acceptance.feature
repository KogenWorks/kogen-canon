Feature: Resolve the variable an init assigns before reporting go-init
  This feature checks, through the built check command, that go-init reports an init function only when the package variable it assigns is really a function hook.

  Scenario: A hook variable of a named function type is reported
    Given resolve-go-init-hook-variable-type: a repository file "go.mod" containing:
      """
      module example.com/sample
      """
    And resolve-go-init-hook-variable-type: a repository file "hook.go" containing:
      """
      package sample
      type Hook func()
      var onStart Hook
      func init() { onStart = func() {} }
      """
    When resolve-go-init-hook-variable-type: I run the check command
    Then resolve-go-init-hook-variable-type: the go-init findings are exactly:
      | hook.go:4 |
    And resolve-go-init-hook-variable-type: the output contains the line "go-init: 1"
    And resolve-go-init-hook-variable-type: the exit code is 1

  Scenario: A hook variable of a named function type declared in a sibling file is reported
    Given resolve-go-init-hook-variable-type: a repository file "go.mod" containing:
      """
      module example.com/sample
      """
    And resolve-go-init-hook-variable-type: a repository file "types.go" containing:
      """
      package sample
      type Hook func()
      """
    And resolve-go-init-hook-variable-type: a repository file "hook.go" containing:
      """
      package sample
      var onStart Hook
      """
    And resolve-go-init-hook-variable-type: a repository file "register.go" containing:
      """
      package sample
      func init() { onStart = func() {} }
      """
    When resolve-go-init-hook-variable-type: I run the check command
    Then resolve-go-init-hook-variable-type: the go-init findings are exactly:
      | register.go:2 |

  Scenario: A variable initialised with a declared function is reported
    Given resolve-go-init-hook-variable-type: a repository file "go.mod" containing:
      """
      module example.com/sample
      """
    And resolve-go-init-hook-variable-type: a repository file "hook.go" containing:
      """
      package sample
      func noop() {}
      var onStart = noop
      func init() { onStart = noop }
      """
    When resolve-go-init-hook-variable-type: I run the check command
    Then resolve-go-init-hook-variable-type: the go-init findings are exactly:
      | hook.go:4 |

  Scenario: A variable initialised with a function declared in a sibling file is reported
    Given resolve-go-init-hook-variable-type: a repository file "go.mod" containing:
      """
      module example.com/sample
      """
    And resolve-go-init-hook-variable-type: a repository file "funcs.go" containing:
      """
      package sample
      func noop() {}
      """
    And resolve-go-init-hook-variable-type: a repository file "hook.go" containing:
      """
      package sample
      var onStart = noop
      """
    And resolve-go-init-hook-variable-type: a repository file "register.go" containing:
      """
      package sample
      func init() { onStart = noop }
      """
    When resolve-go-init-hook-variable-type: I run the check command
    Then resolve-go-init-hook-variable-type: the go-init findings are exactly:
      | register.go:2 |

  Scenario: Assigning the data name of a mixed variable group is clean
    Given resolve-go-init-hook-variable-type: a repository file "go.mod" containing:
      """
      module example.com/sample
      """
    And resolve-go-init-hook-variable-type: a repository file "hook.go" containing:
      """
      package sample
      var count, cb = 1, func() {}
      func init() { count = 2 }
      """
    When resolve-go-init-hook-variable-type: I run the check command
    Then resolve-go-init-hook-variable-type: there are no go-init findings
    And resolve-go-init-hook-variable-type: the exit code is 0

  Scenario: Assigning the function name of a mixed variable group is reported
    Given resolve-go-init-hook-variable-type: a repository file "go.mod" containing:
      """
      module example.com/sample
      """
    And resolve-go-init-hook-variable-type: a repository file "hook.go" containing:
      """
      package sample
      var count, cb = 1, func() {}
      func init() { cb = func() {} }
      """
    When resolve-go-init-hook-variable-type: I run the check command
    Then resolve-go-init-hook-variable-type: the go-init findings are exactly:
      | hook.go:3 |

  Scenario: Local closures and shadowing variables are clean
    Given resolve-go-init-hook-variable-type: a repository file "go.mod" containing:
      """
      module example.com/sample
      """
    And resolve-go-init-hook-variable-type: a repository file "hook.go" containing:
      """
      package sample
      type Hook func()
      var onStart Hook
      func init() {
          var local func()
          local = func() {}
          local()
          onStart := func() {}
          onStart()
      }
      """
    When resolve-go-init-hook-variable-type: I run the check command
    Then resolve-go-init-hook-variable-type: there are no go-init findings
    And resolve-go-init-hook-variable-type: the exit code is 0

  Scenario: Named data types and data values are clean
    Given resolve-go-init-hook-variable-type: a repository file "go.mod" containing:
      """
      module example.com/sample
      """
    And resolve-go-init-hook-variable-type: a repository file "hook.go" containing:
      """
      package sample
      type Count int
      var total Count
      var size = 3
      var limit = size
      func init() { total = 1; limit = 2 }
      """
    When resolve-go-init-hook-variable-type: I run the check command
    Then resolve-go-init-hook-variable-type: there are no go-init findings
    And resolve-go-init-hook-variable-type: the exit code is 0

  Scenario: Hooks declared with a literal or a function type in a sibling file are still reported
    Given resolve-go-init-hook-variable-type: a repository file "go.mod" containing:
      """
      module example.com/sample
      """
    And resolve-go-init-hook-variable-type: a repository file "literal.go" containing:
      """
      package sample
      var Literal = func() {}
      """
    And resolve-go-init-hook-variable-type: a repository file "typed.go" containing:
      """
      package sample
      var Typed func()
      """
    And resolve-go-init-hook-variable-type: a repository file "register.go" containing:
      """
      package sample
      func init() {
          Literal = func() {}
          Typed = func() {}
      }
      """
    When resolve-go-init-hook-variable-type: I run the check command
    Then resolve-go-init-hook-variable-type: the go-init findings are exactly:
      | register.go:2 |
