# Add ID4 for finding controls by identifier

Slug: ios-driver-finds-controls-by-identifier
Model: not applicable — the change adds an iOS acceptance-driver rule line and updates index and source metadata; there is no state machine or interacting state
Acceptance:
- .kogen/intents/ios-driver-finds-controls-by-identifier/acceptance.feature
- features/steps/ios-driver-finds-controls-by-identifier__rules.js

In `rules/ios/acceptance-driver.md`, add one rule line `ID4` (the next unused `ID` id after `ID3`) stating that an acceptance driver finds every control it taps, types into or reads by its `accessibilityIdentifier`, never by its label or visible text (such as a buttons query subscripted with the text: `app.buttons["Retry"]`), compares a label only as a value after the element was found by identifier, and that the app side gives every control a driver uses a stable identifier that does not contain the visible text so a label can change without replacing the driver files of earlier Intents. Do not repeat `ID1`, which covers reading the screen. Keep `ID1`, `ID2` and `ID3` word for word. Deliver `ID4` to stack `ios` in the `build` and `review` phases (as a `Breach:` line in `review`) through the existing `kogen-canon rules` embedding and routing, while a repository with only `go.mod` prints neither. Add no coded check and leave all other rules, recipes, routing and checks unchanged. In `INDEX.tsv`, add the keywords `button`, `label`, `tap` to the row of `rules/ios/acceptance-driver.md` and update its byte count to equal its new file size (keeping stack `ios`, globs `**/*UITests*/**,*.swift` and kind `rules` unchanged). Add an `ID4` row to `SOURCES.md` following the existing table.

## Decisions
- Add rule ID4 after ID3 in rules/ios/acceptance-driver.md stating that a driver finds every control it taps, types into or reads by its accessibilityIdentifier, never by its label or visible text such as app.buttons["Retry"], compares a label only as a value after finding the element by identifier, and that the app side gives every control a driver uses a stable identifier that does not contain the visible text. (decision: D1, round 1) (constraint: keep ID1, ID2 and ID3 word for word) (constraint: do not repeat ID1) (constraint: rule line contains app.buttons["Retry"] and accessibilityIdentifier) (evidence: rules/ios/acceptance-driver.md) (source: request)
- Deliver ID4 to stack ios in build and review phases using the existing kogen-canon rules embedding and routing without modifying Go code, routing, checks, or other rules and recipes. (decision: D2, round 1) (constraint: no coded check is added) (constraint: other stacks print exactly what they print today) (constraint: other rules, recipes, routing and checks keep their text) (evidence: rules.go; rules_test.go; INDEX.tsv) (source: request)
- Update the INDEX.tsv row of rules/ios/acceptance-driver.md with keywords button, label, tap and the new exact file byte count while keeping stack, globs and kind unchanged, and add an ID4 row to SOURCES.md following the existing table. (decision: D3, round 1) (constraint: INDEX.tsv byte count equals the file size) (constraint: existing SOURCES.md rows stay) (evidence: INDEX.tsv; SOURCES.md; Makefile; scripts/check.sh) (source: request)

## Source comparison
- Addressed: Acceptance 1 and 2 (`rules/ios/acceptance-driver.md` defines `ID4` after `ID3`, contains `app.buttons["Retry"]` and `accessibilityIdentifier`, states that a driver finds every control it taps, types into or reads by identifier, never by label or visible text, compares a label only as a value after finding the element by identifier, and gives every control a driver uses a stable identifier without visible text, without repeating `ID1`); scenario "ID4 in rules/ios/acceptance-driver.md requires finding controls by identifier".
- Addressed: Acceptance 3 (built `kogen-canon rules` on a `project.yml` fixture with `targets:` prints the `ID4` rule containing `app.buttons["Retry"]` in phase `build` and as a `Breach:` line in phase `review`, while a `go.mod`-only fixture prints neither); scenario "kogen-canon rules delivers ID4 to iOS projects only in build and review".
- Addressed: Acceptance 4 (`ID1`, `ID2` and `ID3` preserved word for word, `INDEX.tsv` row updated with keywords `button`, `label`, `tap` and exact file byte count, `SOURCES.md` row for `ID4`, and `make check` via configured checks); scenarios 1 and 3 and existing Go checks.
- Addressed: Scenario state in `features/steps/ios-driver-finds-controls-by-identifier__rules.js` lives under World keys prefixed with `ios-driver-finds-controls-by-identifier`.
- Omitted by scope: the motivating incident count of seven earlier Intents is problem context rather than a required literal in the rule text.

## Tests
- Rule ID4 in `rules/ios/acceptance-driver.md` requiring controls to be found by `accessibilityIdentifier`, forbidding finding by label or visible text such as `app.buttons["Retry"]`, restricting labels to value comparison after finding by identifier, and requiring stable non-text identifiers while keeping `ID1` to `ID3` word for word: scenario "ID4 in rules/ios/acceptance-driver.md requires finding controls by identifier" (scenario)
- Delivery of ID4 in `build` and as `Breach: ID4.` in `review` on a `project.yml` fixture with `targets:` and omission on a `go.mod`-only fixture via the built `kogen-canon` binary: scenario "kogen-canon rules delivers ID4 to iOS projects only in build and review" (scenario)
- Exact `INDEX.tsv` byte count, added keywords `button`, `label`, `tap` with unchanged routing columns, and `SOURCES.md` row for `ID4` preserving `ID1` to `ID3`: scenario "INDEX.tsv metadata and SOURCES.md row match the updated file" (regression)
- Existing Go formatting, build, vet and test suite (`make check`): configured checks `format`, `compile`, `vet` and `go-test` (existing)

## Feasibility
- none
