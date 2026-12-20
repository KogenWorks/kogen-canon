Feature: The PostgreSQL lock contention recipe covers wait logging, test markers and index definitions
  This feature builds kogen-canon, runs its rules command on a fixture PostgreSQL repository with a lock-wait task,
  and verifies the updated recipes/postgresql/diagnose-lock-contention.md file, the handed build output, INDEX.tsv
  and the preservation of all existing steps and other recipes.

  Background:
    Given lock-recipe-names-wait-log-and-marker: a fixture PostgreSQL repository
    And lock-recipe-names-wait-log-and-marker: a task file containing:
      """
      Async PostgreSQL tests hit intermittent lock wait delays on a unique key during parallel runs.
      """
    When lock-recipe-names-wait-log-and-marker: I run kogen-canon rules on the repository with phase "build" and the task file

  Scenario: The recipe adds wait logging, test markers, index checks and cleanup
    Then lock-recipe-names-wait-log-and-marker: the exit code is 0
    And lock-recipe-names-wait-log-and-marker: the lock contention recipe consists of numbered steps
    And lock-recipe-names-wait-log-and-marker: a step of the lock contention recipe names log_lock_waits and deadlock_timeout for the disposable test cluster only
    And lock-recipe-names-wait-log-and-marker: a step of the lock contention recipe adds a per-connection test-module marker and statement logging
    And lock-recipe-names-wait-log-and-marker: a step of the lock contention recipe says to read the unique index or constraint definition before judging fixtures independent
    And lock-recipe-names-wait-log-and-marker: the lock contention recipe requires removing the wait log, statement log and marker before finishing and forbids changing a shared or long-lived server
    And lock-recipe-names-wait-log-and-marker: the rendered build recipe matches the lock contention recipe file

  Scenario: The six existing steps keep their sentences and relative order
    Then lock-recipe-names-wait-log-and-marker: the lock contention recipe and rendered build output keep every sentence of the six existing steps in order:
      """
      Sample the test database during the stall. Select pid, wait_event_type, wait_event and pg_blocking_pids(pid) from pg_stat_activity for the current database.
      Correlate waiting and blocking transactions with fixture operations. A transactionid wait alone cannot distinguish duplicate inserts from competing updates.
      On the fixture connection, compare granted relation locks in pg_locks before and after setup. Filter by pid = pg_backend_pid() and the table's regclass. A held lock alone does not prove another test waited.
      Check the whole transaction before replacing setup with direct inserts. If later code requests an exclusive table lock, two writers can deadlock upgrading their row-exclusive locks. Preserve the original lock order. Schedule independent cases that need the same exclusive lock in one group. Keep competing writers inside race tests concurrent.
      Give independent fixtures distinct keys. Preserve intentional conflicts. Rerun with the same seed and report waits separately from wall time.
      A test-created trigger can lock its table against concurrent writers even inside a sandbox transaction. If writers need the table while the trigger exists, isolate the trigger test in a migrated private schema and set the search path on every connection. Keep its sandbox owner and concurrent writers; savepoint rollback releases the lock only after the trigger assertions finish.
      """

  Scenario: Routing, phases, index metadata and other recipes stay intact
    When lock-recipe-names-wait-log-and-marker: I run kogen-canon rules on the repository with phase "doctor" and the task file
    And lock-recipe-names-wait-log-and-marker: I run kogen-canon rules on the repository with phase "review" and the task file
    Then lock-recipe-names-wait-log-and-marker: the recipe "diagnose-lock-contention" printed for phase "doctor" equals the one printed for phase "build"
    And lock-recipe-names-wait-log-and-marker: phase "review" prints no line starting with "Recipe "
    And lock-recipe-names-wait-log-and-marker: the INDEX.tsv row of "recipes/postgresql/diagnose-lock-contention.md" keeps stack "postgresql", globs "test/**,tests/**,features/**" and keywords "lock wait,lock contention,transactionid,unique key,unique-key,blocked query,slow suite,slow tests,deadlock,exclusivelock,table lock,test trigger,lock table,query_canceled"
    And lock-recipe-names-wait-log-and-marker: every recipe row of INDEX.tsv states the byte size of its file
    And lock-recipe-names-wait-log-and-marker: all other recipes match the Shape snapshot:
      """
      985863596210f52d8e03a15b2df475fc65d25c1ec9b8ffa019ce6a487dde01c0
      """
