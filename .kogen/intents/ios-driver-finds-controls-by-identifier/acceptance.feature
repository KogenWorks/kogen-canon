Feature: iOS acceptance driver finds controls by accessibilityIdentifier
  This feature verifies ID4 in rules/ios/acceptance-driver.md, iOS build and review routing in the
  built kogen-canon rules command, INDEX.tsv metadata and SOURCES.md rows.

  Scenario: ID4 in rules/ios/acceptance-driver.md requires finding controls by identifier
    Then ios-driver-finds-controls-by-identifier: "rules/ios/acceptance-driver.md" defines rule "ID4" after "ID3" requiring controls to be found by identifier
    And ios-driver-finds-controls-by-identifier: "rules/ios/acceptance-driver.md" keeps its three existing lines word for word:
      """
      - ID1. An XCUITest acceptance driver reads the screen from one snapshot (`snapshot()` on the app or on one element, then walk the copy), or asks for the one element it needs by its `accessibilityIdentifier`.
      - ID2. Never walk a live element query one element at a time, for example with `allElementsBoundByIndex` over all static texts, while something on screen can disappear (a notice, a spinner, a toast); recognise the failure text `Failed to get matching snapshot`.
      - ID3. Report every value read in one pass at the end so a late failure cannot leave the step without values; the app side gives each value that matters a stable identifier.
      """

  Scenario: kogen-canon rules delivers ID4 to iOS projects only in build and review
    Given ios-driver-finds-controls-by-identifier: an iOS fixture repository with "project.yml" containing "targets:"
    And ios-driver-finds-controls-by-identifier: a Go fixture repository with only "go.mod"
    When ios-driver-finds-controls-by-identifier: I run the built kogen-canon rules command on both repositories for phases "build" and "review"
    Then ios-driver-finds-controls-by-identifier: the iOS repository in phase "build" exits 0 and prints an "ID4" rule line containing 'app.buttons["Retry"]'
    And ios-driver-finds-controls-by-identifier: the iOS repository in phase "review" exits 0 and prints a "Breach: ID4." line containing 'app.buttons["Retry"]'
    And ios-driver-finds-controls-by-identifier: the Go repository in phases "build" and "review" exits 0 and does not print 'app.buttons["Retry"]'

  Scenario: INDEX.tsv metadata and SOURCES.md row match the updated file
    Then ios-driver-finds-controls-by-identifier: the INDEX.tsv row of "rules/ios/acceptance-driver.md" has the exact file byte count, keeps stack "ios", globs "**/*UITests*/**,*.swift" and kind "rules", and includes keywords "button, label, tap"
    And ios-driver-finds-controls-by-identifier: "SOURCES.md" has a table row for "ID4" and keeps rows for "ID1, ID2, ID3"
