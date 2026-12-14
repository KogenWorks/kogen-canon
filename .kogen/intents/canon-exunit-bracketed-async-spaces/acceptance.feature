Feature: Recognize spaced async in bracketed ExUnit options
  This feature runs the actual kogen-canon check command on Elixir fixture repositories whose test modules pass their options to a Case module in a bracketed list, with spaces or tabs between async: and true.

  Scenario: The reported single-line bracketed async option with two spaces is accepted
    Given canon-exunit-bracketed-async-spaces: a repository file "mix.exs" containing:
      """
      defmodule App.MixProject do
      end
      """
    And canon-exunit-bracketed-async-spaces: a repository file "test/demo_test.exs" containing:
      """
      import ExUnit.CaptureLog
      use ExUnit.Case, [async:  true]
      """
    When canon-exunit-bracketed-async-spaces: I run the check command
    Then canon-exunit-bracketed-async-spaces: the exit code is 0
    And canon-exunit-bracketed-async-spaces: there are no findings

  Scenario: Any horizontal whitespace between async and true is accepted in bracketed lists
    Given canon-exunit-bracketed-async-spaces: a repository file "mix.exs" containing:
      """
      defmodule App.MixProject do
      end
      """
    And canon-exunit-bracketed-async-spaces: a repository file "test/tab_test.exs" containing, with <TAB> as a tab character:
      """
      use Tab.Case, [async:<TAB>true]
      """
    And canon-exunit-bracketed-async-spaces: a repository file "test/wide_test.exs" containing:
      """
      use Wide.Case, [async:     true]
      """
    And canon-exunit-bracketed-async-spaces: a repository file "test/first_test.exs" containing:
      """
      use First.Case, [async:  true, tag: :fast]
      """
    And canon-exunit-bracketed-async-spaces: a repository file "test/last_test.exs" containing:
      """
      use Last.DataCase, [tag: :slow, async:  true ]
      """
    And canon-exunit-bracketed-async-spaces: a repository file "test/mixed_test.exs" containing, with <TAB> as a tab character:
      """
      use Mixed.Case, [tag: :slow, async: <TAB> true]
      """
    And canon-exunit-bracketed-async-spaces: a repository file "test/lines_test.exs" containing:
      """
      use Lines.Case, [
        tag: :slow,
        async:  true
      ]
      """
    When canon-exunit-bracketed-async-spaces: I run the check command
    Then canon-exunit-bracketed-async-spaces: the exit code is 0
    And canon-exunit-bracketed-async-spaces: there are no findings

  Scenario: Serial modules with spaced bracketed options are still reported
    Given canon-exunit-bracketed-async-spaces: a repository file "mix.exs" containing:
      """
      defmodule App.MixProject do
      end
      """
    And canon-exunit-bracketed-async-spaces: a repository file "test/false_test.exs" containing:
      """
      use False.Case, [async:  false]
      """
    And canon-exunit-bracketed-async-spaces: a repository file "test/tab_false_test.exs" containing, with <TAB> as a tab character:
      """
      use TabFalse.Case, [async:<TAB>false]
      """
    And canon-exunit-bracketed-async-spaces: a repository file "test/empty_test.exs" containing:
      """
      use Empty.Case, []
      """
    And canon-exunit-bracketed-async-spaces: a repository file "test/omitted_test.exs" containing:
      """
      use Omitted.Case, [tag:  :slow]
      """
    And canon-exunit-bracketed-async-spaces: a repository file "test/trueish_test.exs" containing:
      """
      use Trueish.Case, [async:  trueish]
      """
    And canon-exunit-bracketed-async-spaces: a repository file "test/nested_test.exs" containing:
      """
      use Nested.Case, [tag: [async:  true]]
      """
    And canon-exunit-bracketed-async-spaces: a repository file "test/expression_test.exs" containing:
      """
      use Expression.Case, [async:  true] ++ [tag: :slow]
      """
    And canon-exunit-bracketed-async-spaces: a repository file "test/plain_test.exs" containing:
      """
      use Plain.Case
      """
    When canon-exunit-bracketed-async-spaces: I run the check command
    Then canon-exunit-bracketed-async-spaces: the exit code is 1
    And canon-exunit-bracketed-async-spaces: the findings are exactly:
      | exunit-serial-without-reason test/false_test.exs:1 |
      | exunit-serial-without-reason test/tab_false_test.exs:1 |
      | exunit-serial-without-reason test/empty_test.exs:1 |
      | exunit-serial-without-reason test/omitted_test.exs:1 |
      | exunit-serial-without-reason test/trueish_test.exs:1 |
      | exunit-serial-without-reason test/nested_test.exs:1 |
      | exunit-serial-without-reason test/expression_test.exs:1 |
      | exunit-serial-without-reason test/plain_test.exs:1 |
    And canon-exunit-bracketed-async-spaces: the existing Go test TestExUnitAsyncMustBeTrue passes
