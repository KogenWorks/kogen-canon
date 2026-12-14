Feature: Recognize multi-line bracketed ExUnit async options
  This feature runs the actual kogen-canon check command on Elixir fixture repositories whose test modules pass their options to a Case module in a bracketed list that spans several lines.

  Scenario: The reported multi-line bracketed async option is accepted
    Given canon-exunit-multiline-bracketed-async: a repository file "mix.exs" containing:
      """
      defmodule App.MixProject do
      end
      """
    And canon-exunit-multiline-bracketed-async: a repository file "test/demo_test.exs" containing:
      """
      import ExUnit.CaptureLog
      use ExUnit.Case, [
        async: true
      ]
      """
    When canon-exunit-multiline-bracketed-async: I run the check command
    Then canon-exunit-multiline-bracketed-async: the exit code is 0
    And canon-exunit-multiline-bracketed-async: there are no findings

  Scenario: Bracketed async true is accepted across lines and with extra spacing
    Given canon-exunit-multiline-bracketed-async: a repository file "mix.exs" containing:
      """
      defmodule App.MixProject do
      end
      """
    And canon-exunit-multiline-bracketed-async: a repository file "test/first_test.exs" containing:
      """
      use ExUnit.Case, [
        tag: :slow,
        async:   true
      ]
      """
    And canon-exunit-multiline-bracketed-async: a repository file "test/third_test.exs" containing:
      """
      use Third.Case, [
        async: true,
        tag: :fast,
      ]
      """
    And canon-exunit-multiline-bracketed-async: a repository file "test/fourth_test.exs" containing:
      """
      use Fourth.Case, [async: true
      ]
      """
    And canon-exunit-multiline-bracketed-async: a repository file "test/fifth_test.exs" containing:
      """
      use Fifth.Case, [
        async:  true
      ]
      """
    When canon-exunit-multiline-bracketed-async: I run the check command
    Then canon-exunit-multiline-bracketed-async: the exit code is 0
    And canon-exunit-multiline-bracketed-async: there are no findings

  Scenario: Multi-line bracketed lists without async true are still reported
    Given canon-exunit-multiline-bracketed-async: a repository file "mix.exs" containing:
      """
      defmodule App.MixProject do
      end
      """
    And canon-exunit-multiline-bracketed-async: a repository file "test/omitted_test.exs" containing:
      """
      use ExUnit.Case, [
        tag: :slow
      ]
      """
    And canon-exunit-multiline-bracketed-async: a repository file "test/false_test.exs" containing:
      """
      use ExUnit.Case, [
        async: false
      ]
      """
    And canon-exunit-multiline-bracketed-async: a repository file "test/spaced_false_test.exs" containing:
      """
      use Spaced.Case, [
        tag: :slow,
        async:   false
      ]
      """
    And canon-exunit-multiline-bracketed-async: a repository file "test/nested_test.exs" containing:
      """
      use ExUnit.Case, [
        tag: [async: true]
      ]
      """
    And canon-exunit-multiline-bracketed-async: a repository file "test/nested_lines_test.exs" containing:
      """
      use Nested.Case, [
        tag: [
          async: true
        ]
      ]
      """
    And canon-exunit-multiline-bracketed-async: a repository file "test/expression_test.exs" containing:
      """
      use Expression.Case, [
        async: true
      ] ++ [
        tag: :slow
      ]
      """
    When canon-exunit-multiline-bracketed-async: I run the check command
    Then canon-exunit-multiline-bracketed-async: the exit code is 1
    And canon-exunit-multiline-bracketed-async: the findings are exactly:
      | exunit-serial-without-reason test/omitted_test.exs:1 |
      | exunit-serial-without-reason test/false_test.exs:1 |
      | exunit-serial-without-reason test/spaced_false_test.exs:1 |
      | exunit-serial-without-reason test/nested_test.exs:1 |
      | exunit-serial-without-reason test/nested_lines_test.exs:1 |
      | exunit-serial-without-reason test/expression_test.exs:1 |

  Scenario: A serial module after a multi-line bracketed list is reported on its own line
    Given canon-exunit-multiline-bracketed-async: a repository file "mix.exs" containing:
      """
      defmodule App.MixProject do
      end
      """
    And canon-exunit-multiline-bracketed-async: a repository file "test/two_test.exs" containing:
      """
      use ExUnit.Case, [
        async: true
      ]
      use App.DataCase
      """
    When canon-exunit-multiline-bracketed-async: I run the check command
    Then canon-exunit-multiline-bracketed-async: the exit code is 1
    And canon-exunit-multiline-bracketed-async: the findings are exactly:
      | exunit-serial-without-reason test/two_test.exs:4 |

  Scenario: Single-line bracketed and unbracketed forms keep their behavior
    Given canon-exunit-multiline-bracketed-async: a repository file "mix.exs" containing:
      """
      defmodule App.MixProject do
      end
      """
    And canon-exunit-multiline-bracketed-async: a repository file "test/bracketed_test.exs" containing:
      """
      use Bracketed.Case, [async: true]
      """
    And canon-exunit-multiline-bracketed-async: a repository file "test/bare_test.exs" containing:
      """
      use Bare.Case, async: true
      """
    And canon-exunit-multiline-bracketed-async: a repository file "test/bare_spaced_test.exs" containing:
      """
      use BareSpaced.Case, async:  true
      """
    And canon-exunit-multiline-bracketed-async: a repository file "test/continued_test.exs" containing:
      """
      use Continued.Case,
        async: true
      """
    And canon-exunit-multiline-bracketed-async: a repository file "test/single_false_test.exs" containing:
      """
      use SingleFalse.Case, [async: false]
      """
    And canon-exunit-multiline-bracketed-async: a repository file "test/plain_test.exs" containing:
      """
      use Plain.Case
      """
    And canon-exunit-multiline-bracketed-async: a repository file "test/single_nested_test.exs" containing:
      """
      use SingleNested.Case, [tag: [async: true]]
      """
    When canon-exunit-multiline-bracketed-async: I run the check command
    Then canon-exunit-multiline-bracketed-async: the exit code is 1
    And canon-exunit-multiline-bracketed-async: the findings are exactly:
      | exunit-serial-without-reason test/single_false_test.exs:1 |
      | exunit-serial-without-reason test/plain_test.exs:1 |
      | exunit-serial-without-reason test/single_nested_test.exs:1 |
    And canon-exunit-multiline-bracketed-async: the existing Go test TestExUnitAsyncMustBeTrue passes
