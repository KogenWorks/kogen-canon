Feature: ExUnit CI measurement recipes separate profiling flags from the real full mix test command
  This feature builds kogen-canon, runs its rules command on a fixture Phoenix repository with a task about a slow
  ExUnit suite, and observes the recipe lines the binary prints, the INDEX.tsv rows and the sources.

  Background:
    Given separate-exunit-profiling-from-ci-timing: a fixture Phoenix repository
    And separate-exunit-profiling-from-ci-timing: a task file containing:
      """
      Our CI runs mix test in a Phoenix app and the ExUnit suite is slow. Measure it, then parallelize the slow tests.
      """
    When separate-exunit-profiling-from-ci-timing: I run kogen-canon rules on the repository with phase "build" and the task file

  Scenario: The first step measures the full mix test command
    Then separate-exunit-profiling-from-ci-timing: the exit code is 0
    Then separate-exunit-profiling-from-ci-timing: step 1 of the recipe "parallelize-slow-exunit-suite" mentions "full `mix test`"
    Then separate-exunit-profiling-from-ci-timing: step 1 of the recipe "parallelize-slow-exunit-suite" does not mention "--slowest"
    Then separate-exunit-profiling-from-ci-timing: every recipe row of INDEX.tsv states the byte size of its file

  Scenario: Slowest flags are diagnosis only
    Then separate-exunit-profiling-from-ci-timing: the recipe "parallelize-slow-exunit-suite" mentions each of:
      """
      --slowest-modules
      trace
      max_cases
      ignores test timeouts
      diagnosis
      """

  Scenario: Compared runs match in every condition and record their spread
    Then separate-exunit-profiling-from-ci-timing: the recipe "parallelize-slow-exunit-suite" mentions each of:
      """
      host
      scheduler count
      max_cases
      concurrent load
      cache state
      selection
      seed
      spread
      failures
      skipped
      excluded
      """

  Scenario: Setup, startup, async and serial time are separated
    Then separate-exunit-profiling-from-ci-timing: the recipe "parallelize-slow-exunit-suite" mentions each of:
      """
      setup
      external VM or daemon startup
      async time
      serial time
      non-serializing
      never sum overlapping durations
      """

  Scenario: Only conflicting resources are grouped
    Then separate-exunit-profiling-from-ci-timing: the recipe "parallelize-slow-exunit-suite" mentions each of:
      """
      group only
      conflict
      measured duration
      race tests
      cold start
      """

  Scenario: The parameterized case exception is stated
    Then separate-exunit-profiling-from-ci-timing: the recipe "parallelize-slow-exunit-suite" mentions each of:
      """
      parameterized
      async
      supporting versions
      """
    Then separate-exunit-profiling-from-ci-timing: the recipe "split-slow-test-module" mentions each of:
      """
      parameterized
      supporting versions
      """

  Scenario: Existing guidance is kept
    Then separate-exunit-profiling-from-ci-timing: the recipe "parallelize-slow-exunit-suite" still contains each of:
      """
      Find modules that are `async: false`: `grep -rL 'async: true' test --include=*_test.exs`.
      For each, name the shared resource it touches. None found: make it `async: true`.
      Resource is the database: use `recipes/phoenix/move-suite-to-sql-sandbox.md`.
      Resource is app env, named ETS or files: give each such module the same `group:`; make the rest async.
      Split any single module over about 30 s by `describe` into several async modules (`recipes/elixir/split-slow-test-module.md`)
      Before enabling async, isolate each query count assertion: the sandbox isolates rows, not a VM-wide telemetry handler. Attach a handler with a unique handler id for each count.
      Scope the count to the measured operation: count only events emitted by the test process or a process whose `$callers` contains the test pid. Include awaited child work such as `Task.async` and `Task.async_stream`; detach the handler in an `after` block even on failure.
      Run a negative control with two queries in the measured operation and one unrelated concurrent query: expect 2; an unscoped counter must fail the control by counting 3. Ensure the unrelated query runs while the handler is attached and the measured queries are counted.
      Keep tests that deliberately open an independent connection to provoke a race and keep every existing count threshold; do not raise a threshold to absorb another case's queries.
      Run `mix test --seed 0` and two random seeds; any new failure is a hidden shared resource.
      """
    Then separate-exunit-profiling-from-ci-timing: the recipe "parallelize-slow-exunit-suite" mentions each of:
      """
      Report wall time before and after on the same machine
      matched conditions
      """

  Scenario: Related recipes and sources agree
    Then separate-exunit-profiling-from-ci-timing: step 1 of the recipe "split-slow-test-module" mentions "diagnosis"
    Then separate-exunit-profiling-from-ci-timing: step 8 of the recipe "move-suite-to-sql-sandbox" mentions "diagnosis only"
    Then separate-exunit-profiling-from-ci-timing: step 10 of the recipe "move-suite-to-sql-sandbox" mentions "full `mix test`"
    Then separate-exunit-profiling-from-ci-timing: step 4 of the recipe "partition-ci-suite" mentions "matched conditions"
    Then separate-exunit-profiling-from-ci-timing: the recipe "parallelize-slow-exunit-suite" mentions each of:
      """
      https://mix.hexdocs.pm/Mix.Tasks.Test.html
      https://hexdocs.pm/ex_unit/ExUnit.Case.html
      """
    Then separate-exunit-profiling-from-ci-timing: the file "SOURCES.md" mentions each of:
      """
      Mix.Tasks.Test
      ExUnit.Case
      Mix 1.20.4
      """

  Scenario: Phases and routing are unchanged
    When separate-exunit-profiling-from-ci-timing: I run kogen-canon rules on the repository with phase "doctor" and the task file
    And separate-exunit-profiling-from-ci-timing: I run kogen-canon rules on the repository with phase "review" and the task file
    Then separate-exunit-profiling-from-ci-timing: step 1 of the recipe "parallelize-slow-exunit-suite" mentions "full `mix test`"
    Then separate-exunit-profiling-from-ci-timing: the recipe "parallelize-slow-exunit-suite" printed for phase "doctor" equals the one printed for phase "build"
    Then separate-exunit-profiling-from-ci-timing: phase "review" prints no line starting with "Recipe "
    Then separate-exunit-profiling-from-ci-timing: the INDEX.tsv row of "recipes/elixir/parallelize-slow-exunit-suite.md" keeps stack "elixir", globs "test/**" and keywords "slow tests,async,parallel,serialised,query count"
