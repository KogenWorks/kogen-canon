Feature: Resolve aliased time imports in the fixed sleep check
  This feature runs the kogen-canon check command on Go test files that import the time package under an alias or that call Sleep on something else.

  Scenario: Aliased time Sleep outside a loop
    Given canon-go-aliased-time-sleep: a repository file "go.mod" containing:
      """
      module example.com/sample
      go 1.22
      """
    And canon-go-aliased-time-sleep: a repository file "slow_test.go" containing:
      """
      package sample
      import "testing"
      import clock "time"
      func TestSlow(t *testing.T) { clock.Sleep(clock.Millisecond) }
      """
    When canon-go-aliased-time-sleep: I run the check command
    Then canon-go-aliased-time-sleep: the findings are exactly:
      | go-test-fixed-sleep slow_test.go:4 |
    And canon-go-aliased-time-sleep: the output contains the line "go-test-fixed-sleep: 1"
    And canon-go-aliased-time-sleep: the exit code is 1

  Scenario: Sleep on other packages and local variables
    Given canon-go-aliased-time-sleep: a repository file "go.mod" containing:
      """
      module example.com/sample
      go 1.22
      """
    And canon-go-aliased-time-sleep: a repository file "other_test.go" containing:
      """
      package sample
      import (
      	"testing"
      	time "example.com/fake"
      	"example.com/pause"
      )
      func TestFake(t *testing.T) {
      	time.Sleep(1)
      	pause.Sleep(1)
      }
      """
    And canon-go-aliased-time-sleep: a repository file "local_test.go" containing:
      """
      package sample
      import "testing"
      type napper struct{}
      func (napper) Sleep(d int) {}
      func TestLocal(t *testing.T) {
      	time := napper{}
      	time.Sleep(1)
      }
      """
    When canon-go-aliased-time-sleep: I run the check command
    Then canon-go-aliased-time-sleep: there are no findings
    And canon-go-aliased-time-sleep: the output contains the line "go-test-fixed-sleep: 0"
    And canon-go-aliased-time-sleep: the exit code is 0

  Scenario: Aliased time Sleep inside condition-checking loops
    Given canon-go-aliased-time-sleep: a repository file "go.mod" containing:
      """
      module example.com/sample
      go 1.22
      """
    And canon-go-aliased-time-sleep: a repository file "loop_test.go" containing:
      """
      package sample
      import ("testing"; "time"; clock "time")
      func TestLoops(t *testing.T) {
      	for !ready() { clock.Sleep(clock.Millisecond) }
      	for { if ready() { break }; clock.Sleep(clock.Millisecond) }
      	for range items { if ready() { break }; clock.Sleep(clock.Millisecond) }
      	for !ready() { time.Sleep(time.Millisecond) }
      	clock.Sleep(clock.Millisecond)
      }
      """
    When canon-go-aliased-time-sleep: I run the check command
    Then canon-go-aliased-time-sleep: the findings are exactly:
      | go-test-fixed-sleep loop_test.go:8 |
    And canon-go-aliased-time-sleep: the exit code is 1
