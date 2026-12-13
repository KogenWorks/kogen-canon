Tests inside one module run in order, except parameters of a parameterized module with `async: true` and `parameterize:` run concurrently on supporting versions (Elixir 1.18 onwards); otherwise only modules overlap.
1. For diagnosis, not a CI timing figure, run `mix test path --slowest 20`; group `describe` blocks by cost: pure, database, full pipeline.
2. One new `*_test.exs` per group, each `async: true`, with only the setup it needs.
3. Balance by measured duration, not by test count.
4. Confirm the set of test names is unchanged: compare `mix test --trace` lists before and after.
