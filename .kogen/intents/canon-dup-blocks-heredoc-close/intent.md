# Close Elixir heredocs only at valid delimiters

Slug: canon-dup-blocks-heredoc-close
Model: not applicable — heredoc state is local to one normalization call; exact output across closing lines observes the transition directly.
Acceptance:
- .kogen/intents/canon-dup-blocks-heredoc-close/acceptance.feature
- features/steps/canon-dup-blocks-heredoc-close__check.js
- features/steps/canon-dup-blocks-heredoc-close__driver/normalize.go.txt
- features/steps/canon-dup-blocks-heredoc-close__driver/observer.cjs

Fix premature heredoc closure in the Elixir duplicate-block normalizer. Preserve body text, including hashes, through the true closing line; strip actual comments after that line. Replace the prefix-only closing behavior, not heredoc opening or duplicate matching. No comments, no fallbacks, no options, nothing beyond the requested outcomes.

## Decisions
- In `normalizedLines(source, false)`, an active Elixir heredoc closes only when the line, ignoring leading whitespace, starts with its matching `"""` or `'''` delimiter and the suffix is empty, whitespace only, or whitespace followed by a `#` comment. Any other suffix leaves the whole line in the body and keeps the heredoc open. (decision: D1, round 1) (evidence: duplicate_blocks.go; duplicate_blocks_test.go) (source: request)
- Preserve body hashes and subsequent hash-led body lines as literal text under the existing whitespace normalization, with original one-based line numbers in ordered `blockLine` results. A valid closer contributes its delimiter, not its trailing comment; later standalone and trailing comments are stripped as usual. Preserve the existing Go and non-heredoc normalization and the `kogen-canon check <repo-dir>` finding format, count and exit behavior. (decision: D2, round 1) (evidence: duplicate_blocks.go; duplicate_blocks_test.go; check.go; main.go) (source: request)
- No comments, no fallbacks, no options, nothing beyond the outcomes above. Reusable modules inside a codebase come before extracting a library. No `AGENTS.md` or `GEMINI.md` files. Every Kogen component model call goes through `kogen-executor` and its subscription sign-ins; no other component calls a provider API or reads a provider API key. Canon and `kogen_credo` catch repeated code in one repository, serial tests without a reason, and hand-written set-up where a generator or framework default exists. This fix changes only canon's Elixir heredoc closure and its tests. (source: request)

## Source comparison
- Addressed: Request 1–3 map to D1–D2 and the normalization scenarios. The reported double-quoted source from `TestWakeRepro` on `0eede00` is a verbatim input in acceptance, with the two body hashes and line numbers preserved. The outline covers both delimiters, including a hash without separating whitespace and whitespace followed by non-comment text; it verifies bare and commented closes and the return to comment stripping. The whitespace-only close has a separate fixture.
- Superseded: the `double sigil` case of `TestDuplicateNormalizationHeredocs` (`duplicate_blocks_test.go`) currently expects a delimiter followed by an expression to close. That conflicts with Request 1; keep the useful sigil and comment coverage by retaining that line as body text and exercising a later valid closer, not by allowing a legacy suffix. The existing valid `single sigil` case stays valid.
- Addressed: Request 4 is covered by the permanent normalization regressions below; the CLI scenario shows how the reported data loss prevented a real `duplicate-code-block` finding. The repro command is historical evidence, not a required test name.
- Addressed: the Request's owner decisions and exclusions are above. Omitted by scope: parser changes beyond this closing rule, changes to other checks or documentation, and new configuration. README's `make check` and `.kogen/project.yaml` checks remain in force. `duplicate_blocks.go` and `duplicate_blocks_test.go` are outside the protected Intent, acceptance and configuration paths.

## Tests
- Delimiter plus non-closing text retains the hashes on that line and subsequent body lines: add table-driven regressions to `TestDuplicateNormalizationHeredocs` in `duplicate_blocks_test.go` for both delimiters, including the reported reproducer, comparing exact text and original line numbers (regression)
- Bare, whitespace-only and whitespace-separated commented closers restore ordinary comment stripping: cover the closing variants in `TestDuplicateNormalizationHeredocs` and update its double-sigil case to use a genuine closer after the body line that resembles one (unit)
- Retained heredoc lines count toward a repeated block: run `kogen-canon check <repo-dir>` on two copies of the reproducer and observe the exact finding, summary and exit code (scenario)
- Unchanged normalization and matching: retain `TestDuplicateNormalization`, `TestDuplicateNormalizationRawSigils`, `TestDuplicateBlocks` and `TestDuplicateBlocksAfterElixirLiterals`; `go test ./...` passes (existing)

## Feasibility
- On the unchanged tree, `go test ./...` and `make check` passed with Go 1.27.2 (probe: exit 0). The Node v24.21.0 and Cucumber 13.3.0 binaries are supplied by the configured runner. Acceptance starts at the repository root and uses only local files: a temporary Go build overlay calls the existing normalizer with source on stdin and prints one numbered line per result; the ordinary binary reads a temporary Mix fixture without executing Elixir or Mix. No named Build test, network service or Git history is required.
- Final observer bytes ran on the unchanged tree. The six-line control produced the exact normalized output and one real finding; the five-line control produced the shorter output and no finding, and both real observations were rejected against the six-line expectation (good exit 0, bad exit 23).
- evidence: {"id":"heredoc-observers","kind":"observer","inputs":["duplicate_blocks.go","main.go","features/steps/canon-dup-blocks-heredoc-close__driver/observer.cjs"],"observers":["features/steps/canon-dup-blocks-heredoc-close__check.js","features/steps/canon-dup-blocks-heredoc-close__driver/normalize.go.txt"],"checks":[{"name":"good","command":"NODE_PATH=\"$KOGEN_CUCUMBER\" \"$KOGEN_NODE\" features/steps/canon-dup-blocks-heredoc-close__driver/observer.cjs good","exit":0,"output":"Both observers accepted their known-good output.\n"},{"name":"bad","command":"NODE_PATH=\"$KOGEN_CUCUMBER\" \"$KOGEN_NODE\" features/steps/canon-dup-blocks-heredoc-close__driver/observer.cjs bad","exit":23,"output":"Both observers rejected their known-bad output.\n"}]}
