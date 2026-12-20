# Add iOS XCUITest acceptance driver rules

Slug: ios-driver-reads-screen-from-one-snapshot
Model: not applicable — the change adds iOS XCUITest acceptance driver rule prose, INDEX.tsv metadata and SOURCES.md rows with no state machine or interacting state
Acceptance:
- .kogen/intents/ios-driver-reads-screen-from-one-snapshot/acceptance.feature
- features/steps/ios-driver-reads-screen-from-one-snapshot__rules.js

Reuse the existing `ios` stack detection in `rules.go` (regular `project.yml` with a line starting with `targets:`, or regular `project.pbxproj`) and `stackOrder`.

Add `rules/ios/acceptance-driver.md` for stack `ios` with rule lines (`- <ID>. ...`) using a new uppercase two-letter id prefix not used by any existing rule file in `rules/`. The rule lines state:
- An XCUITest acceptance driver reads the screen from one snapshot (`snapshot()` on the app or on one element, then walk the copy), or asks for the one element it needs by its `accessibilityIdentifier`.
- It never walks a live element query one element at a time, for example with `allElementsBoundByIndex` over all static texts, while something on screen can disappear (a notice, a spinner, a toast); the failure text to recognise is `Failed to get matching snapshot`.
- The driver reports every value it has read in one pass at the end, so a late failure cannot leave the step without values; the app side gives each value that matters a stable identifier.

Register `rules/ios/acceptance-driver.md` in `INDEX.tsv` with stack `ios`, globs `**/*UITests*/**,*.swift`, keywords such as `XCUITest`, `snapshot`, `allElementsBoundByIndex`, `identifier`, `acceptance driver`, `simulator`, exact file byte count and kind `rules`, so `kogen-canon rules` hands the rules to stack `ios` in `build` and `review` (as `Breach:` lines) while other stacks print exactly what they print today. Add a `SOURCES.md` table row for each new rule id following the existing `| id | source |` table. Keep all other rules (including `rules/ios/xcodegen.md`), recipes, routing and checks unchanged, and exclude `rules/ios/acceptance-driver.md` from the unrelated-document SHA-256 snapshot in earlier Intent `correct-sandbox-advisory-lock-guidance` while keeping every other assertion unchanged.

## Decisions
- Add rules/ios/acceptance-driver.md with rule lines using a new uppercase two-letter id prefix not used by any existing rule file, stating that an XCUITest acceptance driver reads the screen from one snapshot (snapshot() on the app or on one element, then walk the copy) or asks for the one element it needs by its accessibilityIdentifier, never walks a live element query one element at a time (for example with allElementsBoundByIndex over all static texts) while something on screen can disappear (a notice, a spinner, a toast) recognising Failed to get matching snapshot, and reports every value it has read in one pass at the end so a late failure cannot leave the step without values while the app side gives each value that matters a stable identifier. (decision: D1, round 1) (constraint: keep all other rules, recipes, routing and checks unchanged) (constraint: use a new uppercase two-letter rule id prefix not used by any existing rule file) (evidence: rules/ios/xcodegen.md; INDEX.tsv; SOURCES.md) (source: request)
- Reuse the existing ios stack detection in rules.go (regular project.yml with a line starting with targets:, or regular project.pbxproj) and stackOrder, register rules/ios/acceptance-driver.md in INDEX.tsv with stack ios, globs **/*UITests*/**,*.swift, relevant keywords, kind rules and exact file byte count so kogen-canon rules hands the rules to stack ios in build and review (as Breach: lines), and add a SOURCES.md table row for each new rule id. (decision: D2, round 1) (constraint: INDEX.tsv byte size equals the exact byte size of rules/ios/acceptance-driver.md) (constraint: other stacks print exactly what they print today) (constraint: rules/ios/xcodegen.md is unchanged) (constraint: make check passes) (evidence: rules.go; rules_test.go; INDEX.tsv; SOURCES.md; Makefile; scripts/check.sh) (source: request)
- Exclude rules/ios/acceptance-driver.md from the unrelated-document SHA-256 snapshot in earlier Intent correct-sandbox-advisory-lock-guidance while keeping every other assertion unchanged. (decision: D3, round 1) (constraint: keep every other assertion and snapshot digest of correct-sandbox-advisory-lock-guidance unchanged) (evidence: features/steps/correct-sandbox-advisory-lock-guidance__steps.js) (source: request)

## Source comparison
- Addressed: Acceptance 1 and 2 (`rules/ios/acceptance-driver.md` exists with rule lines using a new two-letter id prefix, contains `allElementsBoundByIndex`, `accessibilityIdentifier`, `snapshot()` and `Failed to get matching snapshot`, and states the one-snapshot or identifier rule, the no-live-query-walk rule while elements can disappear, and the end-of-pass reporting with stable app identifiers rule); scenario "Rule file defines iOS XCUITest acceptance driver rules with a new two-letter prefix".
- Addressed: Acceptance 3 (built `kogen-canon rules` on a `project.yml` fixture with `targets:` prints the rule containing `allElementsBoundByIndex` in `build` and as a `Breach:` line in `review`, while a `go.mod`-only fixture prints neither); scenario "kogen-canon rules hands the acceptance driver rules to stack ios in build and review only".
- Addressed: Acceptance 4 (`INDEX.tsv` row for `rules/ios/acceptance-driver.md` states stack `ios`, globs `**/*UITests*/**,*.swift`, kind `rules` and exact file byte size, `SOURCES.md` has a row for every new rule id, `rules/ios/xcodegen.md` is unchanged, and `make check` passes via configured checks); scenario "INDEX.tsv, SOURCES.md and existing iOS rules are consistent".
- Addressed: Earlier Intent `correct-sandbox-advisory-lock-guidance` excludes `rules/ios/acceptance-driver.md` from its unrelated-document SHA-256 snapshot while keeping all other rules, recipes, routing and checks unchanged.
- Addressed: Scenario state in `features/steps/ios-driver-reads-screen-from-one-snapshot__rules.js` is stored under keys prefixed with `ios-driver-reads-screen-from-one-snapshot`.
- Omitted by scope: the incident narrative (31 static texts, 3-second notice, index 30) is motivating problem context rather than a required rule literal.

## Tests
- Rule file `rules/ios/acceptance-driver.md` defines the XCUITest snapshot, identifier, live-query and end-of-pass reporting rules using a new two-letter id prefix: scenario "Rule file defines iOS XCUITest acceptance driver rules with a new two-letter prefix" (scenario)
- Built `kogen-canon rules` routes `rules/ios/acceptance-driver.md` to stack `ios` (`project.yml` with `targets:`) in `build` and `review` (as `Breach:` lines) and omits it for `go.mod`: scenario "kogen-canon rules hands the acceptance driver rules to stack ios in build and review only" (scenario)
- `INDEX.tsv` row metadata and exact byte size, `SOURCES.md` rows for every new rule id, and unchanged `rules/ios/xcodegen.md`: scenario "INDEX.tsv, SOURCES.md and existing iOS rules are consistent" (regression)
- Existing Go, Elixir, Phoenix, static-site and iOS checks (`make check`): configured checks `format`, `compile`, `vet` and `go-test` (existing)

## Feasibility
- none
