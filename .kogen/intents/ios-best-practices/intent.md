# Add iOS best-practice rules

Slug: ios-best-practices
Model: not applicable — the change adds rule text, index rows and source rows; no state changes
Acceptance:
- .kogen/intents/ios-best-practices/acceptance.feature
- features/steps/ios-best-practices__rules.js

In kogen-canon, iOS has only `rules/ios/xcodegen.md` and `rules/ios/acceptance-driver.md` (`ID1`–`ID4`). Give iOS builders rules for SwiftUI state and layout, focused tests, simulator isolation, driver calls, pre-connected launches and picture fidelity: create `rules/ios/swiftui.md` (`IS1.`–`IS5.`), `rules/ios/testing.md` (`IT1.`–`IT2.`) and `rules/ios/design-picture.md` (`IP1.`–`IP2.`), and append `ID5.`–`ID6.` to `rules/ios/acceptance-driver.md` after `ID4`.

The Background of `acceptance.feature` holds the exact text of every rule. Each rule file is one line per rule, `- ` followed by that text, in id order, with a final newline and nothing else.

For a folder whose `project.yml` has a line starting with `targets:`, `kogen-canon rules <dir> --phase build` and `--phase doctor` print each of the 11 new lines without `- `, and `--phase review` and `--phase doctor` print `Breach: ` plus each line. `kogen-canon rules Sources/InboxView.swift` prints `IS1.`–`IS5.` and `IP1.`–`IP2.`; `kogen-canon rules Tests/HalcyonTests.swift` prints `IT1.`–`IT2.`. A folder with only `go.mod` or `mix.exs` prints none of the 11 ids.

`ID1`–`ID4`, `IX1`–`IX9`, `rules/phases.tsv`, stack detection and non-iOS rules stay unchanged. Earlier Intents are history and `go test ./...` passes.

## Decisions
- Create rules/ios/swiftui.md, rules/ios/testing.md and rules/ios/design-picture.md with exactly the requested text and append ID5 and ID6 to rules/ios/acceptance-driver.md after ID4, keeping ID1 to ID4 unchanged. (decision: D1, round 1) (constraint: IX1 to IX9, rules/phases.tsv, stack detection and non-iOS rules stay unchanged) (evidence: rules/ios/acceptance-driver.md) (source: request)
- Deliver the new rules through INDEX.tsv rows only, with no Go code change, because rules.go already embeds the rules folder and reads INDEX.tsv for the file-name and phase forms, printing build lines without the leading dash and review lines after "Breach: ". (decision: D2, round 1) (evidence: rules.go; INDEX.tsv; rules/phases.tsv) (source: request)
- In INDEX.tsv give rules/ios/acceptance-driver.md its new bytes, append BeforeAll,spawnSync,capture-screen to its keywords and record check none and model no for every ID from ID1 to ID6 (including ID4), add the swiftui, testing and design-picture rows after it in that order with stack ios, the requested globs and keywords, kind rules, exact bytes and check none and model no per ID, and list each new ID in SOURCES.md. (decision: D3, round 1) (constraint: bytes equal wc -c for all four files) (evidence: INDEX.tsv; SOURCES.md) (source: request)
- Use the requested globs as written, so the file-name form also gives a Swift test file the IS rules and gives project.yml the testing rules. (decision: D4, round 1) (evidence: rules.go) (source: request)
- Make the rule-document snapshot step of the earlier Intent correct-sandbox-advisory-lock-guidance skip the three new iOS rule files, keeping its digest and every other assertion. (decision: D5, round 1) (constraint: only the skip of the three new files is added) (evidence: features/steps/correct-sandbox-advisory-lock-guidance__steps.js) (source: request)

