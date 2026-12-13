Feature: The parallelization recipe teaches how to scope a query-count assertion before enabling async
  This feature runs the built kogen-canon rules command on a fixture Elixir repository with a task about a
  query-count assertion, and observes the recipe line it prints and the INDEX.tsv row that describes the recipe file.

  Scenario: A query count task finds the recipe that scopes the counter
    Given scope-query-counts-in-async-tests: a fixture repository with the empty file "mix.exs"
    And scope-query-counts-in-async-tests: a task file containing:
      """
      The query count assertion in the document index test counts the queries of another test case.
      """
    When scope-query-counts-in-async-tests: I run kogen-canon rules on the repository with phase "build" and the task file
    Then scope-query-counts-in-async-tests: the exit code is 0
    Then scope-query-counts-in-async-tests: the recipe line appears before the line starting with "ES1."
    And scope-query-counts-in-async-tests: the recipe line mentions "handler id"
    Then scope-query-counts-in-async-tests: the recipe line mentions "$callers"
    And scope-query-counts-in-async-tests: the recipe line mentions "awaited"
    Then scope-query-counts-in-async-tests: the recipe line mentions "detach"
    And scope-query-counts-in-async-tests: the recipe line mentions "on failure"
    Then scope-query-counts-in-async-tests: the recipe line mentions "negative control"
    And scope-query-counts-in-async-tests: the recipe line mentions "unrelated"
    And scope-query-counts-in-async-tests: the recipe line mentions "unscoped counter"
    Then scope-query-counts-in-async-tests: the recipe line mentions "independent connection"
    And scope-query-counts-in-async-tests: the recipe line mentions "threshold"
    Then scope-query-counts-in-async-tests: the recipe line still contains each of:
      """
      Time it: `mix test --slowest 20`; note total wall time and cores.
      Find modules that are `async: false`: `grep -rL 'async: true' test --include=*_test.exs`.
      For each, name the shared resource it touches. None found: make it `async: true`.
      Resource is the database: use `recipes/phoenix/move-suite-to-sql-sandbox.md`.
      Resource is app env, named ETS or files: give each such module the same `group:`; make the rest async.
      Split any single module over about 30 s by `describe` into several async modules (`recipes/elixir/split-slow-test-module.md`).
      Run `mix test --seed 0` and two random seeds; any new failure is a hidden shared resource.
      Report wall time before and after on the same machine.
      """
    And scope-query-counts-in-async-tests: every recipe row of INDEX.tsv states the byte size of its file
