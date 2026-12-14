Feature: Report unconditional skips on any testing receiver
  This feature runs the actual kogen-canon check command on small Go modules whose test files only contain literal text.

  Scenario: Skip calls on testing receivers with any name
    Given canon-go-skip-any-testing-receiver: a repository file "go.mod" containing:
      """
      module m
      """
    And canon-go-skip-any-testing-receiver: a repository file "a_test.go" containing:
      """
      package m

      import (
      	"testing"
      	tst "testing"
      )

      func TestA(tt *testing.T) { tt.Skip("later") }
      func BenchmarkB(b *testing.B) { b.SkipNow() }
      func FuzzF(f *tst.F) { f.Skipf("x %d", 1) }
      func helper(x testing.TB) { x.Skip() }
      func TestC(t *testing.T) {
      	t.Run("sub", func(sub *testing.T) { sub.SkipNow() })
      }
      """
    When canon-go-skip-any-testing-receiver: I run the check command
    Then canon-go-skip-any-testing-receiver: the findings are exactly:
      | go-unconditional-skip a_test.go:8  |
      | go-unconditional-skip a_test.go:9  |
      | go-unconditional-skip a_test.go:10 |
      | go-unconditional-skip a_test.go:11 |
      | go-unconditional-skip a_test.go:13 |
    And canon-go-skip-any-testing-receiver: the output contains the line "go-unconditional-skip: 5"
    And canon-go-skip-any-testing-receiver: the exit code is 1

  Scenario: Conditional skip calls on testing receivers
    Given canon-go-skip-any-testing-receiver: a repository file "go.mod" containing:
      """
      module m
      """
    And canon-go-skip-any-testing-receiver: a repository file "a_test.go" containing:
      """
      package m

      import "testing"

      func TestA(tt *testing.T) {
      	if testing.Short() {
      		tt.Skip("short")
      	}
      }

      func BenchmarkB(b *testing.B) {
      	if testing.Short() {
      		b.SkipNow()
      	}
      }

      func FuzzF(f *testing.F) {
      	if testing.Short() {
      		f.Skipf("short %d", 1)
      	}
      }
      """
    When canon-go-skip-any-testing-receiver: I run the check command
    Then canon-go-skip-any-testing-receiver: there are no findings
    And canon-go-skip-any-testing-receiver: the output contains the line "go-unconditional-skip: 0"
    And canon-go-skip-any-testing-receiver: the exit code is 0

  Scenario: Skip calls on non-testing receivers
    Given canon-go-skip-any-testing-receiver: a repository file "go.mod" containing:
      """
      module m
      """
    And canon-go-skip-any-testing-receiver: a repository file "a_test.go" containing:
      """
      package m

      type napper struct{}

      func (napper) Skip(args ...any)                 {}
      func (napper) Skipf(format string, args ...any) {}
      func (napper) SkipNow()                         {}

      func TestN(n napper) {
      	n.Skip("x")
      	n.Skipf("x")
      	n.SkipNow()
      }

      func TestL() {
      	t := napper{}
      	t.Skip("later")
      	t.SkipNow()
      }

      func TestI(t interface{ Skip(...any) }) { t.Skip("later") }
      """
    And canon-go-skip-any-testing-receiver: a repository file "b_test.go" containing:
      """
      package m

      import testing "example.com/other"

      func TestX(t *testing.T) { t.Skip("later") }
      """
    When canon-go-skip-any-testing-receiver: I run the check command
    Then canon-go-skip-any-testing-receiver: there are no findings
    And canon-go-skip-any-testing-receiver: the output contains the line "go-unconditional-skip: 0"
    And canon-go-skip-any-testing-receiver: the exit code is 0
