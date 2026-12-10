Use when a test fails with `DBConnection.OwnershipError` or data is missing from a spawned process.
1. Find the process that calls `Repo`: `Task`, GenServer, Oban job, LiveView.
2. LiveView and `Phoenix.ConnTest`: nothing to do under `ConnCase`; the owner is found through the conn.
3. `Task.Supervisor.async_nolink` or a started GenServer: `Sandbox.allow(Repo, self(), pid)` right after start.
4. Oban: use `Oban.Testing` with `testing: :manual` and `perform_job/2`; do not run queues in tests.
5. If no pid is reachable, restructure to pass the repo work to the caller; do not use `shared: true` in an async module.
6. Run the module with `--repeat-until-failure 50`.
