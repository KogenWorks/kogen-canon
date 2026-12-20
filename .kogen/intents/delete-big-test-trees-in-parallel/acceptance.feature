Feature: Slow-test diagnosis recipe advises deleting big temporary trees in parallel
  This feature checks recipes/any/diagnose-slow-test-suite.md, INDEX.tsv
  and the built kogen-canon rules command on a Go fixture repository.

  Scenario: Step 5 of the slow-test diagnosis recipe advises parallel teardown deletion and keeps steps 1 to 4
    Then delete-big-test-trees-in-parallel: "recipes/any/diagnose-slow-test-suite.md" has a step 5 containing "xargs -0 -P 8 rm -rf" and "-print0"
    And delete-big-test-trees-in-parallel: step 5 of "recipes/any/diagnose-slow-test-suite.md" says to delete a big temporary tree in parallel instead of in one process, not to give the deleting task an infinite timeout, and to state the gain from repeated before and after times of the same gate
    And delete-big-test-trees-in-parallel: "recipes/any/diagnose-slow-test-suite.md" keeps steps 1 to 4 word for word:
      """
      1. Time the full suite with normal concurrency. Record setup, process startup, test execution and teardown separately.
      2. Trace start and finish times. Find the longest chain of dependent work. Overlapping durations do not add up to wall time.
      3. If one scenario dominates, measure its repeated setup before adding workers. Follow measure-test-suite-improvements.
      4. If the machine shows no idle CPU during the run, do not tune concurrency limits, database durability flags, a RAM disk or scheduler flags; none of them moved the wall time by more than noise. Count the operating-system processes the run starts and the summed CPU seconds per test file, then move or share the heaviest files and cut processes.
      """

  Scenario: kogen-canon rules delivers the updated slow-test diagnosis recipe for a teardown delete task
    Given delete-big-test-trees-in-parallel: a fixture Go repository with "go.mod"
    And delete-big-test-trees-in-parallel: a task file containing:
      """
      Investigate a slow test suite whose teardown deletes a huge temporary tree.
      """
    When delete-big-test-trees-in-parallel: I run kogen-canon rules on the repository with phase "build" and the task file
    Then delete-big-test-trees-in-parallel: the task build run exits 0 and prints "Recipe diagnose-slow-test-suite" containing "xargs -0 -P 8 rm -rf"

  Scenario: INDEX.tsv row of the slow-test diagnosis recipe lists new keywords and exact byte count
    Then delete-big-test-trees-in-parallel: the INDEX.tsv row of "recipes/any/diagnose-slow-test-suite.md" has stack "any", globs "test/**,tests/**,features/**", kind "recipes", exact file byte count, and keywords containing "slow test,slow suite,test performance,test runtime,suite time,suite runtime,speed up,parallel,wall time,idle CPU,process count,teardown,xargs -P"
