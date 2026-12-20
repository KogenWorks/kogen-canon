# Add IX9 for local networking ATS exception

Slug: ats-allows-local-networking-for-simulator-stub
Model: not applicable — the change adds an iOS XcodeGen rule line and updates index and source metadata; there is no state machine or interacting state
Acceptance:
- .kogen/intents/ats-allows-local-networking-for-simulator-stub/acceptance.feature
- features/steps/ats-allows-local-networking-for-simulator-stub__rules.js

In `rules/ios/xcodegen.md`, add one rule line `IX9` (the next unused `IX` id after `IX8`) stating that when simulator tests call a local stand-in server over plain HTTP, declare `NSAppTransportSecurity` with `NSAllowsLocalNetworking: YES` (the rule line contains this text exactly) on the app target in `project.yml` (in `info.properties`), that `NSAllowsLocalNetworking` allows local addresses only so real servers stay HTTPS-only, and that `NSAllowsArbitraryLoads` is never used. Deliver `IX9` to stack `ios` in the `build` and `review` phases (as a `Breach:` line in `review`) through the existing `kogen-canon rules` embedding and routing, while a repository with only `go.mod` prints neither. Keep `IX1` to `IX8` word for word, add no coded check, and leave all other rules, recipes, routing and checks unchanged. Update the byte count of `rules/ios/xcodegen.md` in `INDEX.tsv` to equal its file size (keeping stack `ios`, globs `project.yml`, keywords and kind `rules` unchanged) and add an `IX9` row to `SOURCES.md` following the existing tables. Update earlier Intent `ios-driver-reads-screen-from-one-snapshot` to remove its baseline-digest assertion on `rules/ios/xcodegen.md` while keeping every other assertion of that Intent unchanged.

## Decisions
- Add rule IX9 after IX8 in rules/ios/xcodegen.md stating that when simulator tests call a local stand-in server over plain HTTP, declare NSAppTransportSecurity with NSAllowsLocalNetworking: YES on the app target in project.yml (in info.properties), that NSAllowsLocalNetworking allows local addresses only so real servers stay HTTPS-only, and that NSAllowsArbitraryLoads is never used. (decision: D1, round 1) (constraint: keep IX1 to IX8 word for word) (constraint: rule line contains NSAppTransportSecurity, NSAllowsLocalNetworking: YES and NSAllowsArbitraryLoads) (evidence: rules/ios/xcodegen.md) (source: request)
- Deliver IX9 to stack ios in build and review phases using the existing kogen-canon rules embedding and routing without modifying Go code, routing, checks, or other rules and recipes. (decision: D2, round 1) (constraint: no coded check is added) (constraint: other rules, recipes, routing and checks keep their text) (evidence: rules.go; rules_test.go; INDEX.tsv; rules/phases.tsv) (source: request)
- Update the byte count of rules/ios/xcodegen.md in INDEX.tsv to match its new file size while keeping stack, globs, keywords and kind unchanged, and add an IX9 row to SOURCES.md following the existing table. (decision: D3, round 1) (constraint: INDEX.tsv byte count equals the file size) (constraint: existing SOURCES.md rows stay) (evidence: INDEX.tsv; SOURCES.md; Makefile; scripts/check.sh) (source: request)
- Remove the stale baseline digest assertion on rules/ios/xcodegen.md from earlier Intent ios-driver-reads-screen-from-one-snapshot while keeping all its other assertions unchanged. (decision: D4, round 1) (constraint: keep every other assertion of ios-driver-reads-screen-from-one-snapshot unchanged) (evidence: .kogen/intents/ios-driver-reads-screen-from-one-snapshot/acceptance.feature) (source: request)

## Source comparison
- Addressed: Acceptance 1 and 2 (`rules/ios/xcodegen.md` defines `IX9` after `IX8`, contains `NSAppTransportSecurity`, `NSAllowsLocalNetworking: YES` and `NSAllowsArbitraryLoads`, names `project.yml` and `info.properties`, states that `NSAllowsLocalNetworking` allows local addresses only and that `NSAllowsArbitraryLoads` is never used); scenario "IX9 in rules/ios/xcodegen.md requires local networking ATS exception".
- Addressed: Acceptance 3 (built `kogen-canon rules` on a `project.yml` fixture with `targets:` prints the `IX9` rule containing `NSAllowsLocalNetworking` in phase `build` and as a `Breach:` line in phase `review`, while a `go.mod`-only fixture prints neither); scenario "kogen-canon rules delivers IX9 to iOS projects only in build and review".
- Addressed: Acceptance 4 (`IX1` to `IX8` preserved word for word, `SOURCES.md` row for `IX9`, `INDEX.tsv` byte count equal to the file size, and `make check` via configured checks); scenarios 1 and 3 and existing Go checks.
- Addressed: Earlier Intent `ios-driver-reads-screen-from-one-snapshot` removes its stale baseline-digest assertion on `rules/ios/xcodegen.md` while keeping every other assertion unchanged.
- Addressed: Scenario state in `features/steps/ats-allows-local-networking-for-simulator-stub__rules.js` lives under World keys prefixed with `ats-allows-local-networking-for-simulator-stub`.
- Omitted by scope: the motivating incident address `127.0.0.1` is problem context rather than a required literal in the rule text.

## Tests
- Rule IX9 in `rules/ios/xcodegen.md` naming `NSAppTransportSecurity`, `NSAllowsLocalNetworking: YES`, `project.yml`, `info.properties`, local addresses only, and forbidding `NSAllowsArbitraryLoads` while preserving `IX1` to `IX8` word for word: scenario "IX9 in rules/ios/xcodegen.md requires local networking ATS exception" (scenario)
- Delivery of IX9 in `build` and as `Breach: IX9.` in `review` on a `project.yml` fixture with `targets:` and omission on a `go.mod`-only fixture via the built `kogen-canon` binary: scenario "kogen-canon rules delivers IX9 to iOS projects only in build and review" (scenario)
- Exact `INDEX.tsv` byte count with unchanged routing columns and `SOURCES.md` row for `IX9` preserving `IX1` to `IX8`: scenario "INDEX.tsv byte count and SOURCES.md row match the updated file" (regression)
- Existing Go formatting, build, vet and test suite (`make check`): configured checks `format`, `compile`, `vet` and `go-test` (existing)

## Feasibility
- none
