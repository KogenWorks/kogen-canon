Feature: Repeated Elixir blocks are found after escaped quote characters and heredocs
  This feature checks that `kogen-canon check` finds repeated functions across Elixir files with different trailing comments after escaped quote character literals and triple-quoted heredocs, and that six comment-only lines after them never form a duplicate block.

  Background:
    Given canon-quotes-and-heredocs: the repository file "mix.exs" contains:
      ```
      defmodule Sample.MixProject do
        use Mix.Project
        def project, do: [app: :sample, version: "0.1.0"]
      end
      ```

  Scenario Outline: Repeated functions after <literal> are found across files
    Given canon-quotes-and-heredocs: the repository file "a.ex" contains:
      ```
      defmodule A do
        @label <literal>
        def f1, do: 1 # a
        def f2, do: 2 # a
        def f3, do: 3 # a
        def f4, do: 4 # a
        def f5, do: 5 # a
        def f6, do: 6 # a
      end
      ```
    And canon-quotes-and-heredocs: the repository file "b.ex" contains:
      ```
      defmodule B do
        @label <literal>
        def f1, do: 1 # b
        def f2, do: 2 # b
        def f3, do: 3 # b
        def f4, do: 4 # b
        def f5, do: 5 # b
        def f6, do: 6 # b
      end
      ```
    When canon-quotes-and-heredocs: I run the check command
    Then canon-quotes-and-heredocs: the check finished with exit code 1
    And canon-quotes-and-heredocs: the findings are exactly:
      ```
      duplicate-code-block a.ex:2 same block as b.ex:2
      ```
    And canon-quotes-and-heredocs: the count line of duplicate-code-block reports 1

    Examples:
      | literal |
      | ?\" |
      | ?\' |

  Scenario Outline: Six comment-only lines after <literal> never form a duplicate block
    Given canon-quotes-and-heredocs: the repository file "a.ex" contains:
      ```
      defmodule A do
        @label <literal>
        # same note 1
        # same note 2
        # same note 3
        # same note 4
        # same note 5
        # same note 6
      end
      ```
    And canon-quotes-and-heredocs: the repository file "b.ex" contains:
      ```
      defmodule B do
        @label <literal>
        # same note 1
        # same note 2
        # same note 3
        # same note 4
        # same note 5
        # same note 6
      end
      ```
    When canon-quotes-and-heredocs: I run the check command
    Then canon-quotes-and-heredocs: the check finished with exit code 0
    And canon-quotes-and-heredocs: there are no findings
    And canon-quotes-and-heredocs: the count line of duplicate-code-block reports 0

    Examples:
      | literal |
      | ?\" |
      | ?\' |

  Scenario: Repeated functions after a double-quoted heredoc are found across files
    Given canon-quotes-and-heredocs: the repository file "a.ex" contains:
      ```
      defmodule A do
        @label """
          one " unmatched
          """
        def f1, do: 1 # a
        def f2, do: 2 # a
        def f3, do: 3 # a
        def f4, do: 4 # a
        def f5, do: 5 # a
        def f6, do: 6 # a
      end
      ```
    And canon-quotes-and-heredocs: the repository file "b.ex" contains:
      ```
      defmodule B do
        @label """
          one " unmatched
          """
        def f1, do: 1 # b
        def f2, do: 2 # b
        def f3, do: 3 # b
        def f4, do: 4 # b
        def f5, do: 5 # b
        def f6, do: 6 # b
      end
      ```
    When canon-quotes-and-heredocs: I run the check command
    Then canon-quotes-and-heredocs: the check finished with exit code 1
    And canon-quotes-and-heredocs: the findings are exactly:
      ```
      duplicate-code-block a.ex:2 same block as b.ex:2
      ```
    And canon-quotes-and-heredocs: the count line of duplicate-code-block reports 1

  Scenario: Six comment-only lines after a double-quoted heredoc never form a duplicate block
    Given canon-quotes-and-heredocs: the repository file "a.ex" contains:
      ```
      defmodule A do
        @label """
          one " unmatched
          """
        # same note 1
        # same note 2
        # same note 3
        # same note 4
        # same note 5
        # same note 6
      end
      ```
    And canon-quotes-and-heredocs: the repository file "b.ex" contains:
      ```
      defmodule B do
        @label """
          one " unmatched
          """
        # same note 1
        # same note 2
        # same note 3
        # same note 4
        # same note 5
        # same note 6
      end
      ```
    When canon-quotes-and-heredocs: I run the check command
    Then canon-quotes-and-heredocs: the check finished with exit code 0
    And canon-quotes-and-heredocs: there are no findings
    And canon-quotes-and-heredocs: the count line of duplicate-code-block reports 0

  Scenario: Repeated functions after a single-quoted heredoc are found across files
    Given canon-quotes-and-heredocs: the repository file "a.ex" contains:
      ```
      defmodule A do
        @label '''
          it's
          '''
        def f1, do: 1 # a
        def f2, do: 2 # a
        def f3, do: 3 # a
        def f4, do: 4 # a
        def f5, do: 5 # a
        def f6, do: 6 # a
      end
      ```
    And canon-quotes-and-heredocs: the repository file "b.ex" contains:
      ```
      defmodule B do
        @label '''
          it's
          '''
        def f1, do: 1 # b
        def f2, do: 2 # b
        def f3, do: 3 # b
        def f4, do: 4 # b
        def f5, do: 5 # b
        def f6, do: 6 # b
      end
      ```
    When canon-quotes-and-heredocs: I run the check command
    Then canon-quotes-and-heredocs: the check finished with exit code 1
    And canon-quotes-and-heredocs: the findings are exactly:
      ```
      duplicate-code-block a.ex:2 same block as b.ex:2
      ```
    And canon-quotes-and-heredocs: the count line of duplicate-code-block reports 1

  Scenario: Six comment-only lines after a single-quoted heredoc never form a duplicate block
    Given canon-quotes-and-heredocs: the repository file "a.ex" contains:
      ```
      defmodule A do
        @label '''
          it's
          '''
        # same note 1
        # same note 2
        # same note 3
        # same note 4
        # same note 5
        # same note 6
      end
      ```
    And canon-quotes-and-heredocs: the repository file "b.ex" contains:
      ```
      defmodule B do
        @label '''
          it's
          '''
        # same note 1
        # same note 2
        # same note 3
        # same note 4
        # same note 5
        # same note 6
      end
      ```
    When canon-quotes-and-heredocs: I run the check command
    Then canon-quotes-and-heredocs: the check finished with exit code 0
    And canon-quotes-and-heredocs: there are no findings
    And canon-quotes-and-heredocs: the count line of duplicate-code-block reports 0

  Scenario: Hash characters inside a heredoc are kept
    Given canon-quotes-and-heredocs: the repository file "a.ex" contains:
      ```
      defmodule A do
        @label """
          line 1 # a
          line 2 # a
          line 3 # a
          line 4 # a
          line 5 # a
          line 6 # a
          """
        def f, do: 1
      end
      ```
    And canon-quotes-and-heredocs: the repository file "b.ex" contains:
      ```
      defmodule B do
        @label """
          line 1 # b
          line 2 # b
          line 3 # b
          line 4 # b
          line 5 # b
          line 6 # b
          """
        def f, do: 1
      end
      ```
    When canon-quotes-and-heredocs: I run the check command
    Then canon-quotes-and-heredocs: the check finished with exit code 0
    And canon-quotes-and-heredocs: there are no findings
    And canon-quotes-and-heredocs: the count line of duplicate-code-block reports 0
