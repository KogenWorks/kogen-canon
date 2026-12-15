Feature: Do not flag error construction in library init

  Background:
    Given canon-go-init-errors-new-is-not-a-side-effect: a repository file "go.mod" containing:
      """
      module fx
      """

  Scenario: Initialize a package error without a finding
    Given canon-go-init-errors-new-is-not-a-side-effect: a repository file "a.go" containing:
      """
      package fx
      import "errors"
      var errBoom error
      func init() { errBoom = errors.New("boom") }
      """
    When canon-go-init-errors-new-is-not-a-side-effect: I run the check command
    Then canon-go-init-errors-new-is-not-a-side-effect: the check exits 0 and prints:
      """
      go-test-fixed-sleep: 0
      go-unconditional-skip: 0
      go-getenv: 0
      go-init: 0
      go-direct-provider-api: 0
      duplicate-code-block: 0
      """

  @flag_registration
  Scenario: Report flag registration in library init
    Given canon-go-init-errors-new-is-not-a-side-effect: a repository file "a.go" containing:
      """
      package fx
      import "flag"
      func init() { flag.Bool("v", false, "") }
      """
    When canon-go-init-errors-new-is-not-a-side-effect: I run the check command
    Then canon-go-init-errors-new-is-not-a-side-effect: the check exits 1 and prints:
      """
      go-init a.go:3 init performs import side effects or installs global hooks
      go-test-fixed-sleep: 0
      go-unconditional-skip: 0
      go-getenv: 0
      go-init: 1
      go-direct-provider-api: 0
      duplicate-code-block: 0
      """

  Scenario: Report HTTP handler registration in library init
    Given canon-go-init-errors-new-is-not-a-side-effect: a repository file "a.go" containing:
      """
      package fx
      import "net/http"
      func init() { http.HandleFunc("/", nil) }
      """
    When canon-go-init-errors-new-is-not-a-side-effect: I run the check command
    Then canon-go-init-errors-new-is-not-a-side-effect: the check exits 1 and prints:
      """
      go-init a.go:3 init performs import side effects or installs global hooks
      go-test-fixed-sleep: 0
      go-unconditional-skip: 0
      go-getenv: 0
      go-init: 1
      go-direct-provider-api: 0
      duplicate-code-block: 0
      """
