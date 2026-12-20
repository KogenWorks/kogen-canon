Feature: iOS XcodeGen project template rules
  This feature verifies rules/ios/xcodegen.md, iOS build and review routing in the built
  kogen-canon rules command, INDEX.tsv metadata, SOURCES.md rows and README.md route documentation.

  Scenario: Rule file defines iOS XcodeGen template settings with a new two-letter prefix
    Then xcodegen-project-must-declare-template-settings: "rules/ios/xcodegen.md" exists with rule lines using a new two-letter id prefix
    And xcodegen-project-must-declare-template-settings: "rules/ios/xcodegen.md" declares all required XcodeGen app-target settings checked with Xcode 27.2

  Scenario: kogen-canon rules hands the XcodeGen rules to stack ios in build and review only
    Given xcodegen-project-must-declare-template-settings: iOS and Go fixture repositories
    When xcodegen-project-must-declare-template-settings: I run the built kogen-canon rules command for build and review
    Then xcodegen-project-must-declare-template-settings: the project.yml fixture prints the XcodeGen rules containing "MARKETING_VERSION" in build and as "Breach:" lines in review
    And xcodegen-project-must-declare-template-settings: the project.pbxproj fixture prints the XcodeGen rules containing "MARKETING_VERSION" in build and as "Breach:" lines in review
    And xcodegen-project-must-declare-template-settings: the go.mod fixture prints neither "MARKETING_VERSION" nor "ENABLE_USER_SCRIPT_SANDBOXING" in build or review

  Scenario: INDEX.tsv, SOURCES.md and README.md register the iOS XcodeGen rules
    Then xcodegen-project-must-declare-template-settings: INDEX.tsv has a row for "rules/ios/xcodegen.md" with stack "ios", kind "rules" and exact file byte size
    And xcodegen-project-must-declare-template-settings: SOURCES.md has a table row for every rule id in "rules/ios/xcodegen.md"
    And xcodegen-project-must-declare-template-settings: README.md lists the iOS route
