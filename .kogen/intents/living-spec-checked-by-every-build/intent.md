# Add living spec checked by every build

Slug: living-spec-checked-by-every-build
Model: not applicable — kogen-canon is a stateless CLI without persistent state, concurrency, or a multi-step protocol, and this change adds a read-only living specification suite and project check configuration
Acceptance:
- .kogen/intents/living-spec-checked-by-every-build/acceptance.feature
- features/steps/living-spec-checked-by-every-build__steps.js

Past Intents left one-off Gherkin scenarios under `.kogen/intents/` that are not rerun after they land. Today `spec/` does not exist, so `sh spec/check.sh` fails, and `.kogen/project.yaml` has no check named `spec`.

Apply the single commit on branch `lab/living-spec` of this repository if present in the Build checkout (with `.kogen/project.yaml` applied through `.kogen/intents/living-spec-checked-by-every-build/protected-changes.json`), or implement the exact files below directly, to add a zero-dependency Go living specification under `spec/` (build-tagged `//go:build spec` so normal Go test runs do not run it twice, with no comments, docstrings, or TODOs in code):

- `spec/README.md` mapping the layout, how to run `sh spec/check.sh`, and stating plainly that no Quint model is included because `kogen-canon` is a stateless CLI without persistent state, concurrency, or a multi-step protocol.
- Prose chapters `spec/prose/01-check.md` (`CHK-1` through `CHK-7`) and `spec/prose/02-rules.md` (`RUL-1` through `RUL-7`) stating today's caller-visible contract for `check` and `rules`.
- Standard Gherkin features `spec/features/01-check.feature` and `spec/features/02-rules.feature` covering every prose requirement with lasting, falsifiable promises:
  - `check` (`CHK-1` through `CHK-7`): wrong arguments and invalid `go.mod` exiting 2; `go.mod` ownership, nested modules excluding unowned files, symlinked root parity, and skipped directories (`.git`, `.kogen/local`, and marker-backed `deps`, `_build`, and `node_modules`) placed inside a root `go.mod`-owned tree so disabling directory skipping fails the spec; `go-unconditional-skip`; `go-getenv`; `go-init`; `go-direct-provider-api`; finding and count output order.
  - `rules` (`RUL-1` through `RUL-7`): invalid arguments/phases and missing, non-directory, or unreadable paths exiting 2; unreadable skipped directories ignored; stack detection covering `go`, `elixir`, `phoenix`, `ecto`, `postgresql`, `cucumber`, `astro`, `static-site` (root `package.json` without Astro), `ios`, `any`, unrecognized empty repositories, and symlinked roots with at least one rule or recipe prefix asserted per detected stack; `build`, `review`, and `doctor` phase formatting; task ranking and build-vs-doctor recipe filtering; file-glob lookup in `INDEX.tsv` order; `INDEX.tsv` byte counts and `rules/checks.tsv` parity.
- Go spec runner `spec/gherkin_test.go` and `spec/spec_test.go` (`//go:build spec`) verifying unique prose IDs, requirement-tag coverage, exact 1-to-1 step bindings with zero unused bindings, building the real binary into a temporary directory, and running every scenario in parallel against isolated temporary fixtures.
- Executable `spec/check.sh` (mode 0755) running `go vet -tags spec ./spec` and `GOFLAGS=-trimpath go test -count=1 -tags spec ./spec`, leaving the working tree clean.

Wire the living spec into `.kogen/project.yaml` via `.kogen/intents/living-spec-checked-by-every-build/protected-changes.json` (a nonempty JSON array of `path`, `before`, and `after` entries with standard padded base64 of the exact current and replacement full file bytes). Keep every existing line of `.kogen/project.yaml` byte for byte and insert only these two lines directly after the `go-test` check:

```yaml
    - name: spec
      run: 'sh spec/check.sh'
```

Verification commands from the request:
- `test -x spec/check.sh && sh spec/check.sh && test -z "$(git status --porcelain -- spec)"`
- `test -f spec/prose/01-check.md && test -f spec/prose/02-rules.md && test -f spec/features/01-check.feature && test -f spec/features/02-rules.feature && grep -qi 'no Quint model' spec/README.md`
- `grep -A1 'name: spec' .kogen/project.yaml | grep -q 'sh spec/check.sh'`

