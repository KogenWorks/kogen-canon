# Add iOS screen-change rules

Slug: canon-ios-screen-change-practice
Model: not applicable — the change edits rule text, index rows and source rows; no state changes
Acceptance:
- .kogen/intents/canon-ios-screen-change-practice/acceptance.feature
- features/steps/canon-ios-screen-change-practice__rules.js

Canon's iOS rules cover drivers, pictures and project settings but not how to make a screen change to a picture, so each builder works it out again: it runs acceptance scenarios to look at a screen, writes its own driver and picks a simulator by name. IT1 also tells a builder to run tests on the simulator while editing even when the build runs them afterwards.

Evidence from the request, lab `halcyon-screen-in-10-min-20261224`: builders told to look at the screen only through one build-and-screenshot command finished their edits on three real phone screens in 90 to 170 seconds. In two other runs a builder added an invisible filler element so a test could find the only entry of a list, and review let it through. A picture that wraps a message greedily differed from the built screen because `Text` moved a single last word to the next line.

Add IP3, IP4, IP5, IS6, ID7, ID8, ID9 and ID10 to the iOS rules and replace IT1 with its new text. The Background of `acceptance.feature` holds the exact text of each line, including `scripts/screen` and `xcodebuild test ... -only-testing:<TestTarget>/<Suite>/<test>`; each rule file line is `- ` followed by that text. The old IT1 sentence that begins `Run a single focused Swift unit test` is gone. ID6 is kept and no other rule changes its meaning. The rules say nothing about how review works.

For a folder whose `project.yml` has a `targets:` line, `kogen-canon rules <dir> --phase build` prints the new lines, as for the other iOS rules. Earlier Intents are history and the unit tests stay green.

## Decisions
- Add the request's lines verbatim: append IP3, IP4 and IP5 to rules/ios/design-picture.md, IS6 to rules/ios/swiftui.md and ID7, ID8, ID9 and ID10 after ID6 in rules/ios/acceptance-driver.md, and replace IT1 in rules/ios/testing.md with its new text; keep ID6, change no other rule's meaning, and let the rules say nothing about how review works. (decision: D1, round 1) (constraint: no sentence is added to or reworded in the given lines) (evidence: rules/ios/design-picture.md; rules/ios/swiftui.md; rules/ios/acceptance-driver.md; rules/ios/testing.md) (source: request)
- Route the new lines as the other iOS rules are, through the existing INDEX.tsv rows of those four files: update each row's bytes and add check_could_replace none and model_follows_unprompted no per new id, with no Go code, glob, keyword or rules/phases.tsv change. (decision: D2, round 1) (constraint: INDEX.tsv bytes equal the size of each file) (evidence: INDEX.tsv; rules.go; rules/phases.tsv) (source: request)
- Add one SOURCES.md table row per new id and extend the IT1 row, citing halcyon-screen-in-10-min-20261224 and claiming only observations the request reports. (decision: D3, round 1) (evidence: SOURCES.md) (source: request)
- Earlier Intents are history and the unit tests stay green, so this change edits no earlier Intent's files. (decision: D5, round 1) (evidence: .kogen/project.yaml) (revises: D4 because the decision check found that editing the acceptance of an earlier Intent contradicts the request line that earlier Intents are history, and the configured checks keep the unit tests as the standing proof) (source: request)

## Source comparison
- Addressed: the nine verbatim lines (IP3, IP4, IP5, IS6, ID7, ID8, ID9, ID10, new IT1); Background of `acceptance.feature`.
- Addressed: acceptance 1, `kogen-canon rules` for phase `build` on a folder with a `project.yml` holding a `targets:` line and one Swift file; scenario "An iOS build gets the screen-change rules word for word".
- Addressed: acceptance 2, new IT1 present and the sentence beginning `Run a single focused Swift unit test` absent; scenario "An iOS build gets the new IT1 text in place of the old one and keeps ID6".
- Addressed: routed as other iOS rules are; scenarios "The new rule text is routed as the other iOS rules are" and "INDEX.tsv and SOURCES.md record the new rule text".
- Superseded: the old IT1 text.

## Tests
- An iOS build prints IP3, IP4, IP5, IS6, ID7, ID8, ID9 and ID10 word for word: scenario "An iOS build gets the screen-change rules word for word" (scenario)
- IT1 is replaced and ID6 is kept: scenario "An iOS build gets the new IT1 text in place of the old one and keeps ID6" (scenario)
- The new lines reach review as other iOS rules do and stay out of a Go folder: scenario "The new rule text is routed as the other iOS rules are" (scenario)
- Index rows and source rows cover the new lines: scenario "INDEX.tsv and SOURCES.md record the new rule text" (regression)
- The unit tests stay green: configured check go-test (existing)

## Feasibility
- none
