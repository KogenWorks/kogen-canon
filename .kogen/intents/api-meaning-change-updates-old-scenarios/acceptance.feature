Feature: API meaning changes update existing scenarios and tests
  This feature checks rules/any/code.md, INDEX.tsv, SOURCES.md and the built kogen-canon rules command
  on Go and Elixir fixture repositories.

  Scenario: AC8 in rules/any/code.md requires updating scenarios on new meanings
    Then api-meaning-change-updates-old-scenarios: "rules/any/code.md" defines rule "AC8" after "AC7" requiring searching and updating scenarios and tests on new meanings
    And api-meaning-change-updates-old-scenarios: "rules/any/code.md" keeps its four existing lines word for word:
      """
      - AC2. No fallback, default or retry that hides a failure; let it raise or return the error. Required input missing means stop.
      - AC4. Change only what the request needs; no extra files, options or abstractions.
      - AC5. Never hardcode a value so a test passes.
      - AC7. Update every caller, import and test when removing or renaming; grep the old name must return nothing.
      """

  Scenario: kogen-canon rules delivers AC8 to Go and Elixir projects in build and review
    Given api-meaning-change-updates-old-scenarios: a fixture repository with "go.mod"
    And api-meaning-change-updates-old-scenarios: a second fixture repository with "mix.exs"
    When api-meaning-change-updates-old-scenarios: I run kogen-canon rules on both repositories with phases "build" and "review"
    Then api-meaning-change-updates-old-scenarios: both repositories in phase "build" exit 0 and print an "AC8" rule line containing "new meaning" and "change id"
    And api-meaning-change-updates-old-scenarios: both repositories in phase "review" exit 0 and print a "Breach: AC8." line containing "new meaning" and "change id"
    And api-meaning-change-updates-old-scenarios: both repositories in phase "review" print no line starting with "Recipe "

  Scenario: INDEX.tsv byte count and SOURCES.md row match the updated file
    Then api-meaning-change-updates-old-scenarios: the INDEX.tsv row of "rules/any/code.md" has the exact file byte count and keeps stack "any", globs "**/*", keywords "change,comment,fallback,remove,scope" and kind "rules"
    And api-meaning-change-updates-old-scenarios: "SOURCES.md" has a table row for "AC8" and keeps rows for "AC2, AC4, AC5, AC7"
