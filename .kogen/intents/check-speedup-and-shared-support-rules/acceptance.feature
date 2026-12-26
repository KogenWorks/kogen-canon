Feature: Add rules AC12 and AC13 on check speedups and shared test support
  This feature delivers two testing lessons through the canon to builders and reviewers.

  Scenario: AC12 and AC13 follow AC11 and the earlier rules stay word for word
    Given check-speedup-and-shared-support-rules: the repository checkout
    Then check-speedup-and-shared-support-rules: "rules/any/code.md" is its old content with SHA-256 "668d4c7648ef135d853ce7fb16b9537b445c7af75dab71afd9a512edc5af7866" followed by exactly these lines:
      """
      - AC12. Before queueing a change that speeds up a check, run the real check to green and complete an independent defect hunt on the candidate.
      - AC13. When a change modifies shared test support, fixtures, or helpers, re-run the earlier acceptance scenarios and tests that depend on the changed support before finishing.
      """

  Scenario: INDEX.tsv and SOURCES.md record AC12 and AC13
    Given check-speedup-and-shared-support-rules: the repository checkout
    Then check-speedup-and-shared-support-rules: the INDEX.tsv row of "rules/any/code.md" states its byte count and these values:
      | stack | globs | keywords                                  | kind  | check_could_replace                                                                                | model_follows_unprompted                                                               |
      | any   | **/*  | change,comment,fallback,remove,scope,spec | rules | AC2:none;AC4:none;AC5:none;AC7:none;AC8:none;AC9:none;AC10:none;AC11:none;AC12:none;AC13:none | AC2:no;AC4:no;AC5:no;AC7:no;AC8:unknown;AC9:no;AC10:no;AC11:no;AC12:no;AC13:no |
    And check-speedup-and-shared-support-rules: "SOURCES.md" is its old content with SHA-256 "3e0831dfdf38407431974fc360bb6f782eab2c30302c2ba0cd3547102137c009" plus one table row each for "AC12" and "AC13" citing "25 December 2026"

  Scenario: Built kogen-canon delivers AC12 and AC13 in every phase
    Given check-speedup-and-shared-support-rules: a Go repository and the built kogen-canon
    When check-speedup-and-shared-support-rules: I run its rules command for the build, review and doctor phases
    Then check-speedup-and-shared-support-rules: the "build" phase prints a line starting with "AC12."
    And check-speedup-and-shared-support-rules: the "build" phase prints a line starting with "AC13."
    And check-speedup-and-shared-support-rules: the "review" phase prints a line starting with "Breach: AC12."
    And check-speedup-and-shared-support-rules: the "review" phase prints a line starting with "Breach: AC13."
    And check-speedup-and-shared-support-rules: the "doctor" phase prints a line starting with "AC12."
    And check-speedup-and-shared-support-rules: the "doctor" phase prints a line starting with "AC13."
    And check-speedup-and-shared-support-rules: the "doctor" phase prints a line starting with "Breach: AC12."
    And check-speedup-and-shared-support-rules: the "doctor" phase prints a line starting with "Breach: AC13."
