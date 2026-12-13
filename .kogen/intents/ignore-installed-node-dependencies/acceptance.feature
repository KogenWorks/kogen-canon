Feature: Installed Node dependencies are not part of the scanned repository
  This feature runs the actual kogen-canon check and kogen-canon rules commands on isolated JavaScript checkouts and shows that the node_modules directory beside a package.json contributes neither diagnostics nor stack detection, while repository-owned packages and same-named directories without a sibling package.json stay scanned.

  Scenario: Installing and removing dependencies with Go and Phoenix markers changes nothing
    Given ignore-installed-node-dependencies: the repository file "package.json" containing:
      """
      {"name": "app"}
      """
    And ignore-installed-node-dependencies: the repository file "index.js" containing:
      """
      console.log("app")
      """
    When ignore-installed-node-dependencies: I run kogen-canon check and rules for the build, review and doctor phases on the repository
    And ignore-installed-node-dependencies: the repository file "node_modules/example/go.mod" containing:
      """
      module example
      """
    And ignore-installed-node-dependencies: the repository file "node_modules/example/mix.exs" containing:
      """
      defmodule Example.MixProject do
        defp deps, do: [{:phoenix, "~> 1.7"}]
      end
      """
    And ignore-installed-node-dependencies: the repository file "node_modules/example/example_test.go" containing:
      """
      package example
      func test() { time.Sleep(1) }
      """
    And ignore-installed-node-dependencies: I run kogen-canon check and rules for the build, review and doctor phases on the repository
    And ignore-installed-node-dependencies: I remove the repository directory "node_modules"
    And ignore-installed-node-dependencies: I run kogen-canon check and rules for the build, review and doctor phases on the repository
    Then ignore-installed-node-dependencies: the check of every run exits 0
    And ignore-installed-node-dependencies: the check standard output of every run is empty
    And ignore-installed-node-dependencies: the rules answer of every phase of every run is not empty
    And ignore-installed-node-dependencies: the check and rules output of run 2 equals that of run 1
    And ignore-installed-node-dependencies: the check and rules output of run 3 equals that of run 1

  Scenario: Dependencies installed below a nested Node package are ignored too
    Given ignore-installed-node-dependencies: the repository file "package.json" containing:
      """
      {"name": "workspace"}
      """
    And ignore-installed-node-dependencies: the repository file "packages/app/package.json" containing:
      """
      {"name": "app"}
      """
    When ignore-installed-node-dependencies: I run kogen-canon check and rules for the build, review and doctor phases on the repository
    And ignore-installed-node-dependencies: the repository file "packages/app/node_modules/example/go.mod" containing:
      """
      module example
      """
    And ignore-installed-node-dependencies: the repository file "packages/app/node_modules/example/mix.exs" containing:
      """
      defmodule Example.MixProject do
        defp deps, do: [{:phoenix, "~> 1.7"}]
      end
      """
    And ignore-installed-node-dependencies: the repository file "packages/app/node_modules/example/example_test.go" containing:
      """
      package example
      func test() { time.Sleep(1) }
      """
    And ignore-installed-node-dependencies: the repository file "node_modules/example/package.json" containing:
      """
      {"name": "example"}
      """
    And ignore-installed-node-dependencies: the repository file "node_modules/example/node_modules/inner/go.mod" containing:
      """
      module inner
      """
    And ignore-installed-node-dependencies: the repository file "node_modules/example/node_modules/inner/inner_test.go" containing:
      """
      package inner
      func test() { time.Sleep(1) }
      """
    And ignore-installed-node-dependencies: I run kogen-canon check and rules for the build, review and doctor phases on the repository
    Then ignore-installed-node-dependencies: the check of every run exits 0
    And ignore-installed-node-dependencies: the check standard output of every run is empty
    And ignore-installed-node-dependencies: the rules answer of every phase of every run is not empty
    And ignore-installed-node-dependencies: the check and rules output of run 2 equals that of run 1

  Scenario: Repository-owned packages and same-named directories without a package.json stay scanned
    Given ignore-installed-node-dependencies: the repository file "package.json" containing:
      """
      {"name": "app"}
      """
    When ignore-installed-node-dependencies: I run kogen-canon check and rules for the build, review and doctor phases on the repository
    And ignore-installed-node-dependencies: the repository file "packages/example/package.json" containing:
      """
      {"name": "example"}
      """
    And ignore-installed-node-dependencies: the repository file "packages/example/go.mod" containing:
      """
      module example
      """
    And ignore-installed-node-dependencies: the repository file "packages/example/mix.exs" containing:
      """
      defmodule Example.MixProject do
        defp deps, do: [{:phoenix, "~> 1.7"}]
      end
      """
    And ignore-installed-node-dependencies: the repository files "packages/example/example_test.go, tools/node_modules/example/example_test.go, vendor/example/example_test.go" containing:
      """
      package example
      func test() { time.Sleep(1) }
      """
    And ignore-installed-node-dependencies: the repository files "tools/node_modules/example/go.mod, vendor/example/go.mod" containing:
      """
      module example
      """
    And ignore-installed-node-dependencies: I run kogen-canon check and rules for the build, review and doctor phases on the repository
    Then ignore-installed-node-dependencies: the check of run 2 exits 1 with standard output exactly:
      """
      go-test-fixed-sleep packages/example/example_test.go:2 fixed sleep outside a condition-checking loop
      go-test-fixed-sleep tools/node_modules/example/example_test.go:2 fixed sleep outside a condition-checking loop
      go-test-fixed-sleep vendor/example/example_test.go:2 fixed sleep outside a condition-checking loop
      go-test-fixed-sleep: 3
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
    And ignore-installed-node-dependencies: the rules answer of run 2 differs from that of run 1 in every phase

  Scenario: A duplicate inside installed dependencies is not reported while an owned duplicate is
    Given ignore-installed-node-dependencies: the repository file "go.mod" containing:
      """
      module sample
      """
    And ignore-installed-node-dependencies: the repository file "package.json" containing:
      """
      {"name": "sample"}
      """
    And ignore-installed-node-dependencies: the repository files "invoice.go, copy.go, node_modules/dep/third.go" containing:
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
    When ignore-installed-node-dependencies: I run kogen-canon check and rules for the build, review and doctor phases on the repository
    Then ignore-installed-node-dependencies: the check of run 1 exits 1 with standard output exactly:
      """
      duplicate-code-block copy.go:1 same block as invoice.go:1
      go-test-fixed-sleep: 0
      go-unconditional-skip: 0
      go-getenv: 0
      go-init: 0
      go-direct-provider-api: 0
      duplicate-code-block: 1
      """

  Scenario: Mix dependency and build directories stay excluded
    Given ignore-installed-node-dependencies: the repository file "mix.exs" containing:
      """
      defmodule Sample.MixProject do
        defp deps, do: []
      end
      """
    And ignore-installed-node-dependencies: the repository files "deps/dep/go.mod, _build/dev/go.mod" containing:
      """
      module dep
      """
    And ignore-installed-node-dependencies: the repository files "deps/dep/dep_test.go, _build/dev/dev_test.go" containing:
      """
      package dep
      func test() { time.Sleep(1) }
      """
    When ignore-installed-node-dependencies: I run kogen-canon check and rules for the build, review and doctor phases on the repository
    Then ignore-installed-node-dependencies: the check of run 1 exits 0 with standard output exactly:
      """
      exunit-serial-without-reason: 0
      elixir-env-in-lib: 0
      per-test-db: 0
      swallowed-errors: 0
      home-config-defaults: 0
      handwritten-test-db: 0
      duplicate-code-block: 0
      """
