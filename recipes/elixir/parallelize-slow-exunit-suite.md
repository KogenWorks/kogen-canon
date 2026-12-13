1. Time the full `mix test` exactly as CI runs it, end to end, with normal concurrency and timeouts; note wall time, cores and the `max_cases` printed in the Mix header.
2. Find modules that are `async: false`: `grep -rL 'async: true' test --include=*_test.exs`.
3. For each, name the shared resource it touches. None found: make it `async: true`.
4. Resource is the database: use `recipes/phoenix/move-suite-to-sql-sandbox.md`.
5. Resource is app env, named ETS or files: give each such module the same `group:`; make the rest async. Group only modules that conflict on a resource.
6. Split any single module over about 30 s by `describe` into several async modules (`recipes/elixir/split-slow-test-module.md`); balance new modules by measured duration, not test count. Tests inside one module run in order, except parameters of a parameterized module with `async: true` and `parameterize:` run concurrently on supporting versions (Elixir 1.18 onwards); otherwise only modules overlap.
7. Before enabling async, isolate each query count assertion: the sandbox isolates rows, not a VM-wide telemetry handler. Attach a handler with a unique handler id for each count.
8. Scope the count to the measured operation: count only events emitted by the test process or a process whose `$callers` contains the test pid. Include awaited child work such as `Task.async` and `Task.async_stream`; detach the handler in an `after` block even on failure.
9. Run a negative control with two queries in the measured operation and one unrelated concurrent query: expect 2; an unscoped counter must fail the control by counting 3. Ensure the unrelated query runs while the handler is attached and the measured queries are counted.
10. Keep tests that deliberately open an independent connection to provoke a race and keep every existing count threshold; do not raise a threshold to absorb another case's queries. Preserve race tests and cold starts.
11. Run `mix test --seed 0` and two random seeds; any new failure is a hidden shared resource.
12. Report wall time before and after on the same machine under matched conditions. Match host, scheduler count, `max_cases`, concurrent load, cache state, selection and seed; repeat comparable runs and record the spread, failures, skipped and excluded counts.
13. For diagnosis only, find slow tests and modules with `mix test --slowest 20` and `mix test --slowest-modules 10`, not for before or after timing. `--slowest`, `--slowest-modules` and `--trace` turn on trace, which sets `max_cases` to 1 and ignores test timeouts. In the Mix 1.20.4 probe on two schedulers, plain `mix test` had `max_cases` 4 with trace off, while both `--slowest 20` and `--slowest-modules 10` had `max_cases` 1 with trace on.
14. Separate setup, external VM or daemon startup, async time and serial time; observe overlap with a non-serializing ExUnit formatter instead of trace, and never sum overlapping durations.

Sources: https://mix.hexdocs.pm/Mix.Tasks.Test.html and https://hexdocs.pm/ex_unit/ExUnit.Case.html.
