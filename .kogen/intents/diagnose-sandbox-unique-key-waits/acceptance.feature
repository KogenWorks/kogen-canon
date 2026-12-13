Feature: The SQL Sandbox recipe diagnoses cross-test unique-key waits and the parallel ExUnit recipe leads to it
  This feature builds kogen-canon, runs its rules command on a fixture Phoenix repository with a task about async
  PostgreSQL tests that wait on each other, and observes the recipe lines the binary prints and the INDEX.tsv rows.

  Background:
    Given diagnose-sandbox-unique-key-waits: a fixture Phoenix repository
    And diagnose-sandbox-unique-key-waits: a task file containing:
      """
      Async PostgreSQL tests in our Phoenix ExUnit suite wait on each other: an account insert waited seconds and another was canceled. Make the slow tests run in parallel.
      """
    When diagnose-sandbox-unique-key-waits: I run kogen-canon rules on the repository with phase "build" and the task file

  Scenario: The sandbox recipe gives a runnable read-only query of the test database
    Then diagnose-sandbox-unique-key-waits: the exit code is 0
    Then diagnose-sandbox-unique-key-waits: the sampling query of the recipe "move-suite-to-sql-sandbox" is a read-only SELECT over pg_stat_activity
    And diagnose-sandbox-unique-key-waits: the sampling query of the recipe "move-suite-to-sql-sandbox" names pg_blocking_pids, wait_event_type and wait_event
    And diagnose-sandbox-unique-key-waits: the sampling query of the recipe "move-suite-to-sql-sandbox" excludes other databases
    And diagnose-sandbox-unique-key-waits: the sampling query of the recipe "move-suite-to-sql-sandbox" selects no raw query text
    And diagnose-sandbox-unique-key-waits: the recipe "move-suite-to-sql-sandbox" contains no credentials

  Scenario: Transaction visibility is told apart from index contention
    Then diagnose-sandbox-unique-key-waits: the recipe "move-suite-to-sql-sandbox" mentions each of:
      """
      transaction visibility
      index contention
      transactionid
      """

  Scenario: Independent tests get unique fixture keys and the intentional checks stay
    Then diagnose-sandbox-unique-key-waits: the recipe "move-suite-to-sql-sandbox" mentions each of:
      """
      users
      workspaces
      globally keyed
      references consistent
      duplicate
      race
      isolation
      next blocked table
      """

  Scenario: Raising timeouts and serializing the suite are not recommended
    Then diagnose-sandbox-unique-key-waits: every sentence of the recipe "move-suite-to-sql-sandbox" that mentions a timeout or serializing forbids it

  Scenario: The parallel recipe leads to the diagnosis and keeps its timing checks
    Then diagnose-sandbox-unique-key-waits: step 4 of the recipe "parallelize-slow-exunit-suite" mentions "recipes/phoenix/move-suite-to-sql-sandbox.md"
    And diagnose-sandbox-unique-key-waits: step 4 of the recipe "parallelize-slow-exunit-suite" mentions "unique keys"
    And diagnose-sandbox-unique-key-waits: the recipe "parallelize-slow-exunit-suite" mentions each of:
      """
      identical test sets
      waits sampled
      separate figure from wall time
      """
    And diagnose-sandbox-unique-key-waits: the recipe "move-suite-to-sql-sandbox" mentions each of:
      """
      identical test sets
      sampled waits
      wall time
      """
    And diagnose-sandbox-unique-key-waits: the recipe "parallelize-slow-exunit-suite" still contains each of:
      """
      Find modules that are `async: false`: `grep -rL 'async: true' test --include=*_test.exs`.
      Resource is the database: use `recipes/phoenix/move-suite-to-sql-sandbox.md`.
      Before enabling async, isolate each query count assertion: the sandbox isolates rows, not a VM-wide telemetry handler. Attach a handler with a unique handler id for each count.
      Scope the count to the measured operation: count only events emitted by the test process or a process whose `$callers` contains the test pid. Include awaited child work such as `Task.async` and `Task.async_stream`; detach the handler in an `after` block even on failure.
      Run a negative control with two queries in the measured operation and one unrelated concurrent query: expect 2; an unscoped counter must fail the control by counting 3. Ensure the unrelated query runs while the handler is attached and the measured queries are counted.
      Keep tests that deliberately open an independent connection to provoke a race and keep every existing count threshold; do not raise a threshold to absorb another case's queries.
      Run `mix test --seed 0` and two random seeds; any new failure is a hidden shared resource.
      Report wall time before and after on the same machine under matched conditions.
      """
    And diagnose-sandbox-unique-key-waits: step 1 of the recipe "parallelize-slow-exunit-suite" mentions "full `mix test`"

  Scenario: The existing sandbox setup steps are kept
    Then diagnose-sandbox-unique-key-waits: the recipe "move-suite-to-sql-sandbox" still contains each of:
      """
      1. `config/test.exs`: `pool: Ecto.Adapters.SQL.Sandbox`, `pool_size: System.schedulers_online() * 2`, `database: "<app>_test#{System.get_env("MIX_TEST_PARTITION")}"`.
      2. `test/test_helper.exs`: `Ecto.Adapters.SQL.Sandbox.mode(<App>.Repo, :manual)`.
      4. In `DataCase.setup_sandbox/1` use `Sandbox.start_owner!(<App>.Repo, shared: not tags[:async])` and `on_exit(fn -> Sandbox.stop_owner(pid) end)`.
      7. If a spawned process fails with a checkout error, add `Sandbox.allow(<App>.Repo, self(), pid)`; for `Task`, call it from the test process so `$callers` carries over.
      9. When no caller remains, delete the clone helper and its `grep -rn` references.
      """
    And diagnose-sandbox-unique-key-waits: step 8 of the recipe "move-suite-to-sql-sandbox" mentions "diagnosis only"
    And diagnose-sandbox-unique-key-waits: step 10 of the recipe "move-suite-to-sql-sandbox" mentions "full `mix test`"

  Scenario: Routing is unchanged and the rendered recipes are the same for build and doctor
    When diagnose-sandbox-unique-key-waits: I run kogen-canon rules on the repository with phase "doctor" and the task file
    And diagnose-sandbox-unique-key-waits: I run kogen-canon rules on the repository with phase "review" and the task file
    Then diagnose-sandbox-unique-key-waits: the recipe "move-suite-to-sql-sandbox" printed for phase "doctor" equals the one printed for phase "build"
    And diagnose-sandbox-unique-key-waits: the recipe "parallelize-slow-exunit-suite" printed for phase "doctor" equals the one printed for phase "build"
    And diagnose-sandbox-unique-key-waits: phase "review" prints no line starting with "Recipe "
    And diagnose-sandbox-unique-key-waits: the INDEX.tsv row of "recipes/phoenix/move-suite-to-sql-sandbox.md" keeps stack "phoenix", globs "test/**,config/test.exs" and keywords "sandbox,DataCase,database clone,slow suite"
    And diagnose-sandbox-unique-key-waits: the INDEX.tsv row of "recipes/elixir/parallelize-slow-exunit-suite.md" keeps stack "elixir", globs "test/**" and keywords "slow tests,async,parallel,serialised,query count"
    And diagnose-sandbox-unique-key-waits: every recipe row of INDEX.tsv states the byte size of its file
