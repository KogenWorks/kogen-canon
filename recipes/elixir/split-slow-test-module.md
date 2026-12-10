Tests inside one module always run in order; only modules overlap.
1. `mix test path --slowest 20`; group `describe` blocks by cost: pure, database, full pipeline.
2. One new `*_test.exs` per group, each `async: true`, with only the setup it needs.
3. Balance by seconds, not by test count.
4. Confirm the set of test names is unchanged: compare `mix test --trace` lists before and after.
