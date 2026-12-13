Feature: Canon check through a symbolic link to the repository
  This feature runs the actual kogen-canon check command on an isolated fixture repository, once by its physical directory and once by a symbolic link to that directory, and compares the two runs.

  Scenario: A symbolic link to a mixed repository reports the same findings and summaries as its directory
    Given canon-check-through-repository-root-link: the repository file "mix.exs" containing:
      """
      defmodule Mixed.MixProject do
      end
      """
    And canon-check-through-repository-root-link: the repository file "cli/go.mod" containing:
      """
      module example.com/cli
      go 1.22
      """
    And canon-check-through-repository-root-link: the repository file "cli/sleep_test.go" containing:
      """
      package cli
      import ("testing"; "time")
      func TestSleep(t *testing.T) {
      	time.Sleep(10 * time.Millisecond)
      }
      """
    And canon-check-through-repository-root-link: the repository file "cli/a.go" containing:
      """
      package cli
      func A(values []int) int {
      	sum := 0
      	for _, v := range values {
      		sum += v
      	}
      	return sum
      }
      """
    And canon-check-through-repository-root-link: the repository file "cli/b.go" containing:
      """
      package cli
      func B(values []int) int {
      	sum := 0
      	for _, v := range values {
      		sum += v
      	}
      	return sum
      }
      """
    When canon-check-through-repository-root-link: I run kogen-canon check on the repository directory and on a symbolic link to it
    Then canon-check-through-repository-root-link: the physical run exits 1 with standard output:
      """
      go-test-fixed-sleep cli/sleep_test.go:4 fixed sleep outside a condition-checking loop
      duplicate-code-block cli/a.go:3 same block as cli/b.go:3
      go-test-fixed-sleep: 1
      go-unconditional-skip: 0
      go-getenv: 0
      go-init: 0
      go-direct-provider-api: 0
      exunit-serial-without-reason: 0
      elixir-env-in-lib: 0
      per-test-db: 0
      swallowed-errors: 0
      home-config-defaults: 0
      handwritten-test-db: 0
      duplicate-code-block: 1
      """
    And canon-check-through-repository-root-link: the symbolic link run has the same exit status, standard output and standard error as the physical run

  Scenario: A symbolic link to a clean mixed repository exits 0 with the same zero-count summaries as its directory
    Given canon-check-through-repository-root-link: the repository file "mix.exs" containing:
      """
      defmodule Mixed.MixProject do
      end
      """
    And canon-check-through-repository-root-link: the repository file "cli/go.mod" containing:
      """
      module example.com/cli
      go 1.22
      """
    And canon-check-through-repository-root-link: the repository file "cli/a.go" containing:
      """
      package cli
      func Total(values []int) int {
      	sum := 0
      	for _, v := range values {
      		sum += v
      	}
      	return sum
      }
      """
    And canon-check-through-repository-root-link: the repository file "cli/ok_test.go" containing:
      """
      package cli
      import "testing"
      func TestOK(t *testing.T) {
      	if Total([]int{1}) != 1 {
      		t.Fatal("total")
      	}
      }
      """
    When canon-check-through-repository-root-link: I run kogen-canon check on the repository directory and on a symbolic link to it
    Then canon-check-through-repository-root-link: the physical run exits 0 with standard output:
      """
      go-test-fixed-sleep: 0
      go-unconditional-skip: 0
      go-getenv: 0
      go-init: 0
      go-direct-provider-api: 0
      exunit-serial-without-reason: 0
      elixir-env-in-lib: 0
      per-test-db: 0
      swallowed-errors: 0
      home-config-defaults: 0
      handwritten-test-db: 0
      duplicate-code-block: 0
      """
    And canon-check-through-repository-root-link: the symbolic link run has the same exit status, standard output and standard error as the physical run

  Scenario: Only the linked root is resolved, interior links are not followed and the normal exclusions stay
    Given canon-check-through-repository-root-link: the repository file "mix.exs" containing:
      """
      defmodule Mixed.MixProject do
      end
      """
    And canon-check-through-repository-root-link: the repository file "cli/go.mod" containing:
      """
      module example.com/cli
      go 1.22
      """
    And canon-check-through-repository-root-link: the repository file "cli/a.go" containing:
      """
      package cli
      func Total(values []int) int {
      	sum := 0
      	for _, v := range values {
      		sum += v
      	}
      	return sum
      }
      """
    And canon-check-through-repository-root-link: the repository file "cli/ok_test.go" containing:
      """
      package cli
      import "testing"
      func TestOK(t *testing.T) {
      	if Total([]int{1}) != 1 {
      		t.Fatal("total")
      	}
      }
      """
    And canon-check-through-repository-root-link: the file "sentinel_test.go" outside the repository containing:
      """
      package outside
      import ("testing"; "time")
      func TestSentinel(t *testing.T) {
      	time.Sleep(10 * time.Millisecond)
      }
      """
    And canon-check-through-repository-root-link: the file "sentinel_dup.go" outside the repository containing:
      """
      package outside
      func Copy(values []int) int {
      	sum := 0
      	for _, v := range values {
      		sum += v
      	}
      	return sum
      }
      """
    And canon-check-through-repository-root-link: the file "pkg/pkg_test.go" outside the repository containing:
      """
      package pkg
      import ("testing"; "time")
      func TestPkg(t *testing.T) {
      	time.Sleep(10 * time.Millisecond)
      }
      """
    And canon-check-through-repository-root-link: the repository entry "cli/linked_test.go" is a symbolic link to "sentinel_test.go" outside the repository
    And canon-check-through-repository-root-link: the repository entry "cli/linked_dup.go" is a symbolic link to "sentinel_dup.go" outside the repository
    And canon-check-through-repository-root-link: the repository entry "cli/linked" is a symbolic link to "pkg" outside the repository
    And canon-check-through-repository-root-link: the repository file ".git/hooks/a.ex" containing:
      """
      one
      two
      three
      four
      five
      six
      """
    And canon-check-through-repository-root-link: the repository file ".git/hooks/b.ex" containing:
      """
      one
      two
      three
      four
      five
      six
      """
    And canon-check-through-repository-root-link: the repository file "deps/dep/a.ex" containing:
      """
      one
      two
      three
      four
      five
      six
      """
    And canon-check-through-repository-root-link: the repository file "_build/dev/b.ex" containing:
      """
      one
      two
      three
      four
      five
      six
      """
    When canon-check-through-repository-root-link: I run kogen-canon check on the repository directory and on a symbolic link to it
    Then canon-check-through-repository-root-link: the physical run exits 0 with standard output:
      """
      go-test-fixed-sleep: 0
      go-unconditional-skip: 0
      go-getenv: 0
      go-init: 0
      go-direct-provider-api: 0
      exunit-serial-without-reason: 0
      elixir-env-in-lib: 0
      per-test-db: 0
      swallowed-errors: 0
      home-config-defaults: 0
      handwritten-test-db: 0
      duplicate-code-block: 0
      """
    And canon-check-through-repository-root-link: the symbolic link run has the same exit status, standard output and standard error as the physical run
