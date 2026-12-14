1. For a sandbox-capable adapter, set manual mode once. Start one SQL Sandbox owner per test and stop it on exit.
2. Allow a child process before its first query. Stop children before the owner. Keep shared mode out of async tests.
3. Preserve separate connections for races and commit visibility. In Phoenix use the generated DataCase or ConnCase and follow move-suite-to-sql-sandbox.
4. For a write race, have each writer report pg_backend_pid() inside its transaction and wait at a barrier. Bound both readiness and release waits. Assert distinct backends before releasing them together; this proves independent checkouts, not overlapping SQL statements. Seed data visible to both connections and assert the expected winners, conflicts and persisted state.
5. Before increasing pool_size, measure simultaneous owners and checkout waits. Compare the same test selection and seeds. More connections cannot parallelize callers sharing one sandbox owner.
