# Fix swallowed-error rescue nesting

Slug: canon-swallowed-ignore-atom-end
Model: not applicable — this changes which tokens affect an existing source scan, with no new state or lifecycle.
Acceptance:
- .kogen/intents/canon-swallowed-ignore-atom-end/acceptance.feature
- features/steps/canon-swallowed-ignore-atom-end__check.js

Atoms and dot-qualified calls must no longer open or close blocks in the rescue scan. The reported discarded rescue cause must be found on the wildcard clause. Keep the existing rules for which clauses qualify, and keep `blockEnd` behavior unchanged.

Acceptance builds the CLI with `go build -o <binary> .` from the project root using the module's Go toolchain (`go.mod`), then runs the binary's `check <repo-dir>` on an isolated Mix repository with `mix.exs` and `lib/rescue.ex`. The CLI reads the fixture as source; Elixir is not run. The scenario checks exit 1, empty stderr, and the exact ordered `swallowed-errors` diagnostic rows and summary on stdout. Unit coverage calls `checkSwallowed(path, source)` and compares returned findings. The unit suite must pass under `go test ./...`; keep the configured checks and run `make check` before finishing (`.kogen/project.yaml`, `README.md`).

## Decisions
- Ignore `do`, `fn`, and `end` tokens immediately preceded by `:` or `.` when tracking block depth and rescue scope in `checkSwallowed`. (decision: D1, round 1) (evidence: elixir_extra.go; elixir_char_literal.go) (source: request)
- Keep ordinary `do ... end` and `fn ... end` nesting and existing rescue exit behavior, so discard clauses are still reported inside rescue and unrelated wildcard clauses are not reported after it closes. (decision: D2, round 1) (evidence: elixir_extra.go; elixir_swallowed_sections_test.go; elixir_extra_test.go) (source: request)
- Keep the existing `kogen-canon check <repo-dir>` route and `swallowed-errors` finding format, with the finding located on the discard clause. (decision: D3, round 1) (evidence: check.go; main.go; elixir_extra.go) (source: request)
- Reusable modules inside a codebase come before extracting a library. (source: request)
- No AGENTS.md or GEMINI.md files. (source: request)
- Every model call in every Kogen component goes through kogen-executor and its subscription sign-ins. No component other than kogen-executor calls a model provider's API or reads a provider API key. (source: request)
- Canon and kogen_credo must catch repeated code inside one repository, serial tests without a reason, and hand-written set-up where a generator or framework default exists. (source: request)
- No comments, no fallbacks, no options, nothing beyond the outcomes above. (source: request)

## Source comparison
- Addressed: Wanted 1 maps to D1 and both prefixed-token groups in the scenario, covering `:end`, `.end`, `:do`, `.do`, `:fn`, and `.fn`. The exit from the second rescue must not leak into the later wildcard case clause. This matches the preceding-character rule already used by `blockEnd` in `elixir_extra.go`.
- Addressed and superseded: Wanted 2 and the request's `df67871` reproduction (`go test -v -run TestReproSwallowedAtomEnd .`, reported zero findings) map to D3 and the first expected finding in acceptance for the supplied rescue example. The incorrect absence of that finding is replaced, not the check route or output format.
- Addressed: Wanted 3 (`rescueDepth`) maps to D2 and the scenario's real nested blocks, followed by a discard clause that must still be found. Wanted 4 maps to the focused Go unit regressions under Tests and to `go test ./...` above.
- Addressed: the four owner decisions carry through in Decisions. Omitted per Not wanted: comments, fallbacks, options and unrelated changes. No scope conflict identified.

## Tests
- Prefixed closing tokens leave rescue active: add `TestSwallowedRescueKeywordTokens` in `elixir_swallowed_sections_test.go` with the supplied reproduction and assert the exact finding on the discard clause (regression)
- Prefixed opening tokens do not extend rescue past its real closing delimiter: include both atom and dot forms for `do` and `fn` in `TestSwallowedRescueKeywordTokens`, with a later wildcard outside rescue and no false finding (unit)
- Real nested block and anonymous-function delimiters leave the surrounding rescue active until its actual boundary: cover both forms in `TestSwallowedRescueKeywordTokens` and retain `TestSwallowedRescueSections` (unit)
- Correct diagnostic locations with no rescue-scope leak at the command boundary: `Find discarded rescue causes without leaking rescue scope` in `acceptance.feature` (scenario)

## Feasibility
- Go 1.27.2 and Node v24.21.0 were available; `GOFLAGS=-trimpath go test ./...` passed on the unchanged tree (probe 1: exit 0, 14.2 s).
- A focused check of the scenario's source through the compiled CLI produced swallowed-error rows on lines 19 and 34 on the baseline, and on lines 8 and 34 with a scratch reference guard. Both binary invocations exited 1, confirming that the diagnostic locations, not just status and count, distinguish the bug (probe 2: exit 0, 7.3 s).
- Generated the bounded reference patch and seven wrong overlays against the inspected source for readiness controls (probe 3: exit 0, 0.0 s).
