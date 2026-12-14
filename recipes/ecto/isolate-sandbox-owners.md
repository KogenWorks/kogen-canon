1. For a sandbox-capable adapter, set manual mode once. Start one SQL Sandbox owner per test and stop it on exit.
2. Allow a child process before its first query. Stop children before the owner. Keep shared mode out of async tests.
3. Preserve separate connections for races and commit visibility. In Phoenix use the generated DataCase or ConnCase and follow move-suite-to-sql-sandbox.
