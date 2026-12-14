Feature: Report unconditional t.Skipf and t.SkipNow calls
  This feature runs the actual kogen-canon check command on local synthetic Go modules whose test files only contain literal text.

  Scenario: An unconditional t.Skipf or t.SkipNow call is reported
    Given canon-go-unconditional-skipf-skipnow: a repository file "go.mod" containing:
      """
      module m
      """
    And canon-go-unconditional-skipf-skipnow: a repository file "a_test.go" containing:
      """
      package m

      import "testing"

      func TestA(t *testing.T) { t.Skipf("later %d", 1) }

      func TestB(t *testing.T) { t.SkipNow() }
      """
    When canon-go-unconditional-skipf-skipnow: I run the check command
    Then canon-go-unconditional-skipf-skipnow: the output has a line starting with "go-unconditional-skip a_test.go:5 "
    And canon-go-unconditional-skipf-skipnow: the output has a line starting with "go-unconditional-skip a_test.go:7 "
    And canon-go-unconditional-skipf-skipnow: the output line "go-unconditional-skip: 2" appears 1 time
    And canon-go-unconditional-skipf-skipnow: the exit code is 1

  Scenario: A t.Skipf or t.SkipNow call inside an if statement is not reported
    Given canon-go-unconditional-skipf-skipnow: a repository file "go.mod" containing:
      """
      module m
      """
    And canon-go-unconditional-skipf-skipnow: a repository file "a_test.go" containing:
      """
      package m

      import "testing"

      func TestA(t *testing.T) {
      	if testing.Short() {
      		t.Skipf("short %d", 1)
      	}
      }

      func TestB(t *testing.T) {
      	if testing.Short() {
      		t.SkipNow()
      	}
      }
      """
    When canon-go-unconditional-skipf-skipnow: I run the check command
    Then canon-go-unconditional-skipf-skipnow: the output has no line starting with "go-unconditional-skip a_test.go"
    And canon-go-unconditional-skipf-skipnow: the output line "go-unconditional-skip: 0" appears 1 time
    And canon-go-unconditional-skipf-skipnow: the exit code is 0

  Scenario: Unconditional t.Skip, t.Skipf and t.SkipNow are reported while conditional calls are not
    Given canon-go-unconditional-skipf-skipnow: a repository file "go.mod" containing:
      """
      module m
      """
    And canon-go-unconditional-skipf-skipnow: a repository file "a_test.go" containing:
      """
      package m

      import "testing"

      func TestA(t *testing.T) { t.Skip("later") }

      func TestB(t *testing.T) { t.Skipf("later %d", 1) }

      func TestC(t *testing.T) { t.SkipNow() }

      func TestD(t *testing.T) {
      	if testing.Short() {
      		t.Skip("short")
      		t.Skipf("short %d", 1)
      		t.SkipNow()
      	}
      }
      """
    When canon-go-unconditional-skipf-skipnow: I run the check command
    Then canon-go-unconditional-skipf-skipnow: the output has a line starting with "go-unconditional-skip a_test.go:5 "
    And canon-go-unconditional-skipf-skipnow: the output has a line starting with "go-unconditional-skip a_test.go:7 "
    And canon-go-unconditional-skipf-skipnow: the output has a line starting with "go-unconditional-skip a_test.go:9 "
    And canon-go-unconditional-skipf-skipnow: the output line "go-unconditional-skip: 3" appears 1 time
    And canon-go-unconditional-skipf-skipnow: the exit code is 1
