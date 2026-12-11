Feature: kogen-canon rules returns the complete text of the rules that match a set of files
  This feature runs the built kogen-canon rules command with a set of file
  names and compares its stdout with the rule files of the canon.

  Scenario: A Go source file gets the Go rules that apply to it and no Elixir rule
    When rules-returns-matching-rules-in-full: I run kogen-canon rules for the files "main.go"
    Then rules-returns-matching-rules-in-full: the exit code is 0
    And rules-returns-matching-rules-in-full: stdout contains the complete text of the rule file "rules/go/code.md"
    And rules-returns-matching-rules-in-full: stdout contains no line of the rule file "rules/elixir/style.md"
    And rules-returns-matching-rules-in-full: stdout contains no line of the rule file "rules/go/tests.md"
    And rules-returns-matching-rules-in-full: stdout equals the complete text of the rule files "rules/any/code.md, rules/go/code.md" in that order

  Scenario: A Go test file gets every Go rule in full
    When rules-returns-matching-rules-in-full: I run kogen-canon rules for the files "store_test.go"
    Then rules-returns-matching-rules-in-full: the exit code is 0
    And rules-returns-matching-rules-in-full: stdout contains the complete text of the rule file "rules/go/code.md"
    And rules-returns-matching-rules-in-full: stdout contains the complete text of the rule file "rules/go/tests.md"
    And rules-returns-matching-rules-in-full: stdout contains no line of the rule file "rules/elixir/style.md"
    And rules-returns-matching-rules-in-full: stdout contains no line of the rule file "rules/elixir/exunit.md"

  Scenario: Files of two stacks get the matching rules of both
    When rules-returns-matching-rules-in-full: I run kogen-canon rules for the files "main.go, lib/shop/orders.ex"
    Then rules-returns-matching-rules-in-full: the exit code is 0
    And rules-returns-matching-rules-in-full: stdout contains the complete text of the rule file "rules/go/code.md"
    And rules-returns-matching-rules-in-full: stdout contains the complete text of the rule file "rules/elixir/style.md"
    And rules-returns-matching-rules-in-full: stdout contains the complete text of the rule file "rules/elixir/otp.md"
    And rules-returns-matching-rules-in-full: stdout contains no line of the rule file "rules/elixir/exunit.md"
    And rules-returns-matching-rules-in-full: stdout contains no line of the rule file "rules/go/tests.md"
    And rules-returns-matching-rules-in-full: stdout equals the complete text of the rule files "rules/any/code.md, rules/elixir/style.md, rules/elixir/idioms.md, rules/elixir/errors.md, rules/elixir/config.md, rules/elixir/otp.md, rules/phoenix/ecto.md, rules/phoenix/contexts.md, rules/go/code.md, rules/phoenix/suite-speed.md" in that order

  Scenario: Matching rules are never cut to a size
    When rules-returns-matching-rules-in-full: I run kogen-canon rules for the files "test/shop/orders_live_test.exs"
    Then rules-returns-matching-rules-in-full: the exit code is 0
    And rules-returns-matching-rules-in-full: stdout is more than 1500 bytes
    And rules-returns-matching-rules-in-full: stdout contains the complete text of the rule file "rules/phoenix/suite-speed.md"
    And rules-returns-matching-rules-in-full: stdout equals the complete text of the rule files "rules/any/code.md, rules/any/tests.md, rules/elixir/style.md, rules/elixir/idioms.md, rules/elixir/errors.md, rules/elixir/exunit.md, rules/elixir/exunit-stubs.md, rules/phoenix/sandbox.md, rules/phoenix/sandbox-setup.md, rules/phoenix/liveview-tests.md, rules/phoenix/suite-speed.md" in that order

  Scenario: The repository form is not cut to a size either
    Given rules-returns-matching-rules-in-full: a repository directory containing the empty files "go.mod, mix.exs"
    When rules-returns-matching-rules-in-full: I run kogen-canon rules on the repository directory with phase "doctor"
    Then rules-returns-matching-rules-in-full: the exit code is 0
    And rules-returns-matching-rules-in-full: stdout is more than 1500 bytes
