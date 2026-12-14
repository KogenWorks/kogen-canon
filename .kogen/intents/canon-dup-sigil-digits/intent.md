# Recognize digits in uppercase Elixir sigils

Slug: canon-dup-sigil-digits
Model: not applicable — this is a local normalization rule, with no lifecycle beyond scanning the input.
Acceptance:
- .kogen/intents/canon-dup-sigil-digits/acceptance.feature
- features/steps/canon-dup-sigil-digits__check.js
- features/steps/canon-dup-sigil-digits__driver/result.cjs

Fix false `duplicate-code-block` findings when two Elixir blocks differ only in content after a hash inside an uppercase sigil with digits. Replace the letters-only sigil-name scan in `normalizedLines` with the exact Elixir name grammar below. The checker still detects real duplicate code and keeps its existing CLI contract.

## Decisions
- `normalizedLines(source, false)` recognizes an Elixir sigil name after `~` as exactly one lowercase ASCII letter (`a`-`z`) or an uppercase ASCII letter (`A`-`Z`) followed by zero or more uppercase ASCII letters and digits (`A`-`Z`, `0`-`9`). With the existing delimiters, a name outside that grammar does not open a sigil. Use the same name recognition already supported by the handwritten database check without changing that check's behavior. (evidence: duplicate_blocks.go; handwritten_db.go; handwritten_db_sigil_test.go; rules/any/reuse.md) (source: request)
- In a recognized uppercase sigil, including a name with digits, `#` is preserved as sigil content and backslashes do not escape the closing delimiter. After the delimiter a real `#` comment is stripped. Existing lowercase escape behavior, other literal handling, whitespace normalization, original one-based line numbers and Go behavior stay unchanged. (evidence: duplicate_blocks.go; duplicate_blocks_test.go) (source: request)
- Two Elixir files that differ only after `#` inside `~S2/.../` produce zero `duplicate-code-block` findings. `kogen-canon check <repo-dir>` keeps its per-finding and summary format on stdout and statuses: 0 with no findings, 1 with findings, 2 on usage or scan error. No changes to the duplicate window or reporting rules. (evidence: duplicate_blocks.go; check.go; main.go) (source: request)
- No comments, no fallbacks, no options, nothing beyond the outcomes above. Reusable modules inside a codebase come before extracting a library. No `AGENTS.md` or `GEMINI.md` files. Every model call in every Kogen component goes through kogen-executor and its subscription sign-ins; no other component calls a model provider's API or reads a provider API key. Canon and kogen_credo must catch repeated code inside one repository, serial tests without a reason, and hand-written set-up where a generator or framework default exists. Room principles are for Kogen's own repositories, not for every repository that uses canon. (source: request)

## Source comparison
- Addressed: Wanted 1 maps to the first Decision, the alternating-name and two rejection scenarios, and the exact-output unit cases. Superseded: the old letters-only scan, including its acceptance of multi-letter names containing lowercase letters.
- Addressed: Wanted 2 maps to the second Decision, the first two scenarios, and the raw-sigil unit regression. The raw-close case requires stripping an outside comment after a backslash and closer; the matching block must still be found.
- Addressed: Wanted 3 maps to the third Decision and the first scenario, which keeps the exact `w = ~S2/value # first/` and `w = ~S2/value # second/` inputs. Historical evidence: the request's `go run . check <dir>` on `main` (`1e357c9`) exited 1 with `duplicate-code-block a.ex:2 same block as b.ex:2` and `duplicate-code-block: 1`. Acceptance uses the built binary for the true exit status and expects the requested zero-finding outcome.
- Addressed: Wanted 4 maps to `duplicate_blocks_test.go` coverage in Tests and the configured Go suite. The request's owner decisions and exclusions carry into Decisions. Omitted by scope: behavior changes in other checks or languages, configuration, and any new product surface. No protected implementation edit is required.

## Tests
- Sigil names follow the exact ASCII grammar: extend `TestDuplicateNormalizationRawSigils` in `duplicate_blocks_test.go` with exact normalized text and line numbers for valid uppercase letter/digit sequences and rejected suffixes or initial characters (unit)
- A hash inside a digit sigil is retained, a backslash does not escape its closer, and outside comments are removed: extend `TestDuplicateNormalizationRawSigils` with digit-sigil cases that fail under the old scanner, retaining existing single-letter raw and lowercase escape cases (regression)
- Blocks differing only after an internal hash stay distinct, while differences in outside comments do not hide matches: run the real `check` CLI scenarios in `acceptance.feature` (scenario)
- Handwritten database sigil handling stays unchanged: retain `TestHandwrittenDBAllSigils` and existing escape cases (existing)
- Permanent unit tests pass under `go test ./...`: run the configured `go-test` check along with the other `make check` gates required by the README (existing)

## Feasibility
- Go 1.27.2 and Node v24.21.0 were available with the configured Cucumber runner. The source-built CLI reproduced the exact finding and status 1; the raw-close fixture instead returned status 0 and zero findings on the unchanged tree. Baseline `go test ./...` passed. The isolated fixture uses a `mix.exs` marker and two `.ex` files; no Mix execution or network service is required. The step builds from the checkout root and runs the binary against the temporary fixture root.
- evidence: {"id":"cli-result","kind":"observer","inputs":[".kogen/intents/canon-dup-sigil-digits/acceptance.feature"],"observers":["features/steps/canon-dup-sigil-digits__driver/result.cjs"],"checks":[{"name":"good","command":"\"$KOGEN_NODE\" features/steps/canon-dup-sigil-digits__driver/result.cjs good","exit":0,"output":"Accepted the duplicate report.\n"},{"name":"bad","command":"\"$KOGEN_NODE\" features/steps/canon-dup-sigil-digits__driver/result.cjs bad","exit":23,"output":"Rejected the duplicate report mismatch.\n"}]}
