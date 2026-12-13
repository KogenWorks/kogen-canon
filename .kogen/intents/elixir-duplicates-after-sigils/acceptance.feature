Feature: Repeated Elixir blocks are found after sigils and character literals
  This feature checks that `kogen-canon check` finds repeated functions across Elixir files when an earlier line holds a sigil, a regular-expression sigil or a character literal containing a quote, and that comment-only lines after such a literal never form a duplicate block.

  Scenario Outline: Repeated functions after <literal> are found across files
    Given elixir-duplicates-after-sigils: the repository file "mix.exs" contains:
      """
      defmodule Sample.MixProject do
        use Mix.Project
        def project, do: [app: :sample, version: "0.1.0"]
      end
      """
    And elixir-duplicates-after-sigils: the repository file "a.ex" contains:
      """
      defmodule A do
        @label <literal>
        def f1, do: 1 # a
        def f2, do: 2 # a
        def f3, do: 3 # a
        def f4, do: 4 # a
        def f5, do: 5 # a
        def f6, do: 6 # a
      end
      """
    And elixir-duplicates-after-sigils: the repository file "b.ex" contains:
      """
      defmodule B do
        @label <literal>
        def f1, do: 1 # b
        def f2, do: 2 # b
        def f3, do: 3 # b
        def f4, do: 4 # b
        def f5, do: 5 # b
        def f6, do: 6 # b
      end
      """
    When elixir-duplicates-after-sigils: I run the check command
    Then elixir-duplicates-after-sigils: the check finished with exit code 1
    And elixir-duplicates-after-sigils: the findings are exactly:
      """
      duplicate-code-block a.ex:2 same block as b.ex:2
      """
    And elixir-duplicates-after-sigils: the count line of duplicate-code-block reports 1

    Examples:
      | literal |
      | ~s(can't) |
      | ~r/can't/ |
      | ?' |
      | ?" |
      | "can't" |

  Scenario Outline: Six comment-only lines after <literal> never form a duplicate block
    Given elixir-duplicates-after-sigils: the repository file "mix.exs" contains:
      """
      defmodule Sample.MixProject do
        use Mix.Project
        def project, do: [app: :sample, version: "0.1.0"]
      end
      """
    And elixir-duplicates-after-sigils: the repository file "a.ex" contains:
      """
      defmodule A do
        @label <literal>
        # same note 1
        # same note 2
        # same note 3
        # same note 4
        # same note 5
        # same note 6
      end
      """
    And elixir-duplicates-after-sigils: the repository file "b.ex" contains:
      """
      defmodule B do
        @label <literal>
        # same note 1
        # same note 2
        # same note 3
        # same note 4
        # same note 5
        # same note 6
      end
      """
    When elixir-duplicates-after-sigils: I run the check command
    Then elixir-duplicates-after-sigils: the check finished with exit code 0
    And elixir-duplicates-after-sigils: there are no findings
    And elixir-duplicates-after-sigils: the count line of duplicate-code-block reports 0

    Examples:
      | literal |
      | ~s(can't) |
      | ~r/can't/ |
      | ?' |
      | ?" |
      | "can't" |

  Scenario: Hash characters inside a sigil are kept
    Given elixir-duplicates-after-sigils: the repository file "mix.exs" contains:
      """
      defmodule Sample.MixProject do
        use Mix.Project
        def project, do: [app: :sample, version: "0.1.0"]
      end
      """
    And elixir-duplicates-after-sigils: the repository file "a.ex" contains:
      """
      defmodule A do
        @label ~s(can't)
        def f1, do: ~s(# 1 a)
        def f2, do: ~s(# 2 a)
        def f3, do: ~s(# 3 a)
        def f4, do: ~s(# 4 a)
        def f5, do: ~s(# 5 a)
        def f6, do: ~s(# 6 a)
      end
      """
    And elixir-duplicates-after-sigils: the repository file "b.ex" contains:
      """
      defmodule B do
        @label ~s(can't)
        def f1, do: ~s(# 1 b)
        def f2, do: ~s(# 2 b)
        def f3, do: ~s(# 3 b)
        def f4, do: ~s(# 4 b)
        def f5, do: ~s(# 5 b)
        def f6, do: ~s(# 6 b)
      end
      """
    When elixir-duplicates-after-sigils: I run the check command
    Then elixir-duplicates-after-sigils: the check finished with exit code 0
    And elixir-duplicates-after-sigils: there are no findings
    And elixir-duplicates-after-sigils: the count line of duplicate-code-block reports 0

  Scenario: Go files with a tilde constraint and trailing comments are still compared without comments
    Given elixir-duplicates-after-sigils: the repository file "go.mod" contains:
      """
      module sample
      """
    And elixir-duplicates-after-sigils: the repository file "a.go" contains:
      """
      package a

      type Number interface{ ~int|~string }
      func f1() int { return 1 } // a
      func f2() int { return 2 } // a
      func f3() int { return 3 } // a
      func f4() int { return 4 } // a
      func f5() int { return 5 } // a
      func f6() int { return 6 } // a
      """
    And elixir-duplicates-after-sigils: the repository file "b.go" contains:
      """
      package b

      type Number interface{ ~int|~string }
      func f1() int { return 1 } // b
      func f2() int { return 2 } // b
      func f3() int { return 3 } // b
      func f4() int { return 4 } // b
      func f5() int { return 5 } // b
      func f6() int { return 6 } // b
      """
    When elixir-duplicates-after-sigils: I run the check command
    Then elixir-duplicates-after-sigils: the check finished with exit code 1
    And elixir-duplicates-after-sigils: the findings are exactly:
      """
      duplicate-code-block a.go:3 same block as b.go:3
      """
    And elixir-duplicates-after-sigils: the count line of duplicate-code-block reports 1
