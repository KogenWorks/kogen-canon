# Fix production config keyword scanning

Slug: canon-home-config-else-atom
Model: not applicable — this corrects token classification in an existing source scan, with no new domain state or lifecycle.
Acceptance:
- .kogen/intents/canon-home-config-else-atom/acceptance.feature
- features/steps/canon-home-config-else-atom__check.js

`checkHomeConfig` in `elixir_extra.go` must report qualifying environment defaults in the production branch of `config/runtime.exs` without letting keyword atoms or qualified calls change where that branch ends. Replace the incorrect scope tracking, not the rule for which defaults qualify. Other checks and their behavior are unchanged.

Acceptance builds the CLI with `go build -o <binary> .` from the repository root using the Go toolchain in `go.mod` and runs the built binary's `check <repo-dir>` on an isolated directory with a `mix.exs` marker and the feature's `config/runtime.exs` source; it does not execute Elixir. Each scenario expects exit 1, empty stderr, and exactly the ordered `home-config-defaults` lines on stdout: a finding with the relative file and source line, followed by the summary count. Keep the configured checks, including `go test ./...` with the configured flags, and run `make check` before finishing. (evidence: check.go; main.go; go.mod; .kogen/project.yaml; README.md)

## Decisions
- In `checkHomeConfig` in `elixir_extra.go`, ignore `do`, `fn`, `end`, and `else` tokens immediately preceded by `:` or `.` when tracking block depth and locating the `else` branch. (decision: D1, round 1) (evidence: elixir_extra.go) (source: request)
- A real `else` of `if config_env() == :prod do ... else ... end` still stops the production scan so non-prod fallbacks in the `else` branch are not flagged; genuine nested blocks retain their own boundaries. (decision: D2, round 1) (evidence: elixir_extra.go; elixir_extra_test.go) (source: request)
- Keep the existing `home-config-defaults` check route and diagnostic format; report the qualifying fallback after the `:else` atom on the fallback's source line. (decision: D3, round 1) (evidence: check.go; elixir_extra.go; main.go; checks/elixir.md) (source: request)
- Reusable modules inside a codebase come before extracting a library. (source: request)
- No AGENTS.md or GEMINI.md files. (source: request)
- Every model call in every Kogen component goes through kogen-executor and its subscription sign-ins. No component other than kogen-executor calls a model provider's API or reads a provider API key. (source: request)
- Canon and kogen_credo must catch repeated code inside one repository, serial tests without a reason, and hand-written set-up where a generator or framework default exists. (source: request)
- The principles in the Room are for Kogen's own repositories, not for every repository that uses canon. (source: request)
- No comments, no fallbacks, no options, nothing beyond the outcomes above. (source: request)

## Source comparison
- Addressed: Wanted 1 maps to D1 and the atom and qualified-call fixtures in `acceptance.feature`. All four named keywords are covered for both prefixes, with the scope effect observed through the real check.
- Addressed and superseded: Wanted 2 and the reproduction on `main` (`1e357c9`, `go run . check <dir>`) map to D3 and “Report the fallback after the else atom.” The feature keeps the supplied production guard, `mode = :else`, `API_URL` and `http://localhost:4000` inputs verbatim. The old exit 0 and `home-config-defaults: 0` are superseded by a finding and exit 1; the acceptance invokes the compiled binary so it observes the check's own status.
- Addressed: Wanted 3 maps to D2 and the feature's real-`else` counterexamples, which expect only the production finding even when the non-prod branch contains the same kind of default. Wanted 4 maps to the focused tests below: the `:else`, `:end`, and `:do` cases each include a genuine outer `else`, and the unit suite must pass under `go test ./...`.
- Addressed: all five owner decisions remain in Decisions. Omitted per Not wanted: new comments, fallbacks, options and unrelated work. No protected file needs an implementation edit.

