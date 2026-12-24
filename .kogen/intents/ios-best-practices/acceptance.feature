Feature: iOS best-practice rules
  This feature verifies the new iOS rules, their delivery by kogen-canon rules and their records.
  The outcome that go test ./... passes is checked by the configured go-test check of the project.

  Background:
    Given ios-best-practices: the iOS rule lines without their dash:
      """
      ID1. An XCUITest acceptance driver reads the screen from one snapshot (`snapshot()` on the app or on one element, then walk the copy), or asks for the one element it needs by its `accessibilityIdentifier`.
      ID2. Never walk a live element query one element at a time, for example with `allElementsBoundByIndex` over all static texts, while something on screen can disappear (a notice, a spinner, a toast); recognise the failure text `Failed to get matching snapshot`.
      ID3. Report every value read in one pass at the end so a late failure cannot leave the step without values; the app side gives each value that matters a stable identifier.
      ID4. An acceptance driver finds every control it taps, types into or reads by its `accessibilityIdentifier`, never by its label or visible text (such as `app.buttons["Retry"]`), compares a label only as a value after finding the element by identifier, and the app side gives every control a driver uses a stable identifier that does not contain the visible text so a label can change without replacing the driver files of earlier Intents.
      ID5. Never run `capture-screen.sh` or another subprocess synchronously (`spawnSync`, `execFileSync`) while a UI driver HTTP server is open in the same Node process; run it asynchronously (`spawn`, `execFile`, or an async helper) so the event loop keeps answering driver polls.
      ID6. Build the app and XCUITest driver lazily inside a scenario's own step instead of in a `BeforeAll` hook, and launch Debug builds pre-connected via launch settings instead of driving the Connect screen or triggering the simulator's password sheet in unrelated scenarios.
      ID7. Keep stand-in server, launch and element helpers in one shared place; a change adds scenarios, not a driver of its own.
      ID8. Take the simulator identifier from the environment; never pick a device by name or by booted state.
      ID9. Never judge a unit test by reading its source; the test run judges it.
      ID10. When a driver cannot find the identifier of a container's only child, set the identifier on that child's accessibility element; never add an invisible filler element.
      IS1. Key `.task(id:)` on every identifier whose change must reload data, never only a parent identifier shared by sibling items.
      IS2. Cancel in-flight tasks, voice sessions and timers on focus change, dismissal and navigation, and guard action controls against overlapping async mutations.
      IS3. Scope pending-write refresh guards to the item or day being updated, and prefer freshly fetched server records over cached store copies when no local write is pending.
      IS4. Pass bounded finite container width in custom `Layout` proposals, measure wrapped text by longest line rather than total line count, and make capped dynamic text containers scroll to the newest content instead of clipping.
      IS5. Layer confirmation modals and sheets above transient notice banners in `ZStack`.
      IS6. SwiftUI `Text` avoids leaving one word alone on the last line; when a picture wraps greedily and the built text does not, this is the cause.
      IT1. When the project has an executable `scripts/screen`, run no test and no simulator command yourself; the build runs the tests after you finish. Otherwise run one focused Swift unit test during edits with `xcodebuild test ... -only-testing:<TestTarget>/<Suite>/<test>`.
      IT2. Inject temporary directories, ephemeral caches and `URLProtocol` stubs in unit tests, and remove temporary files on teardown; never let a unit test read or write persisted files in the hosted simulator app container.
      IP1. Match the approved picture's visible surface details—corner radii, borders, shadows, padding, line spacing, font weights and drawn icons—and remove inherited shadows, borders, pills or controls the picture does not show.
      IP2. Keep screen preview fixtures aligned with the picture's states and labels so captures compare directly, and report missing graphic assets instead of inventing placeholder icons or logos.
      IP3. Give every screen that has an approved picture a launch id that shows it through the real view with the picture's sample data, a fixed clock and no network.
      IP4. When the project has an executable `scripts/screen`, look at a screen with it; do not run UI tests or acceptance scenarios to look.
      IP5. Compare the capture with the picture from top to bottom: text, colour, size, weight, position and the presence of every control.
      """

  Scenario: The iOS rule files hold the requested rules
    Then ios-best-practices: "rules/ios/swiftui.md" consists of exactly the rules "IS1, IS2, IS3, IS4, IS5, IS6"
    And ios-best-practices: "rules/ios/testing.md" consists of exactly the rules "IT1, IT2"
    And ios-best-practices: "rules/ios/design-picture.md" consists of exactly the rules "IP1, IP2, IP3, IP4, IP5"
    And ios-best-practices: "rules/ios/acceptance-driver.md" consists of exactly the rules "ID1, ID2, ID3, ID4, ID5, ID6, ID7, ID8, ID9, ID10"

  Scenario: Only iOS folders get the new rules in the three phases
    Given ios-best-practices: the folder "ios" holds only the file "project.yml" with:
      """
      name: Demo
      targets:
        Demo:
          type: application
      """
    Given ios-best-practices: the folder "go" holds only the file "go.mod" with:
      """
      module example.com/demo
      """
    Given ios-best-practices: the folder "elixir" holds only the file "mix.exs" with:
      """
      defmodule Demo.MixProject do
      end
      """
    When ios-best-practices: I run kogen-canon rules on each folder in the phases build, review and doctor
    Then ios-best-practices: the folder "ios" prints each new rule line without its dash in the phases build and doctor
    And ios-best-practices: the folder "ios" prints each new rule line after "Breach: " in the phases review and doctor
    And ios-best-practices: the folder "go" prints none of the new rule ids in any phase
    And ios-best-practices: the folder "elixir" prints none of the new rule ids in any phase

  Scenario: Swift file names get the matching iOS rules
    When ios-best-practices: I run kogen-canon rules for the file "Sources/InboxView.swift"
    Then ios-best-practices: that answer has the rule file lines of "IS1, IS2, IS3, IS4, IS5, IP1, IP2"
    When ios-best-practices: I run kogen-canon rules for the file "Tests/HalcyonTests.swift"
    Then ios-best-practices: that answer has the rule file lines of "IT1, IT2"

  Scenario: INDEX.tsv and SOURCES.md record every iOS rule
    Then ios-best-practices: INDEX.tsv has these rows, each with the size of its file as bytes:
      | path | stack | globs | keywords | kind | check_could_replace | model_follows_unprompted |
      | rules/ios/acceptance-driver.md | ios | **/*UITests*/**,*.swift | XCUITest,snapshot,allElementsBoundByIndex,identifier,acceptance driver,simulator,button,label,tap,BeforeAll,spawnSync,capture-screen | rules | ID1:none;ID2:none;ID3:none;ID4:none;ID5:none;ID6:none;ID7:none;ID8:none;ID9:none;ID10:none | ID1:no;ID2:no;ID3:no;ID4:no;ID5:no;ID6:no;ID7:no;ID8:no;ID9:no;ID10:no |
      | rules/ios/swiftui.md | ios | **/*.swift | SwiftUI,task,Layout,ZStack,scroll,cache | rules | IS1:none;IS2:none;IS3:none;IS4:none;IS5:none;IS6:none | IS1:no;IS2:no;IS3:no;IS4:no;IS5:no;IS6:no |
      | rules/ios/testing.md | ios | Tests/**/*.swift,project.yml | xcodebuild,only-testing,simulator,URLProtocol,cache | rules | IT1:none;IT2:none | IT1:no;IT2:no |
      | rules/ios/design-picture.md | ios | Sources/**/*.swift,features/steps/** | picture,design,capture,ScreenPreview,shadow,padding | rules | IP1:none;IP2:none;IP3:none;IP4:none;IP5:none | IP1:no;IP2:no;IP3:no;IP4:no;IP5:no |
    And ios-best-practices: SOURCES.md has a table row for each of the ids "IS1, IS2, IS3, IS4, IS5, IT1, IT2, ID5, ID6, IP1, IP2"
