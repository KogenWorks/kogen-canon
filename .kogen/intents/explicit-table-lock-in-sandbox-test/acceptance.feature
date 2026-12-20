Feature: PostgreSQL lock contention recipe documents explicit table locks in sandbox tests
  This feature checks recipes/postgresql/diagnose-lock-contention.md, INDEX.tsv and the built
  kogen-canon rules command on a PostgreSQL fixture repository.

  Scenario: Step 10 documents explicit table locks in sandbox tests while keeping existing steps
    Then explicit-table-lock-in-sandbox-test: "recipes/postgresql/diagnose-lock-contention.md" keeps existing steps 1 to 9 at positions 1 to 9 and existing step 10 at position 11 word for word:
      """
      1. Sample the test database during the stall. Select pid, wait_event_type, wait_event and pg_blocking_pids(pid) from pg_stat_activity for the current database.
      2. When sampling misses intermittent waits, enable log_lock_waits with a short deadlock_timeout in the disposable test cluster only to read the waiting statement, the holder and the key from the server log.
      3. Run one per-connection marker statement carrying the test module's name with statement logging for the diagnosis run to match each logged wait to a test.
      4. Correlate waiting and blocking transactions with fixture operations. A transactionid wait alone cannot distinguish duplicate inserts from competing updates.
      5. On the fixture connection, compare granted relation locks in pg_locks before and after setup. Filter by pid = pg_backend_pid() and the table's regclass. A held lock alone does not prove another test waited.
      6. Read the definition of the unique index or constraint the wait names and compare fixtures on its exact columns before judging them independent, because rows in different tenants can still share a key unique across the whole table.
      7. Check the whole transaction before replacing setup with direct inserts. If later code requests an exclusive table lock, two writers can deadlock upgrading their row-exclusive locks. Preserve the original lock order. Schedule independent cases that need the same exclusive lock in one group. Keep competing writers inside race tests concurrent.
      8. Give independent fixtures distinct keys. Preserve intentional conflicts. Rerun with the same seed and report waits separately from wall time.
      9. A test-created trigger can lock its table against concurrent writers even inside a sandbox transaction. If writers need the table while the trigger exists, isolate the trigger test in a migrated private schema and set the search path on every connection. Keep its sandbox owner and concurrent writers; savepoint rollback releases the lock only after the trigger assertions finish.
      11. Remove the wait log, statement log and marker before the change is finished. Never change a shared or long-lived server's settings.
      """
    And explicit-table-lock-in-sandbox-test: step 10 of "recipes/postgresql/diagnose-lock-contention.md" states the sandbox table-lock cause and symptom chain
    And explicit-table-lock-in-sandbox-test: step 10 of "recipes/postgresql/diagnose-lock-contention.md" states the private schema fix and deliberate ROW EXCLUSIVE reproduction

  Scenario: kogen-canon rules hands step 10 to PostgreSQL builds for table-lock tasks
    Given explicit-table-lock-in-sandbox-test: a fixture PostgreSQL repository with "mix.exs" depending on "postgrex"
    And explicit-table-lock-in-sandbox-test: a task file containing:
      """
      Tests fail with DBConnection.OwnershipError after a table lock inside the sandbox.
      """
    When explicit-table-lock-in-sandbox-test: I run kogen-canon rules on the repository with phase "build" and the task file
    And explicit-table-lock-in-sandbox-test: I run kogen-canon rules on the repository with phase "review" and the task file
    Then explicit-table-lock-in-sandbox-test: phase "build" exits 0 and prints "Recipe diagnose-lock-contention" with a step 10 containing "LOCK TABLE"
    And explicit-table-lock-in-sandbox-test: phase "review" exits 0 and prints no line starting with "Recipe "
    When explicit-table-lock-in-sandbox-test: I run kogen-canon rules on the repository with phase "build" and a task containing "Explicit LOCK TABLE blocks concurrent test modules."
    Then explicit-table-lock-in-sandbox-test: the last build run for keyword "lock table" exits 0 and prints "Recipe diagnose-lock-contention" with a step 10 containing "LOCK TABLE"
    When explicit-table-lock-in-sandbox-test: I run kogen-canon rules on the repository with phase "build" and a task containing "Sandbox owner died with query_canceled."
    Then explicit-table-lock-in-sandbox-test: the last build run for keyword "query_canceled" exits 0 and prints "Recipe diagnose-lock-contention" with a step 10 containing "LOCK TABLE"

  Scenario: INDEX.tsv keeps existing keywords, adds the new ones and matches file sizes
    Then explicit-table-lock-in-sandbox-test: the INDEX.tsv row of "recipes/postgresql/diagnose-lock-contention.md" keeps stack "postgresql", globs "test/**,tests/**,features/**", kind "recipes" and all existing keywords plus "lock table" and "query_canceled"
    And explicit-table-lock-in-sandbox-test: every recipe row of INDEX.tsv states the byte size of its file
