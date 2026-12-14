Feature: Recognize skips guarded by Go select branches

  Scenario: A receive case guards the channel-closed skip
    Given canon-go-skip-in-select: a Go module with this demo_test.go:
      """
      package demo

      import "testing"

      func TestDemo(t *testing.T) {
          ch := make(chan struct{})
          select { case <-ch: t.Skip("channel closed"); default: }
      }
      """
    When canon-go-skip-in-select: I run the check command
    Then canon-go-skip-in-select: the command exits 0 with this report:
      """
      go-test-fixed-sleep: 0
      go-unconditional-skip: 0
      go-getenv: 0
      go-init: 0
      go-direct-provider-api: 0
      duplicate-code-block: 0
      """

  Scenario: Only select clause bodies guard their skips
    Given canon-go-skip-in-select: a Go module with this demo_test.go:
      """
      package demo

      import "testing"

      func TestDemo(t *testing.T) {
          ch := make(chan int)
          select {
          case <-ch:
              t.Skip("branch")
              t.Skipf("branch %d", 1)
              t.SkipNow()
          case ch <- func() int { t.SkipNow(); return 0 }():
          default:
              t.Skip("default")
          }
          t.Skip("always")
          t.Skipf("always %d", 1)
          t.SkipNow()
      }
      """
    When canon-go-skip-in-select: I run the check command
    Then canon-go-skip-in-select: the command exits 1 with this report:
      """
      go-unconditional-skip demo_test.go:12 t.SkipNow outside an if statement
      go-unconditional-skip demo_test.go:16 t.Skip outside an if statement
      go-unconditional-skip demo_test.go:17 t.Skipf outside an if statement
      go-unconditional-skip demo_test.go:18 t.SkipNow outside an if statement
      go-test-fixed-sleep: 0
      go-unconditional-skip: 4
      go-getenv: 0
      go-init: 0
      go-direct-provider-api: 0
      duplicate-code-block: 0
      """
