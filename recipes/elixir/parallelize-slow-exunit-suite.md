1. Time it: `mix test --slowest 20`; note total wall time and cores.
2. Find modules that are `async: false`: `grep -rL 'async: true' test --include=*_test.exs`.
3. For each, name the shared resource it touches. None found: make it `async: true`.
4. Resource is the database: use `recipes/phoenix/move-suite-to-sql-sandbox.md`.
5. Resource is app env, named ETS or files: give each such module the same `group:`; make the rest async.
6. Split any single module over about 30 s by `describe` into several async modules (`recipes/elixir/split-slow-test-module.md`).
7. Before enabling async, isolate each query count assertion: the sandbox isolates rows, not a VM-wide telemetry handler. Attach a handler with a unique handler id for each count.
8. Scope the count to the measured operation: count only events emitted by the test process or a process whose `$callers` contains the test pid. Include awaited child work such as `Task.async` and `Task.async_stream`; detach the handler in an `after` block even on failure.
9. Run a negative control with two queries in the measured operation and one unrelated concurrent query: expect 2; an unscoped counter must fail the control by counting 3. Ensure the unrelated query runs while the handler is attached and the measured queries are counted.
10. Keep tests that deliberately open an independent connection to provoke a race and keep every existing count threshold; do not raise a threshold to absorb another case's queries.
11. Run `mix test --seed 0` and two random seeds; any new failure is a hidden shared resource.
12. Report wall time before and after on the same machine.