Unchanged behaviour: all existing Go source code, canon files, build scripts, `go.mod`, and existing files under `features/steps` do not change. Earlier Intents are history and the unit tests stay green.

## Decisions
- Add a zero-dependency Go living specification under spec/ with build tag //go:build spec and no comments, docstrings, or TODOs in code (decision: D1, round 1) (constraint: no new Go module dependencies in go.mod) (constraint: normal go test ./... does not execute spec tests) (evidence: go.mod; Makefile; scripts/check.sh) (source: request)
- Omit a Quint model and state plainly in spec/README.md that no Quint model is included because kogen-canon is a stateless CLI without persistent state, concurrency, or a multi-step protocol (decision: D2, round 1) (evidence: main.go; check.go; rules.go) (source: request)
- Register the spec check running sh spec/check.sh in .kogen/project.yaml directly after go-test via .kogen/intents/living-spec-checked-by-every-build/protected-changes.json without altering any other line (decision: D3, round 1) (constraint: keep every existing line of .kogen/project.yaml byte for byte) (evidence: .kogen/project.yaml) (source: request)
- Keep all existing Go source code, canon files, build scripts, go.mod, and existing files under features/steps unchanged (decision: D4, round 1) (evidence: main.go; check.go; go_checks.go; direct_provider.go; scan_directories.go; rules.go; go.mod; INDEX.tsv; rules/checks.tsv; scripts/check.sh) (source: request)
- Specify the complete spec/ contract in intent.md so Build can deliver it whether or not branch lab/living-spec exists in the Build checkout (decision: D5, round 1) (evidence: check.go; go_checks.go; direct_provider.go; scan_directories.go; rules.go; INDEX.tsv; rules/checks.tsv) (assumption: git show-ref in the shaping checkout did not list lab/living-spec; apply that commit if present or implement the specified files directly) (source: request)

## Source comparison
- Addressed: zero-dependency Go living specification under `spec/` (`spec/README.md`, `spec/prose/01-check.md`, `spec/prose/02-rules.md`, `spec/features/01-check.feature`, `spec/features/02-rules.feature`, `spec/gherkin_test.go`, `spec/spec_test.go`, `spec/check.sh`) with build tag `//go:build spec` and all `CHK-1`..`CHK-7` and `RUL-1`..`RUL-7` promises -> `intent.md`, `acceptance.feature`, `features/steps/living-spec-checked-by-every-build__steps.js`, and `controls.json`.
- Addressed: `.kogen/project.yaml` updated via `.kogen/intents/living-spec-checked-by-every-build/protected-changes.json` with `path`, `before`, and `after` base64 entries inserting `- name: spec` and `run: 'sh spec/check.sh'` directly after `go-test`, with `.kogen/project.yaml` scenario listed under `unproven` in `controls.json` -> `protected-changes.json`, `controls.json`, `acceptance.feature`.
- Addressed: `lab/living-spec` branch reference preserved and full contract restated in `intent.md` so Build and Review are decidable from the checkout even when `lab/living-spec` is absent from local refs -> `intent.md` (D5).
- Omitted / conflicting / superseded: none.

## Tests
- Living spec runner validates prose IDs, requirement tags, step bindings, and runs check and rules scenarios via sh spec/check.sh: spec/gherkin_test.go and spec/spec_test.go executed by sh spec/check.sh (integration)
- Living spec layout, prose chapters, feature files, and README Quint explanation are present and spec/check.sh passes with a clean spec/ tree: acceptance.feature scenarios for spec layout and executable spec runner (scenario)
- Project check configuration registers spec running sh spec/check.sh directly after go-test: acceptance.feature scenario verifying .kogen/project.yaml (scenario)
- Existing Go unit tests stay green without running spec tests under normal go test ./...: GOFLAGS=-trimpath go test ./... (existing)

## Feasibility
- none
