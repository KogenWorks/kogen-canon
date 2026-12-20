Feature: Parse dates with a small local model recipe
  This feature verifies recipes/any/parse-dates-with-small-local-model.md, its INDEX.tsv row
  and the built kogen-canon rules command on a Go fixture repository.

  Scenario: Recipe documents date parsing with a small local model
    Then parse-dates-with-small-local-model: "recipes/any/parse-dates-with-small-local-model.md" exists and contains "temperature 0", "held-out", "calendar" and "weekday"
    And parse-dates-with-small-local-model: "recipes/any/parse-dates-with-small-local-model.md" covers looking dates up without computing them, not forcing a JSON schema when it lowers accuracy, and reporting accuracy on a held-out set

  Scenario: kogen-canon rules delivers the date-parsing recipe for matching tasks
    Given parse-dates-with-small-local-model: a fixture repository with "go.mod"
    And parse-dates-with-small-local-model: a task file about turning a sentence into a date with a local model
    When parse-dates-with-small-local-model: I run kogen-canon rules on the repository for phases "build" and "review" with that task file
    Then parse-dates-with-small-local-model: phase "build" exits 0 and prints a line starting with "Recipe parse-dates-with-small-local-model"
    And parse-dates-with-small-local-model: phase "review" exits 0 and prints no line starting with "Recipe "
    And parse-dates-with-small-local-model: phase "build" with an unrelated task exits 0 and omits "Recipe parse-dates-with-small-local-model"

  Scenario: INDEX.tsv registers the date-parsing recipe with stack any and exact byte size
    Then parse-dates-with-small-local-model: INDEX.tsv has a row for "recipes/any/parse-dates-with-small-local-model.md" with stack "any", globs "**/*", kind "recipes" and exact file byte size
