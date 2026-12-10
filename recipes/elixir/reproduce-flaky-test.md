1. Take the failing seed from the CI log: `mix test --seed <seed>`.
2. Narrow: `mix test path:LINE --repeat-until-failure 200`.
3. Look for: shared global state, `Process.sleep`, `capture_log` matching generic text, two fetches around a state change, `DateTime` equality.
4. Fix the cause; never add retry or `@tag :skip`.
5. Run the module 200 times with `--repeat-until-failure` and under `--seed 0`.
