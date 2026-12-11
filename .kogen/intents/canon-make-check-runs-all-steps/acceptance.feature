Feature: Make check runs all steps
  This feature runs make check in temporary copies of the repository and reads its output and exit code.

  Scenario: All four steps pass
    Given canon-make-check-runs-all-steps: a temporary copy of the repository
    When canon-make-check-runs-all-steps: I run make check in the copy
    Then canon-make-check-runs-all-steps: the exit code is zero
    And canon-make-check-runs-all-steps: the output contains the line 'PASS test -z "$(gofmt -l .)"'
    And canon-make-check-runs-all-steps: the output contains the line 'PASS go build ./...'
    And canon-make-check-runs-all-steps: the output contains the line 'PASS go vet ./...'
    And canon-make-check-runs-all-steps: the output contains the line 'PASS GOFLAGS=-trimpath go test ./...'
    And canon-make-check-runs-all-steps: the output contains the line 'check: all 4 steps passed'

  Scenario: Formatting and go test fail in one run
    Given canon-make-check-runs-all-steps: a temporary copy of the repository
    And canon-make-check-runs-all-steps: the copy has a file "unformatted.go" containing:
      """
      package main
      func  unformatted( ){}
      """
    And canon-make-check-runs-all-steps: the copy has a file "forced_test.go" containing:
      """
      package main

      import "testing"

      func TestForcedFailure(t *testing.T) {
          t.Fatal("forced failure marker")
      }
      """
    When canon-make-check-runs-all-steps: I run make check in the copy
    Then canon-make-check-runs-all-steps: the exit code is not zero
    And canon-make-check-runs-all-steps: the output contains the line 'FAIL test -z "$(gofmt -l .)"'
    And canon-make-check-runs-all-steps: the output contains the line 'PASS go build ./...'
    And canon-make-check-runs-all-steps: the output contains the line 'PASS go vet ./...'
    And canon-make-check-runs-all-steps: the output contains the line 'FAIL GOFLAGS=-trimpath go test ./...'
    And canon-make-check-runs-all-steps: the output contains the text "forced failure marker"
    And canon-make-check-runs-all-steps: the output contains the line 'check: 2 of 4 steps failed'
    And canon-make-check-runs-all-steps: the output has no line 'FAIL go build ./...'
    And canon-make-check-runs-all-steps: the output has no line 'FAIL go vet ./...'