## Tests
- Keyword atoms do not change production scope: add table-driven `TestProductionDefaultsKeywordTokens` in `elixir_extra_test.go` covering the four atoms individually before a qualifying production fallback, each with a real outer `else` containing an unreported fallback; assert the exact returned findings from `checkHomeConfig(path, source)` (regression)
- Dot-qualified keyword calls do not change production scope: cover the four calls individually in `TestProductionDefaultsKeywordTokens`, also asserting the exact production finding and no non-prod finding (unit)
- A genuine outer else excludes non-prod fallbacks while real nested delimiters preserve the enclosing scope: retain `TestElixirContextRegressions` and cover the nested and outer boundaries in “Pass nested real else and an end atom before the production boundary” (scenario)
- The original runtime config reproducer reports the production fallback through the CLI: “Report the fallback after the else atom” and the opening-keyword and qualified-call cases in `acceptance.feature` (scenario)

## Feasibility
- Go 1.27.2 built the CLI and the unchanged scanner printed `home-config-defaults: 0` for the supplied reproducer (probe 1: exit 0, 2.8 s).
- `make check` passed all four configured checks on the unchanged tree (probe 2: exit 0, 4.6 s).
- The configured Node executable, Cucumber package path, and Python 3 for generating scratch controls were available (probe 3: exit 0, 0.3 s).
- Generated the reference and seven wrong overlays for the token and branch boundaries (probe 4: exit 0, 0.3 s).
- The observer accepted a known finding and independently rejected an extra finding even though the required diagnostic and exit status were present (probes 5 and 6: exit 0 in 3.2 s and expected exit 1 in 2.4 s).
- The reference patch and all wrong patch contexts applied or passed `git apply --check` as appropriate; `go test ./...` passed with the scratch reference (probe 7: exit 0, 3.4 s).
- evidence: {"id":"cli-observer","kind":"observer","inputs":[".kogen/intents/canon-home-config-else-atom/acceptance.feature"],"observers":["features/steps/canon-home-config-else-atom__check.js"],"checks":[{"name":"good","command":"d=$(mktemp -d) || exit 2; trap 'rm -rf \"$d\"' EXIT; sed 's/mode = :else/mode = :other/' .kogen/intents/canon-home-config-else-atom/acceptance.feature > \"$d/witness.feature\" || exit 2; if NODE_PATH=\"$KOGEN_CUCUMBER\" \"$KOGEN_NODE\" \"$KOGEN_CUCUMBER/@cucumber/cucumber/bin/cucumber.js\" --strict --require 'features/steps/canon-home-config-else-atom__check.js' --format summary --name '^Report the fallback after the else atom$' \"$d/witness.feature\" > \"$d/log\" 2>&1 && grep -q '^1 scenario (1 passed)$' \"$d/log\"; then printf '%s\\n' 'accepted exactly one expected diagnostic'; else cat \"$d/log\"; exit 2; fi","exit":0,"output":"accepted exactly one expected diagnostic\n"},{"name":"bad","command":"d=$(mktemp -d) || exit 2; trap 'rm -rf \"$d\"' EXIT; sed -e 's/mode = :else/mode = :other/' -e '/^        url = /p' .kogen/intents/canon-home-config-else-atom/acceptance.feature > \"$d/witness.feature\" || exit 2; NODE_PATH=\"$KOGEN_CUCUMBER\" \"$KOGEN_NODE\" \"$KOGEN_CUCUMBER/@cucumber/cucumber/bin/cucumber.js\" --strict --require 'features/steps/canon-home-config-else-atom__check.js' --format summary --name '^Report the fallback after the else atom$' \"$d/witness.feature\" > \"$d/log\" 2>&1; result=$?; if [ \"$result\" -eq 1 ] && grep -q '^1 scenario (1 failed)$' \"$d/log\" && grep -q 'kogen-canon check: got .*config/runtime.exs:4.*; want ' \"$d/log\"; then printf '%s\\n' 'rejected an extra diagnostic despite the expected finding being present'; exit 1; fi; cat \"$d/log\"; exit 2","exit":1,"output":"rejected an extra diagnostic despite the expected finding being present\n"}]}
