Feature: iOS screen-change rules
  This feature verifies the iOS rules for changing a screen to a picture and their delivery by kogen-canon rules.
  The outcome that the unit tests stay green is checked by the configured go-test check of the project.

  Background:
    Given canon-ios-screen-change-practice: the iOS rule lines without their dash:
      """
      IP3. Give every screen that has an approved picture a launch id that shows it through the real view with the picture's sample data, a fixed clock and no network.
      IP4. When the project has an executable `scripts/screen`, look at a screen with it; do not run UI tests or acceptance scenarios to look.
      IP5. Compare the capture with the picture from top to bottom: text, colour, size, weight, position and the presence of every control.
      IS6. SwiftUI `Text` avoids leaving one word alone on the last line; when a picture wraps greedily and the built text does not, this is the cause.
      ID6. Build the app and XCUITest driver lazily inside a scenario's own step instead of in a `BeforeAll` hook, and launch Debug builds pre-connected via launch settings instead of driving the Connect screen or triggering the simulator's password sheet in unrelated scenarios.
      ID7. Keep stand-in server, launch and element helpers in one shared place; a change adds scenarios, not a driver of its own.
      ID8. Take the simulator identifier from the environment; never pick a device by name or by booted state.
      ID9. Never judge a unit test by reading its source; the test run judges it.
      ID10. When a driver cannot find the identifier of a container's only child, set the identifier on that child's accessibility element; never add an invisible filler element.
      IT1. When the project has an executable `scripts/screen`, run no test and no simulator command yourself; the build runs the tests after you finish. Otherwise run one focused Swift unit test during edits with `xcodebuild test ... -only-testing:<TestTarget>/<Suite>/<test>`.
      """
    And canon-ios-screen-change-practice: a made-up folder holding a project.yml with a "targets:" line and one Swift file

  Scenario: An iOS build gets the screen-change rules word for word
    When canon-ios-screen-change-practice: I run kogen-canon rules on the folder for the phase "build"
    Then canon-ios-screen-change-practice: the output prints the lines of "IP3, IP4, IP5, IS6, ID7, ID8, ID9, ID10"

  Scenario: An iOS build gets the new IT1 text in place of the old one and keeps ID6
    When canon-ios-screen-change-practice: I run kogen-canon rules on the folder for the phase "build"
    Then canon-ios-screen-change-practice: the output prints the lines of "IT1, ID6"
    And canon-ios-screen-change-practice: the output does not hold "Run a single focused Swift unit test"

  Scenario: The new rule text is routed as the other iOS rules are
    Given canon-ios-screen-change-practice: a made-up folder holding only a Go module
    When canon-ios-screen-change-practice: I run kogen-canon rules on the folder for the phase "review"
    Then canon-ios-screen-change-practice: the output prints the lines of "IP3, IP4, IP5, IS6, ID7, ID8, ID9, ID10, IT1" after "Breach: "
    And canon-ios-screen-change-practice: the Go module folder prints none of the lines of "IP3, IP4, IP5, IS6, ID7, ID8, ID9, ID10, IT1" in the phase "build"

  Scenario: INDEX.tsv and SOURCES.md record the new rule text
    Then canon-ios-screen-change-practice: INDEX.tsv and SOURCES.md record these rules:
      | path                           | ids                 |
      | rules/ios/design-picture.md    | IP3, IP4, IP5       |
      | rules/ios/swiftui.md           | IS6                 |
      | rules/ios/acceptance-driver.md | ID7, ID8, ID9, ID10 |
      | rules/ios/testing.md           | IT1                 |
