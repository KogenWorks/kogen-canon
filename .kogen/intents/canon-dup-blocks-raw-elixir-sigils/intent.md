# Close raw Elixir sigils after backslashes

Slug: canon-dup-blocks-raw-elixir-sigils
Model: not applicable — one local normalization pass has no independent lifecycle; exact output scenarios exercise the delimiter and comment interaction directly.
Acceptance:
- .kogen/intents/canon-dup-blocks-raw-elixir-sigils/acceptance.feature
- features/steps/canon-dup-blocks-raw-elixir-sigils__check.js
- features/steps/canon-dup-blocks-raw-elixir-sigils__driver/normalize.go.txt
- features/steps/canon-dup-blocks-raw-elixir-sigils__driver/observer.cjs

Fix Elixir normalization for duplicate scanning. In `normalizedLines(source, false)`, a literal backslash immediately before the closing delimiter of a raw uppercase sigil no longer escapes that delimiter. The literal is retained, and comments after the closed sigil are stripped. Lowercase sigils retain escaped delimiters and continue to close at the unescaped delimiter. `duplicateBlocks` reports duplicate Elixir code after these raw sigils. No comments, no fallbacks, no options, and nothing beyond the requested outcomes.

## Decisions
- `normalizedLines(source, false)` returns ordered `blockLine` values with normalized text and original one-based line numbers. Uppercase sigils recognized by the existing non-heredoc sigil path close at their delimiter even after a literal backslash, so a following `#` comment is stripped rather than retained. Lowercase sigils continue to escape their delimiter; other literal handling and Go normalization are unchanged. (evidence: duplicate_blocks.go; duplicate_blocks_test.go) (source: request)
- `duplicateBlocks(root)` continues to return ordered findings or a scan error. The existing `kogen-canon check <repo-dir>` route must report matching Elixir blocks after raw sigils at the blocks' original file and line locations, with the existing finding and count format and exit 1 for findings, 0 for none, and 2 for usage or scan errors. Preserve the existing matching and reporting rules. (evidence: duplicate_blocks.go; check.go; main.go) (source: request)
- No comments, no fallbacks, no options, nothing beyond the outcomes above. Every model call in every Kogen component goes through kogen-executor and its subscription sign-ins; no other component calls a model provider's API or reads a provider API key. Reusable modules inside a codebase come before extracting a library. No AGENTS.md or GEMINI.md files. No hard limits on time, size or tries anywhere in Kogen; only soft targets. Canon and kogen_credo must catch repeated code inside one repository, serial tests without a reason, and hand-written set-up where a generator or framework default exists. This fix changes only canon's duplicate normalization behavior; it adds no model calls, libraries, instruction files or limits. (source: request)

## Source comparison
- Addressed: Request 1 and 2 map to the first Decision and the raw-sigil outline: exact `~S"path\"`, `~R/dir\/` and `~C'a\'` inputs, including the reported `# comment here` and `y = 1`, with exact retained text and original line numbers. The observed comment leakage is the behavior replaced; `TestReproCanonBugs` is a historical repro command, not a prerequisite.
- Addressed: Request 3 maps to the mixed-sigil scenario and first Decision. The exact `~s"a\"b"` counterexample is exercised; a hash between the escaped and unescaped delimiters exposes premature closure, and a later lowercase sigil checks that raw handling does not leak.
- Addressed: Request 4 maps to the duplicate-scan scenario and second Decision. The six repeated code lines have different trailing comments, so a real finding depends on recognizing the raw closer and normalizing the following code.
- Addressed: the Request's owner decisions and exclusions carry into the third Decision. Omitted by scope: parser changes beyond the requested normalization behavior, changes to other checks, comments, fallbacks and options. README's `make check`, the configured project checks and the protection contract stay in force; production source and its permanent tests are outside the protected acceptance paths.

## Tests
- Raw close at the literal backslash and removal of the following comment without losing line locations: add table-driven exact-output regression coverage for the reported double-quote, slash and apostrophe cases in `duplicate_blocks_test.go` (regression)
- Lowercase escape preservation through the unescaped closer: include a lowercase case that distinguishes a hash inside the sigil from a real comment in `duplicate_blocks_test.go` (unit)
- Duplicate code after a raw sigil: run the real `kogen-canon check` against the local Mix fixture and compare the complete output and exit status in `acceptance.feature` (scenario)
- Existing normalization and duplicate detection: retain `TestDuplicateNormalization`, `TestDuplicateNormalizationHeredocs`, `TestDuplicateBlocks` and `TestDuplicateBlocksAfterElixirLiterals` (existing)

## Feasibility
- Acceptance uses the installed Go 1.27.2 module toolchain and the configured Node/Cucumber runner without Mix execution or network services. The driver adds its already-written named test through a temporary Go overlay, uses `normalizedLines` from the real package, and separately builds and runs the CLI against isolated fixture files.
- The scratch repro ran the named overlay test successfully and showed the retained comment at line 2. A real `check` against the raw-sigil fixture exited 0 with `duplicate-code-block: 0` on the unchanged code. A focused runner probe observed all three Gherkin table values with one backslash and reached the corresponding failed assertions; its diagnostic display pipeline was cut off and is not full-suite evidence.
- evidence: {"id":"raw-sigil-observers","kind":"observer","inputs":["duplicate_blocks.go","main.go","features/steps/canon-dup-blocks-raw-elixir-sigils__driver/observer.cjs"],"observers":["features/steps/canon-dup-blocks-raw-elixir-sigils__check.js","features/steps/canon-dup-blocks-raw-elixir-sigils__driver/normalize.go.txt"],"checks":[{"name":"good","command":"NODE_PATH=\"$KOGEN_CUCUMBER\" \"$KOGEN_NODE\" features/steps/canon-dup-blocks-raw-elixir-sigils__driver/observer.cjs good","exit":0,"output":"Both observers accepted their known-good output.\n"},{"name":"bad","command":"NODE_PATH=\"$KOGEN_CUCUMBER\" \"$KOGEN_NODE\" features/steps/canon-dup-blocks-raw-elixir-sigils__driver/observer.cjs bad","exit":23,"output":"Both observers rejected their known-bad output.\n"}]}
