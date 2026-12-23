Feature: Private Kogen runtime files are not part of the scanned repository
  This feature runs the actual kogen-canon check and kogen-canon rules commands on isolated fixture repositories and shows that the private .kogen/local directory under the repository root contributes neither findings nor stack detection, while ordinary and versioned source stays scanned.

  Scenario: A skipped test in a private runtime copy is not reported
    Given skip-private-kogen-run-copies: the repository file "go.mod" containing:
      """
      module sample
      """
    And skip-private-kogen-run-copies: the repository file ".gitignore" containing:
      """
      .kogen/local/
      """
    And skip-private-kogen-run-copies: the repository file "invoice_test.go" containing:
      """
      package invoice
      import "testing"
      func TestTotal(t *testing.T) { t.Log("total") }
      """
    And skip-private-kogen-run-copies: the repository file ".kogen/local/runs/sample/invoice_test.go" containing:
      """
      package invoice
      import "testing"
      func TestLater(t *testing.T) { t.Skip("later") }
      """
    When skip-private-kogen-run-copies: I run kogen-canon check on the repository
    Then skip-private-kogen-run-copies: the check exits 0
    And skip-private-kogen-run-copies: the check standard output is exactly:
      """
      go-unconditional-skip: 0
      go-getenv: 0
      go-init: 0
      go-direct-provider-api: 0
      """

  Scenario: Private runtime manifests select no stack in check or rules
    Given skip-private-kogen-run-copies: the repository file ".gitignore" containing:
      """
      .kogen/local/
      """
    And skip-private-kogen-run-copies: the repository file ".kogen/local/runs/sample/go.mod" containing:
      """
      module sample
      """
    And skip-private-kogen-run-copies: the repository file ".kogen/local/runs/sample/mix.exs" containing:
      """
      defmodule Sample.MixProject do
        defp deps, do: [{:phoenix, "~> 1.7"}]
      end
      """
    When skip-private-kogen-run-copies: I run kogen-canon check on the repository
    And skip-private-kogen-run-copies: I run kogen-canon rules for the build, review and doctor phases on the repository
    Then skip-private-kogen-run-copies: the check exits 0
    And skip-private-kogen-run-copies: the check standard output is empty
    And skip-private-kogen-run-copies: the rules answer of every phase is empty

  Scenario: A versioned .kogen manifest is still detected beside a private manifest
    Given skip-private-kogen-run-copies: the repository file ".gitignore" containing:
      """
      .kogen/local/
      """
    And skip-private-kogen-run-copies: the repository file ".kogen/local/runs/sample/go.mod" containing:
      """
      module sample
      """
    And skip-private-kogen-run-copies: the repository file ".kogen/runs/sample/mix.exs" containing:
      """
      defmodule Sample.MixProject do
        defp deps, do: [{:phoenix, "~> 1.7"}]
      end
      """
    When skip-private-kogen-run-copies: I run kogen-canon check on the repository
    And skip-private-kogen-run-copies: I run kogen-canon rules for the build, review and doctor phases on the repository
    Then skip-private-kogen-run-copies: the check exits 0
    And skip-private-kogen-run-copies: the check standard output is empty
    And skip-private-kogen-run-copies: the rules answer of every phase is not empty

  Scenario: Skipped tests in ordinary and similarly named directories stay reported beside the private directory
    Given skip-private-kogen-run-copies: the repository file "go.mod" containing:
      """
      module sample
      """
    And skip-private-kogen-run-copies: the repository file ".gitignore" containing:
      """
      .kogen/local/
      """
    And skip-private-kogen-run-copies: the repository files "invoice_test.go, internal/copy_test.go, .kogen/intents/sample/copy_test.go, .kogen/localized/copy_test.go, nested/.kogen/local/copy_test.go, .kogen/local/runs/sample/copy_test.go" containing:
      """
      package invoice
      import "testing"
      func TestLater(t *testing.T) { t.Skip("later") }
      """
    When skip-private-kogen-run-copies: I run kogen-canon check on the repository
    Then skip-private-kogen-run-copies: the check exits 1
    And skip-private-kogen-run-copies: the check standard output is exactly:
      """
      go-unconditional-skip .kogen/intents/sample/copy_test.go:3 t.Skip outside an if statement
      go-unconditional-skip .kogen/localized/copy_test.go:3 t.Skip outside an if statement
      go-unconditional-skip internal/copy_test.go:3 t.Skip outside an if statement
      go-unconditional-skip invoice_test.go:3 t.Skip outside an if statement
      go-unconditional-skip nested/.kogen/local/copy_test.go:3 t.Skip outside an if statement
      go-unconditional-skip: 5
      go-getenv: 0
      go-init: 0
      go-direct-provider-api: 0
      """

  Scenario: Git and Mix dependency and build copies stay excluded beside the private directory
    Given skip-private-kogen-run-copies: the repository file "mix.exs" containing:
      """
      defmodule Sample.MixProject do
        use Mix.Project
        def project, do: [app: :sample, version: "0.1.0"]
      end
      """
    And skip-private-kogen-run-copies: the repository file ".gitignore" containing:
      """
      .kogen/local/
      """
    And skip-private-kogen-run-copies: the repository file "go.mod" containing:
      """
      module sample
      """
    And skip-private-kogen-run-copies: the repository files "deps/libfoo/later_test.go, _build/dev/lib/libfoo/later_test.go, .git/ignored/later_test.go, .kogen/local/runs/sample/later_test.go" containing:
      """
      package libfoo
      import "testing"
      func TestLater(t *testing.T) { t.Skip("later") }
      """
    When skip-private-kogen-run-copies: I run kogen-canon check on the repository
    Then skip-private-kogen-run-copies: the check exits 0
    And skip-private-kogen-run-copies: the check standard output is exactly:
      """
      go-unconditional-skip: 0
      go-getenv: 0
      go-init: 0
      go-direct-provider-api: 0
      """
