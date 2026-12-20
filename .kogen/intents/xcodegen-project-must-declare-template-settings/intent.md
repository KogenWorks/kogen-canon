# Add iOS XcodeGen project template rules

Slug: xcodegen-project-must-declare-template-settings
Model: not applicable — the change adds iOS XcodeGen rule prose, INDEX.tsv metadata and SOURCES.md rows with no state machine or interacting state
Acceptance:
- .kogen/intents/xcodegen-project-must-declare-template-settings/acceptance.feature
- features/steps/xcodegen-project-must-declare-template-settings__rules.js

Reuse the existing `ios` stack detection in `rules.go` (regular `project.yml` with a line starting with `targets:`, or regular `project.pbxproj`), `stackOrder` and `README.md` iOS route table and stack list.

Add `rules/ios/xcodegen.md` with rule lines (`- <ID>. ...`) using a new uppercase two-letter id prefix not used by any existing rule file in `rules/`, each saying what the app target in `project.yml` must declare:
- `INFOPLIST_KEY_UILaunchScreen_Generation: YES` (or an empty `UILaunchScreen` in `info.properties`);
- `INFOPLIST_KEY_UIApplicationSceneManifest_Generation`, `INFOPLIST_KEY_UIApplicationSupportsIndirectInputEvents` and the orientations;
- `MARKETING_VERSION: 1.0` and `CURRENT_PROJECT_VERSION: 1`, else `Info.plist` has no `CFBundleShortVersionString`;
- an `Assets.xcassets` with `AccentColor` and `AppIcon` and `ASSETCATALOG_COMPILER_GLOBAL_ACCENT_COLOR_NAME`;
- `SWIFT_APPROACHABLE_CONCURRENCY: YES`, `SWIFT_DEFAULT_ACTOR_ISOLATION: MainActor` and `SWIFT_UPCOMING_FEATURE_MEMBER_IMPORT_VISIBILITY: YES` on the app target only;
- `ENABLE_USER_SCRIPT_SANDBOXING: YES`, which XcodeGen sets to `NO`;
- a current iOS `deploymentTarget`, not the generator's `17.0`;
- verify against the built app's `Info.plist`, not the project file;
- state that the settings were checked with `Xcode 27.2`.

Register `rules/ios/xcodegen.md` in `INDEX.tsv` with stack `ios`, globs matching `project.yml` (and not Go, Elixir, Phoenix or static-site files), relevant keywords, exact file byte count and kind `rules`, so `kogen-canon rules` hands the rules to stack `ios` in `build` and `review` (as `Breach:` lines) while other stacks print exactly what they print today. Add a `SOURCES.md` table row for each new rule id following the existing `| id | source |` table. Keep all other rules, recipes, routing and checks unchanged, and exclude `rules/ios/xcodegen.md` from the unrelated-document SHA-256 snapshot in earlier Intent `correct-sandbox-advisory-lock-guidance` while keeping every other assertion unchanged.

