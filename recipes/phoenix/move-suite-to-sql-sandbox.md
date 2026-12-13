Use when tests clone a database, start a repo per test, or lack `DataCase`/`ConnCase`.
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
