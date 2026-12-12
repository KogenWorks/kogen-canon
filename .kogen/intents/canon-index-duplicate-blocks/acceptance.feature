Feature: Repeated code blocks are found through an index
  This feature keeps the repeated-code check reporting the same ordered findings while it stays fast on large repositories.

  Background:
    Given canon-index-duplicate-blocks: a repository file "mix.exs" containing:
      """
      defmodule Sample do
      end
      """

  Scenario: Repeated runs inside one file are reported with original line numbers
    Given canon-index-duplicate-blocks: a repository file "lib/runs.ex" containing:
      """
      # leading comment
      r1
      r2 # trailing comment
      r3
      r4
      r5
      r6
      r7
      r8
      r1
      r2
      r3
      r4
      r5
      r6
      r7
      r8
      r9
      """
    When canon-index-duplicate-blocks: I run the check command
    Then canon-index-duplicate-blocks: the check finished with exit code 1
    And canon-index-duplicate-blocks: the duplicate findings are, in this order:
      """
      duplicate-code-block lib/runs.ex:2 same block as lib/runs.ex:10
      """
    And canon-index-duplicate-blocks: the duplicate check count line reports 1

  Scenario: Overlapping repeats inside one file are reported as every non-overlapping start pair
    Given canon-index-duplicate-blocks: a repository file "lib/rep.ex" containing:
      """
      same_a
      same_b
      same_c
      same_d
      same_e
      same_f
      same_a
      same_b
      same_c
      same_d
      same_e
      same_f
      same_a
      same_b
      same_c
      same_d
      same_e
      same_f
      """
    When canon-index-duplicate-blocks: I run the check command
    Then canon-index-duplicate-blocks: the check finished with exit code 1
    And canon-index-duplicate-blocks: the duplicate findings are, in this order:
      """
      duplicate-code-block lib/rep.ex:1 same block as lib/rep.ex:7
      duplicate-code-block lib/rep.ex:1 same block as lib/rep.ex:13
      duplicate-code-block lib/rep.ex:2 same block as lib/rep.ex:8
      duplicate-code-block lib/rep.ex:3 same block as lib/rep.ex:9
      duplicate-code-block lib/rep.ex:4 same block as lib/rep.ex:10
      duplicate-code-block lib/rep.ex:5 same block as lib/rep.ex:11
      duplicate-code-block lib/rep.ex:6 same block as lib/rep.ex:12
      duplicate-code-block lib/rep.ex:7 same block as lib/rep.ex:13
      """
    And canon-index-duplicate-blocks: the duplicate check count line reports 8

  Scenario: A short repeating pattern whose copies would overlap is not reported
    Given canon-index-duplicate-blocks: a repository file "lib/period.ex" containing:
      """
      q1
      q2
      q3
      q4
      q1
      q2
      q3
      q4
      q1
      q2
      q3
      q4
      """
    When canon-index-duplicate-blocks: I run the check command
    Then canon-index-duplicate-blocks: the check finished with exit code 0
    And canon-index-duplicate-blocks: there are no duplicate findings
    And canon-index-duplicate-blocks: the duplicate check count line reports 0

  Scenario: Cross-file duplicates ignore comments, spacing, vendor files and fragments shorter than six lines
    Given canon-index-duplicate-blocks: a repository file "lib/cross_a.ex" containing:
      """
      # top
      alpha
      beta # note
      gamma
        delta
      epsilon
      zeta
      tail_a
      """
    And canon-index-duplicate-blocks: a repository file "lib/cross_b.ex" containing:
      """
      alpha
      beta
      gamma
      delta
      epsilon
      zeta
      tail_b
      alpha
      beta
      gamma
      delta
      epsilon
      """
    And canon-index-duplicate-blocks: a repository file "lib/cross_c.exs" containing:
      """
      p1
      p2
      p3
      p4
      p5
      p6
      p7
      p8
      """
    And canon-index-duplicate-blocks: a repository file "lib/cross_d.ex" containing:
      """
      p0
      p2
      p3
      p4
      p5
      p6
      p7
      p8
      """
    And canon-index-duplicate-blocks: a repository file "vendor/v.ex" containing:
      """
      alpha
      beta
      gamma
      delta
      epsilon
      zeta
      """
    And canon-index-duplicate-blocks: a repository file "lib/short.ex" containing:
      """
      p2
      p3
      p4
      p5
      p6
      """
    When canon-index-duplicate-blocks: I run the check command
    Then canon-index-duplicate-blocks: the check finished with exit code 1
    And canon-index-duplicate-blocks: the duplicate findings are, in this order:
      """
      duplicate-code-block lib/cross_a.ex:2 same block as lib/cross_b.ex:1
      duplicate-code-block lib/cross_c.exs:2 same block as lib/cross_d.ex:2
      """
    And canon-index-duplicate-blocks: the duplicate check count line reports 2

  Scenario: A repository with large files is scanned without comparing every line with every other line
    Given canon-index-duplicate-blocks: a repository file "lib/a.ex" with many distinct lines after these lines:
      """
      shared_one
      shared_two
      shared_three
      shared_four
      shared_five
      shared_six
      """
    And canon-index-duplicate-blocks: a repository file "lib/b.ex" with many distinct lines after these lines:
      """
      shared_one
      shared_two
      shared_three
      shared_four
      shared_five
      shared_six
      """
    When canon-index-duplicate-blocks: I run the check command
    Then canon-index-duplicate-blocks: the check finished with exit code 1
    And canon-index-duplicate-blocks: the duplicate findings are, in this order:
      """
      duplicate-code-block lib/a.ex:1 same block as lib/b.ex:1
      """
    And canon-index-duplicate-blocks: the duplicate check count line reports 1
