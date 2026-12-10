1. Time it: `mix test --slowest 20`; note total wall time and cores.
2. Find modules that are `async: false`: `grep -rL 'async: true' test --include=*_test.exs`.
3. For each, name the shared resource it touches. None found: make it `async: true`.
4. Resource is the database: use `recipes/phoenix/move-suite-to-sql-sandbox.md`.
5. Resource is app env, named ETS or files: give each such module the same `group:`; make the rest async.
6. Split any single module over about 30 s by `describe` into several async modules (`recipes/elixir/split-slow-test-module.md`).
7. Run `mix test --seed 0` and two random seeds; any new failure is a hidden shared resource.
8. Report wall time before and after on the same machine.
