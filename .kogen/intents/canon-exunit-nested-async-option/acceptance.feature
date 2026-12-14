Feature: Recognize only top-level ExUnit async options
  This feature checks the findings for an unlisted Elixir test module through kogen-canon check.
  The original Go reproducer is `checkExUnit("test/my_test.exs", "defmodule MyTest do\n  use MyApp.DataCase, foo: [async: true, bar: 1]\nend\n", false)`.

  Scenario: Unbracketed nested list does not opt in to async
    Given canon-exunit-nested-async-option: the test file contains:
      """
      defmodule MyTest do
        use MyApp.DataCase, foo: [async: true, bar: 1]
      end
      """
    When canon-exunit-nested-async-option: I run the check command
    Then canon-exunit-nested-async-option: the check exits 1 and reports "exunit-serial-without-reason test/my_test.exs:2 serial test module has no listed reason"

  Scenario: Unbracketed nested map does not opt in to async
    Given canon-exunit-nested-async-option: the test file contains:
      """
      defmodule MyTest do
        use MyApp.DataCase, foo: %{async: true, bar: 1}
      end
      """
    When canon-exunit-nested-async-option: I run the check command
    Then canon-exunit-nested-async-option: the check exits 1 and reports "exunit-serial-without-reason test/my_test.exs:2 serial test module has no listed reason"

  Scenario: Unbracketed top-level async after a nested option is accepted
    Given canon-exunit-nested-async-option: the test file contains:
      """
      defmodule MyTest do
        use MyApp.DataCase, foo: [bar: 1], async: true
      end
      """
    When canon-exunit-nested-async-option: I run the check command
    Then canon-exunit-nested-async-option: the check exits 0 without findings

  Scenario: Bracketed nested async stays serial
    Given canon-exunit-nested-async-option: the test file contains:
      """
      defmodule MyTest do
        use MyApp.DataCase, [foo: [async: true, bar: 1]]
      end
      """
    When canon-exunit-nested-async-option: I run the check command
    Then canon-exunit-nested-async-option: the check exits 1 and reports "exunit-serial-without-reason test/my_test.exs:2 serial test module has no listed reason"

  Scenario: Bracketed top-level async stays accepted
    Given canon-exunit-nested-async-option: the test file contains:
      """
      defmodule MyTest do
        use MyApp.DataCase, [foo: [bar: 1], async: true]
      end
      """
    When canon-exunit-nested-async-option: I run the check command
    Then canon-exunit-nested-async-option: the check exits 0 without findings
