Feature: Add AC11 rule requiring spec updates
  This feature verifies that rule AC11 is added to rules/any/code.md, recorded
  in INDEX.tsv and SOURCES.md, and delivered by kogen-canon rules across build,
  review, and doctor phases.

  Scenario: AC11 is added to rules/any/code.md after AC10 preserving existing rules
    Given behaviour-change-updates-the-spec: the repository checkout is ready
    When behaviour-change-updates-the-spec: I read "rules/any/code.md"
    Then behaviour-change-updates-the-spec: "rules/any/code.md" preserves AC2, AC4, AC5, AC7, AC8, AC9, and AC10 word for word
    And behaviour-change-updates-the-spec: "rules/any/code.md" defines AC11 immediately after AC10 covering spec updates and forbidding weakening

  Scenario: INDEX.tsv and SOURCES.md record AC11 metadata and exact byte size
    Given behaviour-change-updates-the-spec: the repository checkout is ready
    When behaviour-change-updates-the-spec: I inspect "INDEX.tsv" and "SOURCES.md"
    Then behaviour-change-updates-the-spec: "INDEX.tsv" records the exact byte size of "rules/any/code.md" with stack "any", globs "**/*", kind "rules", keyword "spec", "AC11:none;AC12:none;AC13:none", and "AC11:no;AC12:no;AC13:no"
    And behaviour-change-updates-the-spec: "SOURCES.md" includes an AC11 row and keeps all existing rows

  Scenario: Built kogen-canon rules delivers AC11 in build, review, and doctor
    Given behaviour-change-updates-the-spec: a temporary Go fixture repository and built kogen-canon binary
    When behaviour-change-updates-the-spec: I run kogen-canon rules for phases "build", "review", and "doctor"
    Then behaviour-change-updates-the-spec: build output includes the AC11 rule line
    And behaviour-change-updates-the-spec: review output includes the "Breach: AC11." line
    And behaviour-change-updates-the-spec: doctor output includes both the AC11 rule line and the "Breach: AC11." line
