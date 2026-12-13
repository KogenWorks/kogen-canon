Feature: Recognize bracketed ExUnit async options
  This feature runs the actual kogen-canon check command on Elixir fixture repositories whose test modules declare async in different forms.

  Scenario: An outer keyword list with a literal top-level async true is accepted
    Given recognize-bracketed-exunit-async-options: a repository file "mix.exs" containing:
      ```
      defmodule Studio.MixProject do
      end
      ```
    And recognize-bracketed-exunit-async-options: a repository file "test/data_test.exs" containing:
      ```
      defmodule Studio.DataTest do
        use Studio.DataCase, [async: true]
      end
      ```
    And recognize-bracketed-exunit-async-options: a repository file "test/slow_test.exs" containing:
      ```
      defmodule Studio.SlowTest do
        use ExUnit.Case, [tag: :slow, async: true ]
      end
      ```
    And recognize-bracketed-exunit-async-options: a repository file "test/fast_test.exs" containing:
      ```
      defmodule Studio.FastTest do
        use ExUnit.Case, [async: true, tag: :fast]
      end
      ```
    When recognize-bracketed-exunit-async-options: I run the check command
    Then recognize-bracketed-exunit-async-options: the exit code is 0
    And recognize-bracketed-exunit-async-options: there are no findings

  Scenario: Bare and multiline async true stay accepted, a listed file stays exempt and an unlisted serial module keeps its rule and line
    Given recognize-bracketed-exunit-async-options: a repository file "mix.exs" containing:
      ```
      defmodule Studio.MixProject do
      end
      ```
    And recognize-bracketed-exunit-async-options: a repository file "test/bare_test.exs" containing:
      ```
      defmodule Studio.BareTest do
        use ExUnit.Case, async: true
      end
      ```
    And recognize-bracketed-exunit-async-options: a repository file "test/multiline_test.exs" containing:
      ```
      defmodule Studio.MultilineTest do
        use ExUnit.Case,
          async: true
      end
      ```
    And recognize-bracketed-exunit-async-options: a repository file "test/listed_test.exs" containing:
      ```
      defmodule Studio.ListedTest do
        use ExUnit.Case, [async: false]
      end
      ```
    And recognize-bracketed-exunit-async-options: a repository file "test/serial_reasons.txt" containing:
      ```
      test/listed_test.exs shares the one database
      ```
    And recognize-bracketed-exunit-async-options: a repository file "test/serial_test.exs" containing:
      ```
      defmodule Studio.SerialTest do

        use ExUnit.Case
      end
      ```
    When recognize-bracketed-exunit-async-options: I run the check command
    Then recognize-bracketed-exunit-async-options: the exit code is 1
    And recognize-bracketed-exunit-async-options: the findings are exactly:
      | exunit-serial-without-reason test/serial_test.exs:3 |

  Scenario: An outer keyword list without a literal top-level async true is reported
    Given recognize-bracketed-exunit-async-options: a repository file "mix.exs" containing:
      ```
      defmodule Studio.MixProject do
      end
      ```
    And recognize-bracketed-exunit-async-options: a repository file "test/false_test.exs" containing:
      ```
      defmodule Studio.FalseTest do
        use ExUnit.Case, [async: false]
      end
      ```
    And recognize-bracketed-exunit-async-options: a repository file "test/absent_test.exs" containing:
      ```
      defmodule Studio.AbsentTest do
        use ExUnit.Case, [tag: :slow]
      end
      ```
    And recognize-bracketed-exunit-async-options: a repository file "test/dynamic_test.exs" containing:
      ```
      defmodule Studio.DynamicTest do
        use ExUnit.Case, [tag: :slow, async: enabled]
      end
      ```
    And recognize-bracketed-exunit-async-options: a repository file "test/trueish_test.exs" containing:
      ```
      defmodule Studio.TrueishTest do
        use ExUnit.Case, [async: trueish]
      end
      ```
    And recognize-bracketed-exunit-async-options: a repository file "test/conjunction_test.exs" containing:
      ```
      defmodule Studio.ConjunctionTest do
        use Studio.DataCase, [async: true && enabled]
      end
      ```
    When recognize-bracketed-exunit-async-options: I run the check command
    Then recognize-bracketed-exunit-async-options: the exit code is 1
    And recognize-bracketed-exunit-async-options: the findings are exactly:
      | exunit-serial-without-reason test/false_test.exs:2 |
      | exunit-serial-without-reason test/absent_test.exs:2 |
      | exunit-serial-without-reason test/dynamic_test.exs:2 |
      | exunit-serial-without-reason test/trueish_test.exs:2 |
      | exunit-serial-without-reason test/conjunction_test.exs:2 |

  Scenario: A nested async true is not a top-level async declaration
    Given recognize-bracketed-exunit-async-options: a repository file "mix.exs" containing:
      ```
      defmodule Studio.MixProject do
      end
      ```
    And recognize-bracketed-exunit-async-options: a repository file "test/nested_test.exs" containing:
      ```
      defmodule Studio.NestedTest do
        use ExUnit.Case, [tag: [async: true]]
      end
      ```
    And recognize-bracketed-exunit-async-options: a repository file "test/nested_more_test.exs" containing:
      ```
      defmodule Studio.NestedMoreTest do
        use ExUnit.Case, [tag: [async: true, level: 1]]
      end
      ```
    When recognize-bracketed-exunit-async-options: I run the check command
    Then recognize-bracketed-exunit-async-options: the exit code is 1
    And recognize-bracketed-exunit-async-options: the findings are exactly:
      | exunit-serial-without-reason test/nested_test.exs:2 |
      | exunit-serial-without-reason test/nested_more_test.exs:2 |
