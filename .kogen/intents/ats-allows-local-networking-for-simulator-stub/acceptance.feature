Feature: App Transport Security local networking exception for iOS simulator tests
  This feature verifies IX9 in rules/ios/xcodegen.md, iOS build and review routing in the built
  kogen-canon rules command, INDEX.tsv byte count and SOURCES.md rows.

  Scenario: IX9 in rules/ios/xcodegen.md requires local networking ATS exception
    Then ats-allows-local-networking-for-simulator-stub: "rules/ios/xcodegen.md" defines rule "IX9" after "IX8" requiring local networking ATS exception
    And ats-allows-local-networking-for-simulator-stub: "rules/ios/xcodegen.md" keeps its eight existing lines word for word:
      """
      - IX1. Declare `INFOPLIST_KEY_UILaunchScreen_Generation: YES` (or an empty `UILaunchScreen` in `info.properties`) on the app target in `project.yml`.
      - IX2. Declare `INFOPLIST_KEY_UIApplicationSceneManifest_Generation`, `INFOPLIST_KEY_UIApplicationSupportsIndirectInputEvents` and the interface orientations on the app target in `project.yml`.
      - IX3. Declare `MARKETING_VERSION: 1.0` and `CURRENT_PROJECT_VERSION: 1` on the app target in `project.yml`, else `Info.plist` has no `CFBundleShortVersionString`.
      - IX4. Include an `Assets.xcassets` with `AccentColor` and `AppIcon`, and declare `ASSETCATALOG_COMPILER_GLOBAL_ACCENT_COLOR_NAME` on the app target in `project.yml`.
      - IX5. Declare `SWIFT_APPROACHABLE_CONCURRENCY: YES`, `SWIFT_DEFAULT_ACTOR_ISOLATION: MainActor` and `SWIFT_UPCOMING_FEATURE_MEMBER_IMPORT_VISIBILITY: YES` in `project.yml` on the app target only.
      - IX6. Declare `ENABLE_USER_SCRIPT_SANDBOXING: YES` on the app target in `project.yml`; XcodeGen defaults it to `NO`.
      - IX7. Declare a current iOS `deploymentTarget` in `project.yml`, not XcodeGen's default `17.0`.
      - IX8. Verify the app target settings against the built app's `Info.plist`, not the project file (settings checked with Xcode 27.2).
      """

  Scenario: kogen-canon rules delivers IX9 to iOS projects only in build and review
    Given ats-allows-local-networking-for-simulator-stub: an iOS fixture repository with "project.yml" containing "targets:"
    And ats-allows-local-networking-for-simulator-stub: a Go fixture repository with only "go.mod"
    When ats-allows-local-networking-for-simulator-stub: I run the built kogen-canon rules command on both repositories for phases "build" and "review"
    Then ats-allows-local-networking-for-simulator-stub: the iOS repository in phase "build" exits 0 and prints an "IX9" rule line containing "NSAllowsLocalNetworking"
    And ats-allows-local-networking-for-simulator-stub: the iOS repository in phase "review" exits 0 and prints a "Breach: IX9." line containing "NSAllowsLocalNetworking"
    And ats-allows-local-networking-for-simulator-stub: the Go repository in phases "build" and "review" exits 0 and prints neither "NSAllowsLocalNetworking" nor "NSAllowsArbitraryLoads"

  Scenario: INDEX.tsv byte count and SOURCES.md row match the updated file
    Then ats-allows-local-networking-for-simulator-stub: the INDEX.tsv row of "rules/ios/xcodegen.md" has the exact file byte count and keeps stack "ios", globs "project.yml", keywords "project.yml,xcodegen,Info.plist,MARKETING_VERSION,deploymentTarget,Assets.xcassets,ios" and kind "rules"
    And ats-allows-local-networking-for-simulator-stub: "SOURCES.md" has a table row for "IX9" and keeps rows for "IX1, IX2, IX3, IX4, IX5, IX6, IX7, IX8"
