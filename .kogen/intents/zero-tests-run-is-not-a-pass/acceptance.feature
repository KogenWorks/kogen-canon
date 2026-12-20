Feature: Zero executed tests is not a pass
  This feature checks rules/any/tests.md, INDEX.tsv, SOURCES.md and the built kogen-canon rules command
  on Go and Elixir fixture repositories.

  Scenario: AT10 in rules/any/tests.md requires executed tests above zero
    Then zero-tests-run-is-not-a-pass: "rules/any/tests.md" defines rule "AT10" requiring executed tests above zero and naming zero-test outputs
    And zero-tests-run-is-not-a-pass: "rules/any/tests.md" keeps its six existing lines word for word:
      """
      - AT1. A bug fix adds a test that fails without the fix.
      - AT2. Assert behavior a user or caller sees, not implementation or that a page loaded.
      - AT3. Never assert a value computed from the same source as the code under test (`len(x) == (len(x)-y)+y`); assert a literal.
      - AT7. A trimmed or rewritten test must still fail against a deliberately broken implementation.
      - AT8. Tests do not touch the network, the real clock or the working directory of other tests; stub at the boundary.
      - AT9. Tests and tooling write temporary files under the environment temp directory (`TMPDIR`, `System.tmp_dir!/0`, `t.TempDir()`), never a hard-coded `/tmp`.
      """

  Scenario: kogen-canon rules delivers AT10 to Go and Elixir projects in build and review
    Given zero-tests-run-is-not-a-pass: a fixture repository with "go.mod"
    And zero-tests-run-is-not-a-pass: a second fixture repository with "mix.exs"
    When zero-tests-run-is-not-a-pass: I run kogen-canon rules on both repositories with phases "build" and "review"
    Then zero-tests-run-is-not-a-pass: both repositories in phase "build" exit 0 and print an "AT10" rule line containing "NO TESTS RAN", "no test files" and "Executed 0 tests"
    And zero-tests-run-is-not-a-pass: both repositories in phase "review" exit 0 and print a "Breach: AT10." line containing "NO TESTS RAN", "no test files" and "Executed 0 tests"
    And zero-tests-run-is-not-a-pass: both repositories in phase "review" print no line starting with "Recipe "

  Scenario: INDEX.tsv byte count and SOURCES.md row match the updated file
    Then zero-tests-run-is-not-a-pass: the INDEX.tsv row of "rules/any/tests.md" has the exact file byte count and keeps stack "any", globs "test/**,*_test.*,*.test.*", keywords "test,assert,regression,skip" and kind "rules"
    And zero-tests-run-is-not-a-pass: "SOURCES.md" has a table row for "AT10" and keeps rows for "AT1, AT2, AT3, AT7, AT8"
