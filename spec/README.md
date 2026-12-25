# kogen-canon specification

This folder is the living specification of `kogen-canon`, checked by every Build through `sh spec/check.sh`.

`kogen-canon` is a stateless CLI that runs coded Go checks (`kogen-canon check`) and delivers stack-routed rules, recipes, and check summaries (`kogen-canon rules`) from embedded canon data.

## Structure

- `prose/01-check.md` (`CHK-1` to `CHK-7`) — `kogen-canon check` CLI, scoping, coded checks, and output format.
- `prose/02-rules.md` (`RUL-1` to `RUL-7`) — `kogen-canon rules` CLI, stack detection, phases, ordering, file globs, and canon index integrity.
- `features/01-check.feature` — executable Gherkin scenarios for `check`.
- `features/02-rules.feature` — executable Gherkin scenarios for `rules` and index integrity.
- `gherkin_test.go`, `spec_test.go` — Go test runner (`//go:build spec`) that parses every feature, checks requirement coverage and step bindings, builds the real binary, and runs every scenario.
- `check.sh` — runs the living spec check (`go vet -tags spec ./spec` and `GOFLAGS=-trimpath go test -count=1 -tags spec ./spec`).

## Checking it

```sh
sh spec/check.sh
```

## Model

No Quint model is included. `kogen-canon` is a stateless command-line tool that reads repository files and embedded canon tables and prints output for one invocation; it has no persistent state, concurrency, or multi-step protocol.
