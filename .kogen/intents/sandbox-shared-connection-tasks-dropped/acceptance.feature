Feature: Ecto sandbox owner recipe documents dropped shared-connection tasks
  This feature checks recipes/ecto/isolate-sandbox-owners.md, INDEX.tsv and the built
  kogen-canon rules command on an Ecto fixture repository.

  Scenario: Step 6 documents dropped shared-sandbox tasks while keeping steps 1 to 5
    Then sandbox-shared-connection-tasks-dropped: "recipes/ecto/isolate-sandbox-owners.md" keeps steps 1 to 5 word for word:
      """
      1. For a sandbox-capable adapter, set manual mode once. Start one SQL Sandbox owner per test and stop it on exit.
      2. Allow a child process before its first query. Stop children before the owner. Keep shared mode out of async tests.
      3. Preserve separate connections for races and commit visibility. In Phoenix use the generated DataCase or ConnCase and follow move-suite-to-sql-sandbox.
      4. For a write race, have each writer report pg_backend_pid() inside its transaction and wait at a barrier. Bound both readiness and release waits. Assert distinct backends before releasing them together; this proves independent checkouts, not overlapping SQL statements. Seed data visible to both connections and assert the expected winners, conflicts and persisted state.
      5. Before increasing pool_size, measure simultaneous owners and checkout waits. Compare the same test selection and seeds. More connections cannot parallelize callers sharing one sandbox owner.
      """
    And sandbox-shared-connection-tasks-dropped: step 6 of "recipes/ecto/isolate-sandbox-owners.md" states the dropped-from-queue symptom under CPU load and shared-connection cause
    And sandbox-shared-connection-tasks-dropped: step 6 of "recipes/ecto/isolate-sandbox-owners.md" names sequential calls for a non-race test and Sandbox.start_owner! per task for a race

  Scenario: kogen-canon rules hands step 6 to Ecto builds for dropped async_stream tasks
    Given sandbox-shared-connection-tasks-dropped: a fixture Ecto repository with "mix.exs" depending on "ecto_sql"
    And sandbox-shared-connection-tasks-dropped: a task file containing:
      """
      Task.async_stream requests dropped from the queue under the sandbox.
      """
    When sandbox-shared-connection-tasks-dropped: I run kogen-canon rules on the repository with phase "build" and the task file
    And sandbox-shared-connection-tasks-dropped: I run kogen-canon rules on the repository with phase "review" and the task file
    Then sandbox-shared-connection-tasks-dropped: phase "build" exits 0 and prints "Recipe isolate-sandbox-owners" with a step 6 containing "queue_target"
    And sandbox-shared-connection-tasks-dropped: phase "review" exits 0 and prints no line starting with "Recipe "
    When sandbox-shared-connection-tasks-dropped: I run kogen-canon rules on the repository with phase "build" and a task containing "Task.async_stream timeout under CPU load."
    Then sandbox-shared-connection-tasks-dropped: the last build run for keyword "async_stream" exits 0 and prints "Recipe isolate-sandbox-owners" with a step 6 containing "queue_target"
    When sandbox-shared-connection-tasks-dropped: I run kogen-canon rules on the repository with phase "build" and a task containing "DBConnection request was dropped from queue."
    Then sandbox-shared-connection-tasks-dropped: the last build run for keyword "dropped from queue" exits 0 and prints "Recipe isolate-sandbox-owners" with a step 6 containing "queue_target"

  Scenario: INDEX.tsv keeps existing keywords, adds the new ones and matches file sizes
    Then sandbox-shared-connection-tasks-dropped: the INDEX.tsv row of "recipes/ecto/isolate-sandbox-owners.md" keeps stack "ecto", globs "test/**,tests/**,features/**", kind "recipes" and all existing keywords plus "async_stream" and "dropped from queue"
    And sandbox-shared-connection-tasks-dropped: every recipe row of INDEX.tsv states the byte size of its file
