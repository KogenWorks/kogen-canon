# Reject nested ExUnit async options

Slug: canon-exunit-nested-async-option
Model: not applicable — the check classifies Elixir source text without persistent state.
Acceptance:
- .kogen/intents/canon-exunit-nested-async-option/acceptance.feature
- features/steps/canon-exunit-nested-async-option__check.js

For an unlisted test file, `checkExUnit(path, source string, listed bool) []finding` accepts `async: true` only as a top-level keyword option of the `use ...Case` call, whether the options are bracketed or unbracketed. The outer keyword list, when present, is the option list; a list, map or other nested value inside an option is not. A nested `async: true` alone does not opt in; a literal top-level `async: true` still opts in alongside nested values. Replace the whole-option-text async search, including its use as a fallback. Keep the existing serial-reason exemption, multiline support, and `exunit-serial-without-reason` finding at the `use` line. No comments, fallbacks, options or unrelated changes.

## Decisions
- Only a literal top-level `async: true` opts a `use ...Case` call in to async, whether the options are bracketed or unbracketed. (decision: D1, round 1) (constraint: Preserve existing serial-reason exemptions, supported multiline options and finding format.) (constraint: No comments, fallbacks, options or changes beyond the requested behavior and its tests.) (evidence: elixir.go; check_test.go; exunit_multiline_test.go; checks/elixir.md) (source: request)
- [all repositories] Reusable modules come before extracting a library. Keep reuse within the repository. (source: request)
- [all repositories] No AGENTS.md or GEMINI.md files. (source: request)
- [all components] Every model call goes through kogen-executor and its subscription sign-ins. No component other than kogen-executor calls provider APIs or reads provider API keys; this change adds no model calls. (source: request)
- [kogen-canon] Canon and kogen_credo catch repeated code within a repository, serial tests without a reason, and hand-written set-up where a generator or framework default exists. This change corrects only Canon's serial test check. (source: request)

## Source comparison
- Addressed: The request's historical `go test -v . -run TestWakeRepro` on `0eede00` reported an empty result for the unlisted `test/my_test.exs` reproducer. The exact file content is used in “Unbracketed nested list does not opt in to async”; the CLI must report the rule at line 2 rather than exiting 0. The sibling map scenario uses the requested map, and the unbracketed top-level scenario uses the requested positive example. Both negative inputs gave zero findings on the unchanged CLI in Shape.
- Addressed: The two bracketed scenarios pin rejection of a nested key and acceptance of a top-level key. The existing Go checks pin the unchanged literal-only, multiline and listed behavior. The Tests section requires focused Go regression coverage and passing `go test ./...` and `make check`.
- Superseded: The whole-text match in `elixir.go` allowed nested options to satisfy the check. No fallback to that behavior remains. Omitted by request: comments, settings, options or work outside the stated correction. The existing gate and protected configuration stay unchanged (evidence: .kogen/project.yaml; README.md; Makefile; scripts/check.sh).

## Tests
- Nested `async: true` in an unbracketed list or map does not suppress the finding, but a literal top-level `async: true` alongside a nested list does: add table cases calling `checkExUnit` with `listed=false` in `TestExUnitAsyncMustBeTrue` in `check_test.go` (regression)
- Bracketed and multiline options, literal matching, and a listed file's exemption remain supported: `TestExUnitAsyncMustBeTrue` and `TestExUnitMultilineBracketedAsync` (existing)
- Both option forms distinguish nested and top-level `async: true`: `acceptance.feature` runs the built `kogen-canon check <repo-dir>` on a temporary fixture with `mix.exs`, `test/my_test.exs` and no exemptions, and checks status, exact stdout and empty stderr (scenario)
- Go regressions and the existing project gates pass: `go test ./...` and `make check` (existing)

## Feasibility
- Local acceptance uses the configured Node/Cucumber runner and the Go toolchain from `go.mod` (evidence: .kogen/project.yaml; go.mod). Shape observed both unbracketed negative fixtures exiting 0 before the fix; the preserved bracketed serial fixture exited 1 with the specified finding. `go test ./...` and `make check` passed on the baseline and on the scratch correct overlay.
- The observer controls use the real binary and the unchanged bracketed-case expectation. The good fixture has only nested async; the bad copy changes it to a true top-level async option, so setup and command execution pass but the finding assertion fails independently of the unbracketed bug.
- evidence: {"id":"cli-observer","kind":"observer","inputs":[".kogen/intents/canon-exunit-nested-async-option/acceptance.feature"],"observers":["features/steps/canon-exunit-nested-async-option__check.js"],"checks":[{"name":"good","command":"rc=0; output=$(NODE_PATH=\"$KOGEN_CUCUMBER\" \"$KOGEN_NODE\" \"$KOGEN_CUCUMBER/@cucumber/cucumber/bin/cucumber.js\" --strict --require 'features/steps/canon-exunit-nested-async-option__check.js' --name '^Bracketed nested async stays serial$' --format progress '.kogen/intents/canon-exunit-nested-async-option/acceptance.feature' 2>&1) || rc=$?; printf '%s\\n' \"$output\" | awk '/^1 scenario |^3 steps /'; exit \"$rc\"","exit":0,"output":"1 scenario (1 passed)\n3 steps (3 passed)\n"},{"name":"bad","command":"d=$(mktemp -d) || exit; trap 'rm -rf \"$d\"' EXIT; sed 's/\\[foo: \\[async: true, bar: 1\\]\\]/[async: true, foo: [bar: 1]]/' '.kogen/intents/canon-exunit-nested-async-option/acceptance.feature' > \"$d/bad.feature\" || exit; rc=0; output=$(NODE_PATH=\"$KOGEN_CUCUMBER\" \"$KOGEN_NODE\" \"$KOGEN_CUCUMBER/@cucumber/cucumber/bin/cucumber.js\" --strict --require 'features/steps/canon-exunit-nested-async-option__check.js' --name '^Bracketed nested async stays serial$' --format progress \"$d/bad.feature\" 2>&1) || rc=$?; printf '%s\\n' \"$output\" | awk '/^1 scenario |^3 steps /'; exit \"$rc\"","exit":1,"output":"1 scenario (1 failed)\n3 steps (2 passed, 1 failed)\n"}]}
