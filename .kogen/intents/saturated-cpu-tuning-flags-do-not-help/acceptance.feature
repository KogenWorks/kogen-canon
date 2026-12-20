Feature: Slow-test diagnosis recipe warns against tuning flags on saturated CPU
  This feature checks recipes/any/diagnose-slow-test-suite.md, INDEX.tsv
  and the built kogen-canon rules command on a Go fixture repository.

  Scenario: Step 4 of the slow-test diagnosis recipe warns against flag tuning on saturated CPU and keeps steps 1 to 3
    Then saturated-cpu-tuning-flags-do-not-help: "recipes/any/diagnose-slow-test-suite.md" has a step 4 containing "idle CPU", "RAM disk" and "summed CPU seconds"
    And saturated-cpu-tuning-flags-do-not-help: step 4 of "recipes/any/diagnose-slow-test-suite.md" says not to tune concurrency limits, durability flags, a RAM disk or scheduler flags when there is no idle CPU and to count processes and CPU seconds per test file instead
    And saturated-cpu-tuning-flags-do-not-help: "recipes/any/diagnose-slow-test-suite.md" keeps steps 1 to 3 word for word:
      """
      1. Time the full suite with normal concurrency. Record setup, process startup, test execution and teardown separately.
      2. Trace start and finish times. Find the longest chain of dependent work. Overlapping durations do not add up to wall time.
      3. If one scenario dominates, measure its repeated setup before adding workers. Follow measure-test-suite-improvements.
      """

  Scenario: kogen-canon rules delivers the updated slow-test diagnosis recipe for an idle CPU task
    Given saturated-cpu-tuning-flags-do-not-help: a fixture Go repository with "go.mod"
    And saturated-cpu-tuning-flags-do-not-help: a task file containing:
      """
      Investigate a slow test suite whose CPU has no idle time during the run.
      """
    When saturated-cpu-tuning-flags-do-not-help: I run kogen-canon rules on the repository with phase "build" and the task file
    Then saturated-cpu-tuning-flags-do-not-help: the task build run exits 0 and prints "Recipe diagnose-slow-test-suite" containing "idle CPU"

  Scenario: INDEX.tsv row of the slow-test diagnosis recipe lists new keywords and exact byte count
    Then saturated-cpu-tuning-flags-do-not-help: the INDEX.tsv row of "recipes/any/diagnose-slow-test-suite.md" has stack "any", globs "test/**,tests/**,features/**", kind "recipes", exact file byte count, and keywords containing "slow test,slow suite,test performance,test runtime,suite time,suite runtime,speed up,parallel,wall time,idle CPU,process count"
