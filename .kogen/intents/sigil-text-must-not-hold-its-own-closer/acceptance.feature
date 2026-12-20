Feature: Elixir sigil text must not hold its own closer
  This feature checks rules/elixir/style.md, INDEX.tsv, SOURCES.md and the built kogen-canon rules command
  on Elixir and Go fixture repositories.

  Scenario: ES7 in rules/elixir/style.md forbids sigil delimiter collisions and requires heredocs for long fixed texts
    Then sigil-text-must-not-hold-its-own-closer: "rules/elixir/style.md" defines rule "ES7" after "ES6" requiring heredocs or non-occurring sigil delimiters
    And sigil-text-must-not-hold-its-own-closer: "rules/elixir/style.md" keeps its three existing lines word for word:
      """
      - ES1. Generators and framework defaults come before invented set-up.
      - ES3. Struct type is `@type t :: %__MODULE__{}` without keys.
      - ES6. `with` for three or more failable steps; `case` over nested `if`; `if` for booleans, not `case true/false`.
      """

  Scenario: kogen-canon rules delivers ES7 to Elixir projects in build and review only
    Given sigil-text-must-not-hold-its-own-closer: a fixture repository with "mix.exs"
    And sigil-text-must-not-hold-its-own-closer: a second fixture repository with "go.mod"
    When sigil-text-must-not-hold-its-own-closer: I run kogen-canon rules on both repositories with phases "build" and "review"
    Then sigil-text-must-not-hold-its-own-closer: the "mix.exs" repository in phase "build" exits 0 and prints an "ES7" rule line containing "MismatchedDelimiterError"
    And sigil-text-must-not-hold-its-own-closer: the "mix.exs" repository in phase "review" exits 0 and prints a "Breach: ES7." line containing "MismatchedDelimiterError"
    And sigil-text-must-not-hold-its-own-closer: the "mix.exs" repository in phase "review" prints no line starting with "Recipe "
    And sigil-text-must-not-hold-its-own-closer: the "go.mod" repository in phases "build" and "review" exits 0 and prints neither "ES7." nor "MismatchedDelimiterError"

  Scenario: INDEX.tsv metadata and SOURCES.md row match the updated file
    Then sigil-text-must-not-hold-its-own-closer: the INDEX.tsv row of "rules/elixir/style.md" has the exact file byte count, keeps stack "elixir", globs "**/*.ex,**/*.exs" and kind "rules", and includes keywords "spec,impl,struct,with,case,sigil,heredoc,MismatchedDelimiterError"
    And sigil-text-must-not-hold-its-own-closer: "SOURCES.md" has a table row for "ES7" and keeps rows for "ES3, ES6"
