# Reuse one source mask in Elixir checks

Slug: canon-reuse-elixir-source-mask
Model: not applicable — the change moves a pure computation out of a loop; it has no persistent state or interacting rules
Acceptance:
- .kogen/intents/canon-reuse-elixir-source-mask/acceptance.feature
- features/steps/canon-reuse-elixir-source-mask__check.js

In `elixir_extra.go`, the functions `dbHelpers`, `checkPerTestDB` and `checkSwallowed` each compute `codeOnly` on the same source again for every matching declaration. Each of the three computes `codeOnly` once for an input source, outside its declaration loop, and reuses the masked bytes for every offset check of that source. For `dbHelpers` the input source is each file of its map, so it masks once per file. The original source stays the text used for matching, slicing and diagnostics; the masked copy serves only the offset checks that decide whether a declaration is real code. The rule names, findings, locations and order of `kogen-canon check` stay as they are, and nothing else in the program changes. There is no shared cache across files or runs, no comments, no fallbacks and no options.

## Decisions
- Each of `dbHelpers`, `checkPerTestDB` and `checkSwallowed` calls `codeOnly` exactly once per input source, before its declaration loop, and every offset check of that function reads the masked bytes from that one call. (decision: D1, round 1) (constraint: matching, slicing and diagnostics keep using the original source) (constraint: no comments, fallbacks or options in the code) (evidence: elixir_extra.go; check.go; elixir_extra_test.go) (assumption: scratch runs outside the checkout showed the correct overlay passing both scenarios, the unchanged tree failing at the structural steps, and each of five wrong overlays failing at its named step; these runs are not retained Kogen evidence) (source: request)
- Rule names, findings, locations and order of `kogen-canon check` are unchanged. The fixtures in acceptance.feature pass byte for byte the same findings on the unchanged tree, so the behavior scenarios guard the change and the structural steps carry the red. (decision: D2, round 1) (constraint: existing rule names per-test-db and swallowed-errors keep their reasons and sort order) (evidence: elixir_extra.go; check.go; elixir_extra_test.go) (source: request)
- No shared cache across files or runs: the masked copy is a local variable of each call and nothing is kept at package level. (decision: D3, round 1) (constraint: no package-level storage of masked sources) (evidence: elixir_extra.go) (source: request)
- Only the three named functions change. `enclosingModule`, `checkHomeConfig` and every other caller of `codeOnly` stay as they are because the request names only those three. (decision: D4, round 1) (evidence: elixir_extra.go) (source: request)
- Reuse stays inside the codebase as a plain local value rather than a new library or cache, following the owner decision that reusable modules come before extracting a library and that canon catches repeated code. (decision: D5, round 1) (evidence: README.md; elixir_extra.go) (source: request)
- The acceptance checks the reuse by reading `elixir_extra.go`: in each named function, `codeOnly(` appears exactly once, before the declaration loop, and the offset check remains. Elapsed time and the output cannot show the reuse, because other scans in the program grow with file size on their own and the output of the old and new code is identical. (decision: D6, round 1) (evidence: elixir_extra.go; check.go) (assumption: the user confirms that a source-reading step is acceptable proof of the reuse; a timing step was tried on the unchanged tree and on the corrected tree in a scratch copy and both stayed slow on large files because other scans in the program also grow with file size) (source: request)

## Source comparison
- Addressed: compute `codeOnly` once per input source outside the declaration loop in `dbHelpers`, `checkPerTestDB` and `checkSwallowed`, reusing its masked bytes for every offset check and keeping the original source for matching and diagnostics.
- Addressed: existing rule names, findings, locations and order stay intact, shown by fixtures that pass through the real `kogen-canon check` command with exact ordered line lists.
- Addressed: Elixir fixtures mixing real declarations with quoted fake declarations, comments, multiline strings and multibyte text, confirming the real violations at the right lines and the hidden examples absent.
- Omitted: a shared cache across files or runs, comments, fallbacks, options, and any change to `enclosingModule`, `checkHomeConfig` or the rest of the program.
- Held: owner decisions on reusable modules before libraries and on canon catching repeated code; this change removes repeated work and adds no check or rule.

## Tests
- Reuse of one mask per source in the three functions: the step that reads `elixir_extra.go` in acceptance.feature (scenario)
- Real per-test-database violations at the right lines, hidden test and helper declarations in comments, quoted strings, multiline strings and beside multibyte text not reported: fixture scenario in acceptance.feature through `kogen-canon check` (scenario)
- Real swallowed-error clauses at the right lines, hidden declarations not reported: fixture scenario in acceptance.feature through `kogen-canon check` (scenario)
- Kept behavior of the three functions: `TestDatabaseCreation`, `TestSwallowedErrors` and the other cases of `elixir_extra_test.go` pass unchanged (existing)
- none: the change moves a computation out of a loop and does not touch a data store or external service; the scenarios assert that the masking happens once per source, so its work does not grow with the number of declarations.

## Feasibility
- none