## Decisions
- Add rules/ios/xcodegen.md with rule lines using a new uppercase two-letter id prefix not used by any existing rule file, stating what the app target in project.yml must declare (INFOPLIST_KEY_UILaunchScreen_Generation: YES or empty UILaunchScreen in info.properties; INFOPLIST_KEY_UIApplicationSceneManifest_Generation, INFOPLIST_KEY_UIApplicationSupportsIndirectInputEvents and orientations; MARKETING_VERSION: 1.0 and CURRENT_PROJECT_VERSION: 1 else Info.plist has no CFBundleShortVersionString; Assets.xcassets with AccentColor and AppIcon and ASSETCATALOG_COMPILER_GLOBAL_ACCENT_COLOR_NAME; SWIFT_APPROACHABLE_CONCURRENCY: YES, SWIFT_DEFAULT_ACTOR_ISOLATION: MainActor and SWIFT_UPCOMING_FEATURE_MEMBER_IMPORT_VISIBILITY: YES on the app target only; ENABLE_USER_SCRIPT_SANDBOXING: YES which XcodeGen sets to NO; a current iOS deploymentTarget not 17.0; verify against the built app's Info.plist not the project file) and stating the settings were checked with Xcode 27.2. (decision: D1, round 1) (constraint: keep all other rules, recipes, routing and checks unchanged) (constraint: use a new uppercase two-letter rule id prefix not used by any existing rule file) (evidence: rules/go/tests.md; rules/static-site/build.md; rules/any/code.md; INDEX.tsv; SOURCES.md) (source: request)
- Reuse the existing ios stack detection in rules.go (regular project.yml with a line starting with targets:, or regular project.pbxproj), stackOrder and README.md iOS route table, register rules/ios/xcodegen.md in INDEX.tsv with stack ios, kind rules, globs matching project.yml and exact file byte count so kogen-canon rules hands the rules to stack ios in build and review (as Breach: lines), and add a SOURCES.md table row for each new rule id. (decision: D2, round 1) (constraint: INDEX.tsv byte size equals the exact byte size of rules/ios/xcodegen.md) (constraint: other stacks print exactly what they print today) (constraint: make check passes) (evidence: rules.go; rules_test.go; INDEX.tsv; SOURCES.md; README.md; Makefile; scripts/check.sh) (source: request)
- Exclude rules/ios/xcodegen.md from the unrelated-document SHA-256 snapshot in earlier Intent correct-sandbox-advisory-lock-guidance while keeping every other assertion unchanged. (decision: D3, round 1) (constraint: keep every other assertion and snapshot digest of correct-sandbox-advisory-lock-guidance unchanged) (evidence: features/steps/correct-sandbox-advisory-lock-guidance__steps.js) (source: request)

## Source comparison
- Addressed: Acceptance 1 and 2 (`rules/ios/xcodegen.md` exists with rule lines using a new uppercase two-letter id prefix and contains `ENABLE_USER_SCRIPT_SANDBOXING`, `MARKETING_VERSION`, `CURRENT_PROJECT_VERSION`, `INFOPLIST_KEY_UILaunchScreen_Generation`, `SWIFT_DEFAULT_ACTOR_ISOLATION`, `SWIFT_APPROACHABLE_CONCURRENCY`, `ASSETCATALOG_COMPILER_GLOBAL_ACCENT_COLOR_NAME`, `deploymentTarget`, `INFOPLIST_KEY_UIApplicationSceneManifest_Generation`, `INFOPLIST_KEY_UIApplicationSupportsIndirectInputEvents`, orientations, `CFBundleShortVersionString`, `Assets.xcassets`, `AccentColor`, `AppIcon`, `SWIFT_UPCOMING_FEATURE_MEMBER_IMPORT_VISIBILITY`, app-target-only scope, XcodeGen default `NO` for sandboxing, `17.0` default deployment target, verifying the built app's `Info.plist`, and `Xcode 27.2`); scenario "Rule file defines iOS XcodeGen template settings with a new two-letter prefix".
- Addressed: Acceptance 3 (built `kogen-canon rules` on a `project.yml` fixture with `targets:` and a `project.pbxproj` fixture prints the rules containing `MARKETING_VERSION` in `build` and as `Breach:` lines in `review`, while a `go.mod`-only fixture prints neither); scenario "kogen-canon rules hands the XcodeGen rules to stack ios in build and review only".
- Addressed: Acceptance 4 (`README.md` lists the iOS route, `INDEX.tsv` row for `rules/ios/xcodegen.md` states stack `ios`, kind `rules` and exact file byte size, `SOURCES.md` has a row for every new rule id, and existing Go, Elixir and static-site checks pass via configured checks); scenario "INDEX.tsv, SOURCES.md and README.md register the iOS XcodeGen rules".
- Addressed: Earlier Intent `correct-sandbox-advisory-lock-guidance` excludes `rules/ios/xcodegen.md` from its unrelated-document SHA-256 snapshot while keeping all other rules, recipes, routing and checks unchanged.
- Reused: `rules.go` and `README.md` already detect stack `ios` from `project.yml` (`targets:`) or `project.pbxproj` and include `ios` in `stackOrder` and the route table.
- Omitted by scope: the December 2026 XcodeGen 2.49.1 review narrative (`MinimumOSVersion 26.0`, four clean-state build commands, Swift Testing test) is motivating problem context rather than a required rule literal.

## Tests
- Rule file `rules/ios/xcodegen.md` defines all required XcodeGen app-target settings checked with Xcode 27.2 using a new two-letter id prefix: scenario "Rule file defines iOS XcodeGen template settings with a new two-letter prefix" (scenario)
- Built `kogen-canon rules` routes `rules/ios/xcodegen.md` to stack `ios` (`project.yml` with `targets:` and `project.pbxproj`) in `build` and `review` (as `Breach:` lines) and omits it for `go.mod`: scenario "kogen-canon rules hands the XcodeGen rules to stack ios in build and review only" (scenario)
- `INDEX.tsv` row metadata and exact byte size, `SOURCES.md` rows for every new rule id, and `README.md` iOS route: scenario "INDEX.tsv, SOURCES.md and README.md register the iOS XcodeGen rules" (regression)
- Existing Go, Elixir, Phoenix and static-site output and Go checks (`make check`): configured checks `format`, `compile`, `vet` and `go-test` (existing)

## Feasibility
- none
