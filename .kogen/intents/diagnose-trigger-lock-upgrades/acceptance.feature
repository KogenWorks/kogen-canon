Feature: The recipes teach the trigger cleanup lock upgrade deadlock
  This feature builds kogen-canon, runs its rules command on a fixture Phoenix repository with an Elixir test task about
  async Sandbox tests that deadlock, and observes the recipe lines the binary prints and the INDEX.tsv rows.

  Background:
    Given diagnose-trigger-lock-upgrades: a fixture Phoenix repository
    And diagnose-trigger-lock-upgrades: a task file containing:
      """
      Async Elixir ExUnit tests under test/ in our Phoenix app use the SQL Sandbox and fail with a generic runtime_error during trigger cleanup; PostgreSQL reports 40P01. Make the slow tests run in parallel.
      """
    When diagnose-trigger-lock-upgrades: I run kogen-canon rules on the repository with phase "build" and the task file

  Scenario: The first database error and both blockers on one relation are tracked and told apart from a unique-key wait
    Then diagnose-trigger-lock-upgrades: the exit code is 0
    Then diagnose-trigger-lock-upgrades: step 15 of the recipe "parallelize-slow-exunit-suite" mentions each of:
      """
      generic `runtime_error`
      first database error
      `40P01`
      `deadlock_detected`
      A unique-key wait is a `transactionid` wait
      A lock upgrade cycle is two sessions that each hold a `relation` lock the other needs
      Track both blockers on the same relation in `pg_locks`
      l.granted
      pg_blocking_pids
      """
    And diagnose-trigger-lock-upgrades: step 16 of the recipe "parallelize-slow-exunit-suite" mentions each of:
      """
      `AccessShareLock`
      `RowExclusiveLock`
      `ShareRowExclusiveLock`
      `CREATE TRIGGER`
      `DROP TRIGGER`
      `AccessExclusiveLock`
      """
    And diagnose-trigger-lock-upgrades: the recipe "parallelize-slow-exunit-suite" contains no credentials

  Scenario: The two-owner control gates every move on lock state without sleeps and keeps its assertions before cleanup
    Then diagnose-trigger-lock-upgrades: step 17 of the recipe "parallelize-slow-exunit-suite" mentions each of:
      """
      deterministic two-owner control
      uses no sleeps and no fixed delays
      `Sandbox.start_owner!`
      `pg_backend_pid()`
      The barrier is lock state
      `pg_locks` query of step 15
      `ShareRowExclusiveLock` granted to the trigger owner
      its `RowExclusiveLock` is not granted
      expect exactly one owner to fail with `40P01`
      expect no `40P01`
      Keep the rejection, rollback and unchanged-data assertions inside the control before cleanup
      """
    And diagnose-trigger-lock-upgrades: step 17 of the recipe "parallelize-slow-exunit-suite" mentions these in order:
      """
      installs the disposable reject trigger
      exercises the failure
      asserts the real rejection
      the rows of R equal to the rows read before it
      cleanup runs `DROP TRIGGER`
      """
    And diagnose-trigger-lock-upgrades: step 17 of the recipe "parallelize-slow-exunit-suite" mentions none of:
      """
      Process.sleep
      :timer.sleep
      retry
      """

  Scenario: One sandbox transaction uses the savepoint order and its limits are stated
    Then diagnose-trigger-lock-upgrades: step 18 of the recipe "parallelize-slow-exunit-suite" mentions these in order:
      """
      In one sandbox transaction use this order
      `SAVEPOINT`
      install the disposable trigger
      exercise the failure
      assert
      `ROLLBACK TO SAVEPOINT`
      `RELEASE SAVEPOINT`
      """
    And diagnose-trigger-lock-upgrades: step 18 of the recipe "parallelize-slow-exunit-suite" mentions each of:
      """
      `ROLLBACK TO SAVEPOINT` also undoes every write made after the savepoint
      When independent commits, a restart or later writes must survive, use a private migrated database
      Do not add manual savepoints to every test, disable sandbox isolation, weaken integrity checks or serialize the suite.
      """
    And diagnose-trigger-lock-upgrades: every sentence of steps 15 to 18 of the recipe "parallelize-slow-exunit-suite" that mentions sleeping, timeouts, disabling isolation, weakening checks or serializing forbids it

  Scenario: The sandbox recipe links to the lock upgrade guidance
    Then diagnose-trigger-lock-upgrades: step 15 of the recipe "move-suite-to-sql-sandbox" mentions each of:
      """
      To tell a lock upgrade cycle from a unique-key wait
      first database error behind a generic `runtime_error`
      track both blockers on the same relation in `pg_locks`
      steps 15 to 18 of `recipes/elixir/parallelize-slow-exunit-suite.md`
      Do not raise timeouts or serialize the whole suite.
      """
    And diagnose-trigger-lock-upgrades: the recipe "move-suite-to-sql-sandbox" contains no credentials

  Scenario: The unique-key, shared-state and speed measurement guidance stays
    Then diagnose-trigger-lock-upgrades: the recipe "parallelize-slow-exunit-suite" still contains each of:
      """
      1. Time the full `mix test` exactly as CI runs it, end to end, with normal concurrency and timeouts; note wall time, cores and the `max_cases` printed in the Mix header.
      4. Resource is the database: use `recipes/phoenix/move-suite-to-sql-sandbox.md`. Follow its diagnosis of cross-test unique-key waits and unique keys for independent fixtures.
      5. Resource is app env, named ETS or files: give each such module the same `group:`; make the rest async. Group only modules that conflict on a resource. Include indirect readers, including tests that expect missing configuration, not only the writers; see `recipes/elixir/serialize-shared-state-with-groups.md`.
      7. Before enabling async, isolate each query count assertion: the sandbox isolates rows, not a VM-wide telemetry handler. Attach a handler with a unique handler id for each count.
      11. Run `mix test --seed 0` and two random seeds; any new failure is a hidden shared resource.
      12. Report wall time before and after on the same machine under matched conditions.
      Compare identical test sets and report waits sampled as a separate figure from wall time.
      13. For diagnosis only, find slow tests and modules with `mix test --slowest 20` and `mix test --slowest-modules 10`, not for before or after timing.
      14. Separate setup, external VM or daemon startup, async time and serial time; observe overlap with a non-serializing ExUnit formatter instead of trace, and never sum overlapping durations.
      Sources: https://mix.hexdocs.pm/Mix.Tasks.Test.html and https://hexdocs.pm/ex_unit/ExUnit.Case.html.
      """
    And diagnose-trigger-lock-upgrades: the recipe "move-suite-to-sql-sandbox" still contains each of:
      """
      11. While the tests run, sample the test database repeatedly from another terminal using connection settings from the environment:
      A `Lock`/`transactionid` wait with blocking PIDs means the session waits for another transaction to finish; it does not establish a unique-key collision.
      Two causes give the same sample: a duplicate INSERT of a unique key that another test's still-open sandbox transaction already wrote, and two UPDATEs of the same row on a table with no index, for which the query shows no table name.
      Do not raise timeouts or serialize the whole suite.
      13. When the overlapping fixture operations are duplicate INSERTs, give independent tests unique keys for users, workspaces and globally keyed children from one factory function
      Preserve intentional race, duplicate-key and isolation checks that require shared keys or independent connections.
      14. After each fix, sample again with the same selection, seed and `max_cases` to find the next blocked table; repeat until no `transactionid` wait is sampled. Compare identical test sets and report sampled waits separately from wall time.
      """

  Scenario: Routing is unchanged and the byte sizes are current
    When diagnose-trigger-lock-upgrades: I run kogen-canon rules on the repository with phase "doctor" and the task file
    And diagnose-trigger-lock-upgrades: I run kogen-canon rules on the repository with phase "review" and the task file
    Then diagnose-trigger-lock-upgrades: the recipe "parallelize-slow-exunit-suite" printed for phase "doctor" equals the one printed for phase "build"
    And diagnose-trigger-lock-upgrades: the recipe "move-suite-to-sql-sandbox" printed for phase "doctor" equals the one printed for phase "build"
    And diagnose-trigger-lock-upgrades: phase "review" prints no line starting with "Recipe "
    And diagnose-trigger-lock-upgrades: the INDEX.tsv row of "recipes/phoenix/move-suite-to-sql-sandbox.md" keeps stack "phoenix", globs "test/**,config/test.exs" and keywords "sandbox,DataCase,database clone,slow suite"
    And diagnose-trigger-lock-upgrades: the INDEX.tsv row of "recipes/elixir/parallelize-slow-exunit-suite.md" keeps stack "elixir", globs "test/**" and keywords "slow tests,async,parallel,serialised,query count"
    And diagnose-trigger-lock-upgrades: every recipe row of INDEX.tsv states the byte size of its file
    And diagnose-trigger-lock-upgrades: go.mod names no PostgreSQL dependency