## Source comparison
- Addressed: request Need 1 to 4, the verbatim rule text; see the Background of `acceptance.feature`, including `.task(id:)`, `Layout`, `ZStack`, `xcodebuild test ... -only-testing:<TestTarget>/<Suite>/<test>`, `URLProtocol`, `capture-screen.sh`, `spawnSync`, `execFileSync`, `spawn`, `execFile` and `BeforeAll`.
- Addressed: request Need 5, `INDEX.tsv`: kind `rules`, exact `bytes` (as `wc -c` counts them), check `none` and model `no` per id. New rows, all stack `ios`: `rules/ios/swiftui.md` globs `**/*.swift` keywords `SwiftUI,task,Layout,ZStack,scroll,cache`; `rules/ios/testing.md` globs `Tests/**/*.swift,project.yml` keywords `xcodebuild,only-testing,simulator,URLProtocol,cache`; `rules/ios/design-picture.md` globs `Sources/**/*.swift,features/steps/**` keywords `picture,design,capture,ScreenPreview,shadow,padding`. The `rules/ios/acceptance-driver.md` row also gets keywords `BeforeAll,spawnSync,capture-screen`.
- Addressed: request Need 6, one `SOURCES.md` table row per new id. The sources are `halcyon-ios`, 20–24 Dec 2026:
  - `IS1`: 22 Dec (`InboxView.swift:909`), `.task(id: currentCard?.taskId)` missed reloads across sibling cards of one task.
  - `IS2`: 21 Dec (`FindView.swift:288`), voice race needed `cancelListening()`/`cancelAll()`; 20 Dec (`TaskDetailView.swift:63`), missing `!isToggling` guards.
  - `IS3`: 20 Dec (`TodayStore.swift:445`), global `pendingTaskWrites.isEmpty` blocked other days; 22 Dec (`FindView.swift:183`), cache hid fresh server fields.
  - `IS4`: 23 Dec (`Components.swift:644`), `FlowLayout` proposed `.unspecified`; 24 Dec (`:1377`), newline filled 275 pt bubble; (`:1313`), 8-line strip clipped newest words.
  - `IS5`: 20 Dec (`TaskDetailView.swift:100`), `NoticeBanner` overlapped `removeChoice`.
  - `IT1`: `README.md` omits `-only-testing:`.
  - `IT2`: 20 Dec (`HalcyonTests.swift:985`), `TodayTaskStore()` read simulator `areas.json` and broke `check test`.
  - `ID5`: 23 Dec (`connect-screen`, `cd235e3`), `spawnSync` timed out driver polls (10 s).
  - `ID6`: 23 Dec (`c829406`), `BeforeAll` burned 43/120 s; 23–24 Dec (`halcyon-speed`), Connect UI took 40–57%; 23 Dec (`missed-repeat-question`), `Save Password?` broke drivers.
  - `IP1`: 23 Dec (`InboxView.swift:935,954,1166`), `.shadow` halos, 6–18 pt drift, wrong radii.
  - `IP2`: 22 Dec (`ScreenPreview.swift:343`), mismatched preview; `sourceGlyph`, invented logos.
- Addressed: acceptance 1 and 2 (phase output) and 4 (other stacks); scenario "Only iOS folders get the new rules in the three phases".
- Addressed: acceptance 3; scenario "Swift file names get the matching iOS rules".
- Addressed: acceptance 5; scenario "INDEX.tsv and SOURCES.md record every iOS rule".
- Addressed: acceptance 6; `ID1`–`ID4` unchanged in scenario "The iOS rule files hold the requested rules", and `go test ./...` passing is the configured check `go-test`.

## Tests
- The three new rule files and the appended ID5 and ID6 hold the requested text while ID1 to ID4 stay unchanged: scenario "The iOS rule files hold the requested rules" (scenario)
- An iOS folder gets the 11 new rules in build, review and doctor, and go.mod or mix.exs folders get none: scenario "Only iOS folders get the new rules in the three phases" (scenario)
- Swift file names get the matching iOS rules: scenario "Swift file names get the matching iOS rules" (scenario)
- INDEX.tsv rows and SOURCES.md rows cover every iOS rule id: scenario "INDEX.tsv and SOURCES.md record every iOS rule" (regression)
- Unrelated rule documents stay as they were: the updated snapshot step in features/steps/correct-sandbox-advisory-lock-guidance__steps.js (existing)
- The Go tests keep passing: configured check go-test (existing)

## Feasibility
- none
