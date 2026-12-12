# Index repeated code block detection

Slug: canon-index-duplicate-blocks
Model: not applicable — the change replaces how a single stateless scan finds block pairs; it has no persistent state or interacting rules
Acceptance:
- .kogen/intents/canon-index-duplicate-blocks/acceptance.feature
- features/steps/canon-index-duplicate-blocks__check.js

`duplicateBlocks` in `duplicate_blocks.go` finds possible block pairs through an index keyed by the exact six consecutive normalized lines, instead of comparing every normalized line with every other possible start, so the `duplicate-code-block` check no longer exhausts the Studio lane scan timeout. Possible pairs include earlier starts in the same file. Pairs are extended and suppressed as before. All findings, their order, original line numbers, non-overlap, ignored paths (`vendor`, `generated`) and normalization stay exactly as they are. The exhaustive algorithm is kept only in test code, where regression tests compare its ordered results with the indexed ones. The code carries no comments, no fallbacks, no options and nothing beyond this.

## Decisions
- `duplicateBlocks` finds possible pairs through an index from the exact six consecutive normalized lines to their positions across all files, including earlier starts in the same file; each candidate pair is then extended and suppressed with the unchanged rules of the exhaustive algorithm. (constraint: no comments, fallbacks or options in the code) (constraint: only duplicate_blocks.go and its tests change in production) (evidence: duplicate_blocks.go; duplicate_blocks_test.go; check.go) (source: request)
- All findings and their order, original line numbers, non-overlap, ignored paths and normalization are preserved: the same set of findings, one per maximal run and pair of places, sorted by first path, first line, second path, second line. (constraint: same findings in the same order as the exhaustive algorithm) (evidence: duplicate_blocks.go; duplicate_blocks_test.go) (source: request)
- Regression tests in `duplicate_blocks_test.go` compare the ordered results of `duplicateBlocks` with a test-only copy of the old exhaustive algorithm on repeated runs, cross-file duplicates, overlapping blocks, comments and shorter fragments; the exhaustive implementation lives only in the test file and no production code calls it. (constraint: exhaustive implementation test-only) (evidence: duplicate_blocks_test.go) (source: request)
- The acceptance step file, not the feature text, scans a repository of two large generated files under a fixed time limit that the exhaustive scan exceeds, so the check command observed through the real entry point must finish. Size and limit are constants of the step file, not product behavior. (evidence: duplicate_blocks.go; .kogen/project.yaml) (assumption: the generated size and the time limit in the step file are shaper choices that separate the two scans on the acceptance machine) (source: request)
- Owner decisions held: reusable modules come before extracting a library, and canon catches repeated code inside one repository; this change keeps that check working and faster, it adds no rule. (decision: D5, round 1) (evidence: duplicate_blocks.go) (source: request)
- duplicateBlocks finds possible pairs through an index keyed by six consecutive normalized lines across all files including earlier starts in the same file, then extends and suppresses with the unchanged exhaustive rules. (decision: D1, round 1) (constraint: no comments, fallbacks or options) (constraint: same findings in same order) (evidence: duplicate_blocks.go; duplicate_blocks_test.go; check.go) (assumption: Scratch copy outside checkout: correct overlay passed all 5 scenarios, unchanged tree failed the large-file scenario (about 17 s vs 0.7 s), each of 7 wrong overlays failed; not retained Kogen evidence.) (source: request)
- Regression tests in duplicate_blocks_test.go compare ordered results against a test-only exhaustive implementation. (decision: D2, round 1) (constraint: exhaustive implementation test-only) (evidence: duplicate_blocks_test.go) (assumption: The Build writes these tests; acceptance does not depend on their names.) (source: request)
- Speed is observed through two 50000-line files scanned within 8 seconds. (decision: D3, round 1) (evidence: duplicate_blocks.go; .kogen/project.yaml) (assumption: The bound and size are shaper choices that must separate the scans on the acceptance machine.) (source: request)
- The acceptance step file holds the generated size and time limit as constants; the feature text states no numbers. (decision: D4, round 1) (evidence: duplicate_blocks.go; .kogen/project.yaml) (assumption: Size and limit are shaper choices that must separate the scans on the acceptance machine.) (source: request)

## Source comparison
- Addressed: index keyed by six consecutive normalized lines, including earlier starts in the same file, with extension and suppression as before (D1).
- Addressed: findings, order, original line numbers, non-overlap, ignored paths and normalization preserved (D2); acceptance scenarios list exact ordered findings for repeated runs, overlapping blocks, a short repeating pattern, cross-file duplicates with comments and spacing, vendor files and a five-line fragment.
- Addressed: regression tests against a test-only exhaustive implementation (D3).
- Addressed: the Studio scan timeout problem, through a large-repository scenario (D4).
- Omitted: comments, fallbacks, options and anything beyond the outcomes above, as the request states. `.kogen/project.yaml` is not edited.

## Tests
- Indexed results equal the exhaustive results for repeated runs, cross-file duplicates, overlapping blocks, comments and shorter fragments, in order: add regression tests in `duplicate_blocks_test.go` with a test-only exhaustive implementation (regression)
- Findings, order and line numbers stay the same through the real check command, and the scan of large files completes: executable scenarios in acceptance.feature (scenario)
- Normalization and ignored paths stay as they are: `TestDuplicateBlocks`, `TestDuplicateNormalization` and `TestDuplicateScanIncludesGitAndDeps` in `duplicate_blocks_test.go` (existing)

## Feasibility
- none
