Feature: The SQL Sandbox recipe does not over-read a wait sample
  This feature builds kogen-canon, runs its rules command on a fixture Phoenix repository with a task about async
  PostgreSQL tests that wait on each other, and observes the recipe line the binary prints and the INDEX.tsv rows.

  Background:
    Given distinguish-postgres-wait-causes: a fixture Phoenix repository
    And distinguish-postgres-wait-causes: a task file containing:
      """
      Async PostgreSQL tests in our Phoenix ExUnit suite wait on each other and show Lock transactionid waits. Make the slow tests run in parallel.
      """
    When distinguish-postgres-wait-causes: I run kogen-canon rules on the repository with phase "build" and the task file

  Scenario: A wait sample alone does not establish a unique-key collision
    Then distinguish-postgres-wait-causes: the exit code is 0
    Then distinguish-postgres-wait-causes: step 12 of the recipe "move-suite-to-sql-sandbox" mentions each of:
      """
      transaction visibility
      index contention
      which fixture operations overlap
      `Lock`/`transactionid`
      blocking PIDs
      does not establish a unique-key collision
      """

  Scenario: A duplicate INSERT and a same-row UPDATE without an index are both shown as possible causes
    Then distinguish-postgres-wait-causes: step 12 of the recipe "move-suite-to-sql-sandbox" mentions each of:
      """
      a duplicate INSERT of a unique key
      two UPDATEs of the same row
      a table with no index
      the query shows no table name
      """
    Then distinguish-postgres-wait-causes: step 11 of the recipe "move-suite-to-sql-sandbox" mentions each of:
      """
      Only the table name of an INSERT is extracted
      UPDATE
      cannot identify every blocked table
      """

  Scenario: Buffer pins and lightweight locks are not read as brief index contention
    Then distinguish-postgres-wait-causes: step 12 of the recipe "move-suite-to-sql-sandbox" mentions each of:
      """
      A `BufferPin` wait can be protracted
      an `LWLock` wait has multiple causes
      do not infer index contention, brevity or absence of a problem from empty blocking PIDs
      """
    Then distinguish-postgres-wait-causes: the recipe "move-suite-to-sql-sandbox" mentions none of:
      """
      brief
      is a write to a key already written
      without blockers
      """

  Scenario: The read-only database-scoped query and the existing guidance stay
    Then distinguish-postgres-wait-causes: the recipe "move-suite-to-sql-sandbox" still contains each of:
      """
      1. `config/test.exs`: `pool: Ecto.Adapters.SQL.Sandbox`, `pool_size: System.schedulers_online() * 2`, `database: "<app>_test#{System.get_env("MIX_TEST_PARTITION")}"`.
      2. `test/test_helper.exs`: `Ecto.Adapters.SQL.Sandbox.mode(<App>.Repo, :manual)`.
      3. Generate the cases: copy `data_case.ex` and `conn_case.ex` from `mix phx.new` of the same Phoenix version into `test/support/`.
      4. In `DataCase.setup_sandbox/1` use `Sandbox.start_owner!(<App>.Repo, shared: not tags[:async])` and `on_exit(fn -> Sandbox.stop_owner(pid) end)`.
      5. Pick one module that clones or starts a repo; replace its setup with `use <App>.DataCase, async: true`; delete the clone helper's use there.
      6. Run that module alone, then twice with `--seed 0` and a random seed.
      7. If a spawned process fails with a checkout error, add `Sandbox.allow(<App>.Repo, self(), pid)`; for `Task`, call it from the test process so `$callers` carries over.
      8. Repeat per module, oldest and slowest first (`mix test --slowest 20` for diagnosis only).
      9. When no caller remains, delete the clone helper and its `grep -rn` references.
      10. Run the full `mix test` twice under matched conditions; compare wall time and the set of test names with the start, following `recipes/elixir/parallelize-slow-exunit-suite.md`.
      11. While the tests run, sample the test database repeatedly from another terminal using connection settings from the environment: `psql -c "SELECT a.pid, a.state, a.wait_event_type, a.wait_event, pg_blocking_pids(a.pid) AS blocking_pids, substring(a.query FROM '(?i)insert[[:space:]]+into[[:space:]]+([^[:space:] (]+)') AS table_name FROM pg_stat_activity a WHERE datname = current_database() AND a.pid <> pg_backend_pid() AND a.wait_event IS NOT NULL"`.
      give independent tests unique keys for users, workspaces and globally keyed children from one factory function
      Bind each key once and pass it to all its references to keep references consistent. Preserve intentional race, duplicate-key and isolation checks that require shared keys or independent connections.
      14. After each fix, sample again with the same selection, seed and `max_cases` to find the next blocked table; repeat until no `transactionid` wait is sampled. Compare identical test sets and report sampled waits separately from wall time.
      """
    Then distinguish-postgres-wait-causes: step 12 of the recipe "move-suite-to-sql-sandbox" mentions "Do not raise timeouts or serialize the whole suite."
    Then distinguish-postgres-wait-causes: every sentence of the recipe "move-suite-to-sql-sandbox" that mentions a timeout or serializing forbids it
    Then distinguish-postgres-wait-causes: the recipe "move-suite-to-sql-sandbox" contains no credentials

  Scenario: Routing is unchanged and the byte sizes are current
    When distinguish-postgres-wait-causes: I run kogen-canon rules on the repository with phase "doctor" and the task file
    And distinguish-postgres-wait-causes: I run kogen-canon rules on the repository with phase "review" and the task file
    Then distinguish-postgres-wait-causes: the recipe "move-suite-to-sql-sandbox" printed for phase "doctor" equals the one printed for phase "build"
    And distinguish-postgres-wait-causes: phase "review" prints no line starting with "Recipe "
    And distinguish-postgres-wait-causes: the INDEX.tsv row of "recipes/phoenix/move-suite-to-sql-sandbox.md" keeps stack "phoenix", globs "test/**,config/test.exs" and keywords "sandbox,DataCase,database clone,slow suite"
    And distinguish-postgres-wait-causes: the INDEX.tsv row of "recipes/elixir/parallelize-slow-exunit-suite.md" keeps stack "elixir", globs "test/**" and keywords "slow tests,async,parallel,serialised,query count"
    And distinguish-postgres-wait-causes: the recipe "parallelize-slow-exunit-suite" still contains each of:
      """
      4. Resource is the database: use `recipes/phoenix/move-suite-to-sql-sandbox.md`. Follow its diagnosis of cross-test unique-key waits and unique keys for independent fixtures.
      Compare identical test sets and report waits sampled as a separate figure from wall time.
      """
    And distinguish-postgres-wait-causes: every recipe row of INDEX.tsv states the byte size of its file
    And distinguish-postgres-wait-causes: go.mod names no PostgreSQL dependency
