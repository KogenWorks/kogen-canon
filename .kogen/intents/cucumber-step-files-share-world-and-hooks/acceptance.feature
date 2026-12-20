Feature: Cucumber step-file World and hook rules
  This feature verifies rules/cucumber/step-files.md, Cucumber build and review routing in the built
  kogen-canon rules command, INDEX.tsv metadata, SOURCES.md rows and the README.md Cucumber route.

  Scenario: Rule file defines Cucumber step-file rules with a new two-letter prefix
    Then cucumber-step-files-share-world-and-hooks: "rules/cucumber/step-files.md" exists with rule lines using a new two-letter id prefix
    And cucumber-step-files-share-world-and-hooks: "rules/cucumber/step-files.md" states the shared World, slug-scoped state, safe hook cleanup and key search rules

  Scenario: kogen-canon rules hands the step-file rules to stack cucumber in build and review only
    Given cucumber-step-files-share-world-and-hooks: Cucumber and Go fixture repositories
    When cucumber-step-files-share-world-and-hooks: I run the built kogen-canon rules command for build and review
    Then cucumber-step-files-share-world-and-hooks: the Cucumber fixture prints the step-file rules containing "object is not iterable" in build and as "Breach:" lines in review
    And cucumber-step-files-share-world-and-hooks: the Go fixture prints neither "object is not iterable" nor any step-file rule in build or review

  Scenario: INDEX.tsv, SOURCES.md and README.md are consistent
    Then cucumber-step-files-share-world-and-hooks: INDEX.tsv has a row for "rules/cucumber/step-files.md" with stack "cucumber", globs "features/**,test/**,tests/**", kind "rules" and exact file byte size
    And cucumber-step-files-share-world-and-hooks: SOURCES.md has a table row for every rule id in "rules/cucumber/step-files.md"
    And cucumber-step-files-share-world-and-hooks: README.md still lists the Cucumber route
