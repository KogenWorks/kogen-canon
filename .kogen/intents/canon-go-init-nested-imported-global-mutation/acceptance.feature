Feature: Report nested imported global assignments in init

  Background:
    Given canon-go-init-nested-imported-global-mutation: a repository file "go.mod" containing:
      """
      module example.test/sample
      """

  Scenario: Report the DefaultClient timeout assignment
    Given canon-go-init-nested-imported-global-mutation: a repository file "foo/client.go" containing:
      """
      package foo; import ("net/http"; "time"); func init() { http.DefaultClient.Timeout = time.Second }
      """
    When canon-go-init-nested-imported-global-mutation: I run the check command
    Then canon-go-init-nested-imported-global-mutation: the check exits 1 and prints:
      """
      go-init foo/client.go:1 init performs import side effects or installs global hooks
      go-test-fixed-sleep: 0
      go-unconditional-skip: 0
      go-getenv: 0
      go-init: 1
      go-direct-provider-api: 0
      duplicate-code-block: 0
      """

  Scenario: Report a deeper assignment through an aliased import
    Given canon-go-init-nested-imported-global-mutation: a repository file "globals/globals.go" containing:
      """
      package globals
      var A struct{ B struct{ C int } }
      """
    And canon-go-init-nested-imported-global-mutation: a repository file "foo/deep.go" containing:
      """
      package foo
      import pkg "example.test/sample/globals"
      func init() { pkg.A.B.C = 1 }
      """
    When canon-go-init-nested-imported-global-mutation: I run the check command
    Then canon-go-init-nested-imported-global-mutation: the check exits 1 and prints:
      """
      go-init foo/deep.go:3 init performs import side effects or installs global hooks
      go-test-fixed-sleep: 0
      go-unconditional-skip: 0
      go-getenv: 0
      go-init: 1
      go-direct-provider-api: 0
      duplicate-code-block: 0
      """

  Scenario: Leave local and shadowed field assignments unreported
    Given canon-go-init-nested-imported-global-mutation: a repository file "foo/local.go" containing:
      """
      package foo
      import "time"
      func init() {
          var client struct{ Timeout time.Duration }
          client.Timeout = time.Second
      }
      """
    And canon-go-init-nested-imported-global-mutation: a repository file "foo/shadow.go" containing:
      """
      package foo
      import ("net/http"; "time")
      var _ = http.DefaultClient
      func init() {
          var http struct{ DefaultClient struct{ Timeout time.Duration } }
          http.DefaultClient.Timeout = time.Second
      }
      """
    When canon-go-init-nested-imported-global-mutation: I run the check command
    Then canon-go-init-nested-imported-global-mutation: the check exits 0 and prints:
      """
      go-test-fixed-sleep: 0
      go-unconditional-skip: 0
      go-getenv: 0
      go-init: 0
      go-direct-provider-api: 0
      duplicate-code-block: 0
      """

  Scenario: Leave main and harness init functions exempt
    Given canon-go-init-nested-imported-global-mutation: a repository file "cmd/main.go" containing:
      """
      package main
      import ("net/http"; "time")
      func init() { http.DefaultClient.Timeout = time.Second }
      func main() {}
      """
    And canon-go-init-nested-imported-global-mutation: a repository file "harness/setup.go" containing:
      """
      package harness
      import ("net/http"; "time")
      func init() { http.DefaultClient.Timeout = time.Second }
      """
    When canon-go-init-nested-imported-global-mutation: I run the check command
    Then canon-go-init-nested-imported-global-mutation: the check exits 0 and prints:
      """
      go-test-fixed-sleep: 0
      go-unconditional-skip: 0
      go-getenv: 0
      go-init: 0
      go-direct-provider-api: 0
      duplicate-code-block: 0
      """

  @preserved
  Scenario: Keep detecting direct assignments hooks and imported calls
    Given canon-go-init-nested-imported-global-mutation: a repository file "foo/direct.go" containing:
      """
      package foo
      import "os"
      func init() { os.Stdout = os.Stderr }
      """
    And canon-go-init-nested-imported-global-mutation: a repository file "foo/hook.go" containing:
      """
      package foo
      var Hook = func() {}
      func init() { Hook = func() {} }
      """
    And canon-go-init-nested-imported-global-mutation: a repository file "foo/register.go" containing:
      """
      package foo
      import "log"
      func init() { log.SetFlags(0) }
      """
    When canon-go-init-nested-imported-global-mutation: I run the check command
    Then canon-go-init-nested-imported-global-mutation: the check exits 1 and prints:
      """
      go-init foo/direct.go:3 init performs import side effects or installs global hooks
      go-init foo/hook.go:3 init performs import side effects or installs global hooks
      go-init foo/register.go:3 init performs import side effects or installs global hooks
      go-test-fixed-sleep: 0
      go-unconditional-skip: 0
      go-getenv: 0
      go-init: 3
      go-direct-provider-api: 0
      duplicate-code-block: 0
      """
