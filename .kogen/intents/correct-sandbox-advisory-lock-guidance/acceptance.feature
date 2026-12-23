Feature: Correct Phoenix sandbox advisory-lock guidance
  This feature replaces PT3's instruction to turn off locking in sandbox tests.

  Scenario: The rules command distinguishes lock and transaction scopes in all phases
    Given correct-sandbox-advisory-lock-guidance: a synthetic Phoenix and PostgreSQL project
    When correct-sandbox-advisory-lock-guidance: I run kogen-canon rules in Build, Review and Doctor
    Then correct-sandbox-advisory-lock-guidance: no phase repeats the obsolete guidance:
      """
      No lock that outlives a test's transaction (`pg_advisory_xact_lock`, `SET TRANSACTION ISOLATION`) in `lib/` without a config switch the sandbox turns off.
      """
    And correct-sandbox-advisory-lock-guidance: PT3 in Build and Doctor and the PT3 breach in Review and Doctor all say:
      """
      PT3. `pg_advisory_xact_lock` acquires a transaction-level advisory lock that is released at transaction end. A session-level advisory lock such as `pg_advisory_lock` persists until explicitly unlocked or the session ends. `SET TRANSACTION ISOLATION LEVEL` applies only to the current transaction; it is not a lock. A SQL Sandbox owner can keep its transaction open longer than an operation, causing real contention. Exercise intended contention with independent transactions on separate connections. Preserve production lock semantics; do not globally switch off locks to make tests pass.
      """
    And correct-sandbox-advisory-lock-guidance: Build and Doctor still render the PostgreSQL diagnose-lock-contention recipe, but Review does not

  Scenario: The suite-speed index row remains accurate
    Then correct-sandbox-advisory-lock-guidance: the suite-speed index row gives the exact file byte count and keeps these other fields:
      """
      stack: phoenix
      globs: test/**,config/test.exs,test/test_helper.exs,lib/**
      keywords: own_check,sandbox,advisory lock,partition,CPU seconds,slow suite
      kind: rules
      check_could_replace: PT1:grep;PT2:grep;PT3:grep;PT4:grep;PT5:none;PT6:none;PT7:time;PT8:mix test --slowest
      model_follows_unprompted: PT1:no;PT2:no;PT3:no;PT4:no;PT5:no;PT6:no;PT7:no;PT8:no
      """

  Scenario: PT3 provenance cites the PostgreSQL scope references
    Then correct-sandbox-advisory-lock-guidance: PT3 cites both PostgreSQL references instead of "sandbox needs lock off":
      """
      https://www.postgresql.org/docs/current/explicit-locking.html#ADVISORY-LOCKS
      https://www.postgresql.org/docs/current/sql-set-transaction.html
      """

  Scenario: All unrelated rules and recipes are preserved
    Then correct-sandbox-advisory-lock-guidance: the rule and recipe documents excluding the PT3 line match the Shape snapshot:
      """
      daad5ff9215f36c79e6b54a0bf304df9d2bbcd9f718b7645755434f79781be4b
      """
