Feature: Private Kogen runtime files are not part of the scanned repository
  This feature runs the actual kogen-canon check and kogen-canon rules commands on isolated fixture repositories and shows that the private .kogen/local directory under the repository root contributes neither findings nor stack detection, while ordinary and versioned source stays scanned.

  Scenario: A private runtime copy of tracked source is not reported
    Given skip-private-kogen-run-copies: the repository file "go.mod" containing:
      """
      module sample
      """
    And skip-private-kogen-run-copies: the repository file ".gitignore" containing:
      """
      .kogen/local/
      """
    And skip-private-kogen-run-copies: the repository file "invoice.go" containing:
      """
      package invoice

      func Total(items []int) int {
        sum := 0
        for _, item := range items {
          sum += item
        }
        return sum
      }
      """
    And skip-private-kogen-run-copies: the repository file ".kogen/local/runs/sample/copy.go" containing:
      """
      package invoice

      func Total(items []int) int {
        sum := 0
        for _, item := range items {
          sum += item
        }
        return sum
      }
      """
    And skip-private-kogen-run-copies: the repository file ".kogen/local/runs/sample/sample_test.go" containing:
      """
      package sample
      func test() { time.Sleep(1) }
      """
    When skip-private-kogen-run-copies: I run kogen-canon check on the repository
    Then skip-private-kogen-run-copies: the check exits 0
    And skip-private-kogen-run-copies: the check standard output is exactly:
      """
      go-test-fixed-sleep: 0
      go-unconditional-skip: 0
      go-getenv: 0
      go-init: 0
      go-direct-provider-api: 0
      duplicate-code-block: 0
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
    And skip-private-kogen-run-copies: the check standard output is exactly:
      """
      exunit-serial-without-reason: 0
      elixir-env-in-lib: 0
      per-test-db: 0
      swallowed-errors: 0
      home-config-defaults: 0
      handwritten-test-db: 0
      duplicate-code-block: 0
      """
    And skip-private-kogen-run-copies: the rules answer of every phase is not empty

  Scenario: A real duplicate and similarly named directories stay reported beside the private directory
    Given skip-private-kogen-run-copies: the repository file "go.mod" containing:
      """
      module sample
      """
    And skip-private-kogen-run-copies: the repository file ".gitignore" containing:
      """
      .kogen/local/
      """
    And skip-private-kogen-run-copies: the repository files "invoice.go, internal/copy.go, .kogen/intents/sample/copy.go, .kogen/localized/copy.go, nested/.kogen/local/copy.go, .kogen/local/runs/sample/copy.go" containing:
      """
      package invoice

      func Total(items []int) int {
        sum := 0
        for _, item := range items {
          sum += item
        }
        return sum
      }
      """
    When skip-private-kogen-run-copies: I run kogen-canon check on the repository
    Then skip-private-kogen-run-copies: the check exits 1
    And skip-private-kogen-run-copies: the check standard output is exactly:
      """
      duplicate-code-block .kogen/intents/sample/copy.go:1 same block as .kogen/localized/copy.go:1
      duplicate-code-block .kogen/intents/sample/copy.go:1 same block as internal/copy.go:1
      duplicate-code-block .kogen/intents/sample/copy.go:1 same block as invoice.go:1
      duplicate-code-block .kogen/intents/sample/copy.go:1 same block as nested/.kogen/local/copy.go:1
      duplicate-code-block .kogen/localized/copy.go:1 same block as internal/copy.go:1
      duplicate-code-block .kogen/localized/copy.go:1 same block as invoice.go:1
      duplicate-code-block .kogen/localized/copy.go:1 same block as nested/.kogen/local/copy.go:1
      duplicate-code-block internal/copy.go:1 same block as invoice.go:1
      duplicate-code-block internal/copy.go:1 same block as nested/.kogen/local/copy.go:1
      duplicate-code-block invoice.go:1 same block as nested/.kogen/local/copy.go:1
      go-test-fixed-sleep: 0
      go-unconditional-skip: 0
      go-getenv: 0
      go-init: 0
      go-direct-provider-api: 0
      duplicate-code-block: 10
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
    And skip-private-kogen-run-copies: the repository files "deps/libfoo/lib/libfoo.ex, _build/dev/lib/libfoo/lib/libfoo.ex, .git/ignored/libfoo.ex, .kogen/local/runs/sample/libfoo.ex, .kogen/local/runs/sample/libfoo_again.ex" containing:
      """
      defmodule Libfoo.Client do
        def endpoint do
          System.get_env("LIBFOO_URL")
        end
        def timeout do
          System.get_env("LIBFOO_TIMEOUT")
        end
      end
      """
    When skip-private-kogen-run-copies: I run kogen-canon check on the repository
    Then skip-private-kogen-run-copies: the check exits 0
    And skip-private-kogen-run-copies: the check standard output is exactly:
      """
      exunit-serial-without-reason: 0
      elixir-env-in-lib: 0
      per-test-db: 0
      swallowed-errors: 0
      home-config-defaults: 0
      handwritten-test-db: 0
      duplicate-code-block: 0
      """
