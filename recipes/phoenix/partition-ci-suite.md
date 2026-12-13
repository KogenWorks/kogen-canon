Use when one CI job runs a suite longer than the others.
1. `config/test.exs` database name ends with `#{System.get_env("MIX_TEST_PARTITION")}`.
2. Matrix job: `MIX_TEST_PARTITION: ${{ matrix.p }}` with `p: [1, 2, 3, 4]` and `mix test --partitions 4`.
3. Each job runs `mix ecto.create` and `mix ecto.migrate` for its own database.
4. Under matched conditions, compare the slowest partition's wall time with the unpartitioned full `mix test`; compare the sum of selected test counts and failures, skipped and excluded counts with the unpartitioned run.
