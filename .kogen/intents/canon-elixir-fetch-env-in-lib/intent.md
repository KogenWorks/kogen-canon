# Report fetch_env calls in Elixir lib modules

Slug: canon-elixir-fetch-env-in-lib
Model: not applicable — the check scans one source text per file and prints findings; there is no persistent state or interacting rules
Acceptance:
- .kogen/intents/canon-elixir-fetch-env-in-lib/acceptance.feature
- features/steps/canon-elixir-fetch-env-in-lib__check.js

`checkElixirEnv` in `elixir.go` only recognizes `System.get_env` and `Mix.env`, so `kogen-canon check` prints `elixir-env-in-lib: 0` and exits 0 for an Elixir project whose `lib/demo.ex` calls `System.fetch_env!("SECRET_KEY")` inside `defmodule Demo`.

After this change `elixir-env-in-lib` also reports `System.fetch_env` and `System.fetch_env!` calls in Elixir `lib/` modules outside `Config` or `Release` modules, with the same finding line and the same scope rules as `System.get_env`. A `System.fetch_env` or `System.fetch_env!` call inside a `Config` or `Release` module, or inside a comment, string or sigil, is not reported. Everything else is unchanged.

## Decisions
- `checkElixirEnv` treats `System.fetch_env` (which also covers `System.fetch_env!`) exactly like `System.get_env`: same finding id, message and line, same module scoping by `Config`/`Release` suffix, and the same masking of comments, strings and sigils; no new option, comment or fallback. (constraint: no comments, fallbacks or options) (evidence: elixir.go; elixir_env_scope_test.go) (source: request)
- Go unit tests are added to `elixir_env_scope_test.go` for `System.fetch_env` and `System.fetch_env!` outside and inside `Config` and `Release` modules and inside string literals. (evidence: elixir_env_scope_test.go; check_test.go) (source: request)
- Every configured check (`format`, `compile`, `vet`, `go-test`) keeps passing. (evidence: .kogen/project.yaml) (source: request)

## Source comparison
- Addressed: `System.fetch_env` and `System.fetch_env!` outside `Config`/`Release` in `lib/` modules are reported as `elixir-env-in-lib` (scenario outline with both calls).
- Addressed: the same calls inside `Config` or `Release` modules, comments, strings and sigils are not reported (two scenario outlines and one mixed-module scenario).
- Addressed: Go unit tests for both calls inside and outside `Config`/`Release` and in string literals (Tests).
- Addressed: all configured checks keep passing.
- Omitted: no comments, fallbacks, options or other behavior.

## Tests
- `System.fetch_env` and `System.fetch_env!` are reported outside `Config`/`Release` modules and not reported inside them or inside string literals: new test in `elixir_env_scope_test.go` through `checkElixirEnv` (unit)
- `kogen-canon check` on a project with `lib/demo.ex` reports both calls outside `Config`/`Release` and stays silent for `Config`/`Release` modules, comments, strings and sigils: scenarios in acceptance.feature through the built binary (scenario)
- Configured project checks keep passing: `make check` (format, compile, vet, go-test) (existing)
- none: the check reads each file of one repository once and the request does not describe an operation whose store or service work could grow with a record count.

## Feasibility
- none
