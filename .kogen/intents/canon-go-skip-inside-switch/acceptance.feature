Feature: Do not report skips in Go switch branches

  Scenario: Expression switch branches guard skip calls
    Given canon-go-skip-inside-switch: a Go repository with this a_test.go:
      """
      package sample

      import (
          "runtime"
          "testing"
      )
      func TestPlatform(t *testing.T) {
          switch runtime.GOOS {
          case "windows": t.Skip("unix only")
          case "plan9":
              t.Skipf("unsupported on %s", runtime.GOOS)
          default:
              t.SkipNow()
          }
      }
      """
    When canon-go-skip-inside-switch: I run the check command
    Then canon-go-skip-inside-switch: the command exits 0 with this skip report:
      """
      go-unconditional-skip: 0
      """

  Scenario: Type switch branches guard skip calls
    Given canon-go-skip-inside-switch: a Go repository with this a_test.go:
      """
      package sample

      import "testing"

      func TestType(t *testing.T) {
          var input any = 1
          switch input.(type) {
          case int:
              t.Skip("unsupported type")
          case bool:
              t.Skipf("unsupported type %T", input)
          default:
              t.SkipNow()
          }
      }
      """
    When canon-go-skip-inside-switch: I run the check command
    Then canon-go-skip-inside-switch: the command exits 0 with this skip report:
      """
      go-unconditional-skip: 0
      """

  Scenario: Unconditional skips remain findings
    Given canon-go-skip-inside-switch: a Go repository with this a_test.go:
      """
      package sample

      import (
          "runtime"
          "testing"
      )

      func TestUnconditional(t *testing.T) {
          t.Skip("always")
      }

      func TestSwitchInitializer(t *testing.T) {
          switch t.Skip("initializer"); runtime.GOOS {
          case "windows":
          }
      }

      func TestSelect(t *testing.T) {
          select {
          default:
              t.Skip("select is not a switch")
          }
      }

      func TestIf(t *testing.T) {
          if runtime.GOOS == "windows" {
              t.Skip("unix only")
          }
      }
      """
    When canon-go-skip-inside-switch: I run the check command
    Then canon-go-skip-inside-switch: the command exits 1 with this skip report:
      """
      go-unconditional-skip a_test.go:9 t.Skip outside an if statement
      go-unconditional-skip a_test.go:13 t.Skip outside an if statement
      go-unconditional-skip a_test.go:21 t.Skip outside an if statement
      go-unconditional-skip: 3
      """
