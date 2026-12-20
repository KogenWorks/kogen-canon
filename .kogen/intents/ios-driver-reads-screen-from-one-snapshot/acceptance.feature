Feature: iOS XCUITest acceptance driver rules
  This feature verifies rules/ios/acceptance-driver.md, iOS build and review routing in the built
  kogen-canon rules command, INDEX.tsv metadata and SOURCES.md rows.

  Scenario: Rule file defines iOS XCUITest acceptance driver rules with a new two-letter prefix
    Then ios-driver-reads-screen-from-one-snapshot: "rules/ios/acceptance-driver.md" exists with rule lines using a new two-letter id prefix
    And ios-driver-reads-screen-from-one-snapshot: "rules/ios/acceptance-driver.md" states the snapshot, identifier, live-query and end-of-pass reporting rules

  Scenario: kogen-canon rules hands the acceptance driver rules to stack ios in build and review only
    Given ios-driver-reads-screen-from-one-snapshot: iOS and Go fixture repositories
    When ios-driver-reads-screen-from-one-snapshot: I run the built kogen-canon rules command for build and review
    Then ios-driver-reads-screen-from-one-snapshot: the project.yml fixture prints the acceptance driver rules containing "allElementsBoundByIndex" in build and as "Breach:" lines in review
    And ios-driver-reads-screen-from-one-snapshot: the go.mod fixture prints neither "allElementsBoundByIndex" nor "Failed to get matching snapshot" in build or review

  Scenario: INDEX.tsv, SOURCES.md and existing iOS rules are consistent
    Then ios-driver-reads-screen-from-one-snapshot: INDEX.tsv has a row for "rules/ios/acceptance-driver.md" with stack "ios", globs "**/*UITests*/**,*.swift", kind "rules" and exact file byte size
    And ios-driver-reads-screen-from-one-snapshot: SOURCES.md has a table row for every rule id in "rules/ios/acceptance-driver.md"
