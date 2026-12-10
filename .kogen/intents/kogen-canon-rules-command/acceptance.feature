Feature: kogen-canon rules prints the canon rules for a stack and a phase
  This feature runs the built kogen-canon command on fixture repositories and
  observes its stdout, stderr and exit code.

  Scenario: Go rules for the build phase
    Given kogen-canon-rules-command: a fixture repository containing only the file "go.mod"
    When kogen-canon-rules-command: I run kogen-canon rules on the repository with phase "build"
    Then kogen-canon-rules-command: the exit code is 0
    And kogen-canon-rules-command: stdout is not empty and at most 1500 bytes
    And kogen-canon-rules-command: stdout has a Go rule line
    And kogen-canon-rules-command: stdout has no line mentioning "ExUnit"
    And kogen-canon-rules-command: stdout has no line mentioning "mix"
    And kogen-canon-rules-command: stdout has no line mentioning "async:"

  Scenario: Elixir rules for the build and review phases
    Given kogen-canon-rules-command: a fixture repository containing only the file "mix.exs"
    When kogen-canon-rules-command: I run kogen-canon rules on the repository with phase "build"
    Then kogen-canon-rules-command: the exit code is 0
    And kogen-canon-rules-command: stdout is not empty and at most 1500 bytes
    And kogen-canon-rules-command: stdout has a line containing "generators and framework defaults come before invented set-up"
    And kogen-canon-rules-command: stdout has a line containing "run in parallel by default"
    And kogen-canon-rules-command: stdout has no line mentioning "without a stated reason"
    And kogen-canon-rules-command: stdout has no line mentioning "go test"
    And kogen-canon-rules-command: stdout has no line mentioning "t.Skip"
    When kogen-canon-rules-command: I run kogen-canon rules on the repository with phase "review"
    Then kogen-canon-rules-command: the exit code is 0
    And kogen-canon-rules-command: stdout is not empty and at most 1500 bytes
    And kogen-canon-rules-command: stdout has a line containing "async: false" and "without a stated reason"
    And kogen-canon-rules-command: stdout has no line mentioning "run in parallel by default"
    And kogen-canon-rules-command: stdout has no line mentioning "go test"
    And kogen-canon-rules-command: stdout has no line mentioning "t.Skip"

  Scenario: Phase values are validated
    Given kogen-canon-rules-command: a fixture repository containing only the file "go.mod"
    When kogen-canon-rules-command: I run kogen-canon rules on the repository with phase "shape"
    Then kogen-canon-rules-command: the exit code is 2
    And kogen-canon-rules-command: stdout is empty
    And kogen-canon-rules-command: stderr names "build"
    And kogen-canon-rules-command: stderr names "review"
    And kogen-canon-rules-command: stderr names "doctor"

  Scenario: Doctor prints both wordings
    Given kogen-canon-rules-command: a fixture repository containing only the file "mix.exs"
    When kogen-canon-rules-command: I run kogen-canon rules on the repository with phase "doctor"
    Then kogen-canon-rules-command: the exit code is 0
    And kogen-canon-rules-command: stdout is not empty and at most 1500 bytes
    And kogen-canon-rules-command: stdout has a line containing "run in parallel by default"
    And kogen-canon-rules-command: stdout has a line containing "async: false" and "without a stated reason"

  Scenario: Empty repository prints nothing
    Given kogen-canon-rules-command: a fixture repository containing neither go.mod nor mix.exs
    When kogen-canon-rules-command: I run kogen-canon rules on the repository with phase "build"
    Then kogen-canon-rules-command: the exit code is 0
    And kogen-canon-rules-command: stdout is empty

  Scenario: Task words put matching rules first
    Given kogen-canon-rules-command: a fixture repository containing only the file "mix.exs"
    And kogen-canon-rules-command: a task file containing:
      """
      Fix the on_exit callback in the worker.
      """
    When kogen-canon-rules-command: I run kogen-canon rules on the repository with phase "build"
    And kogen-canon-rules-command: I run kogen-canon rules on the repository with phase "build" and the task file
    Then kogen-canon-rules-command: the exit code is 0
    And kogen-canon-rules-command: the first line printed by run 1 does not contain "runs in another process"
    And kogen-canon-rules-command: the first line printed by run 2 contains "runs in another process"
    And kogen-canon-rules-command: run 2 prints the same lines as run 1 in a different order
