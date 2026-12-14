Feature: Recognize compact quoted Go module declarations
  This feature checks Canon's local provider scan for quoted paths with no space after the module keyword or its opening parenthesis.

  Reported problem: `isKogenComponent` in `direct_provider.go` (5.8 KB, lines 22-73) only accepts `module <path>` or `module(<path>)` in `go.mod` and skips compact quoted module declarations (`module"github.com/KogenWorks/kogen-doctor"` or ``module`github.com/KogenWorks/kogen-doctor` ``) where the opening quote immediately follows `module` with no whitespace, causing Kogen components with compact quoted `go.mod` module lines to bypass the `go-direct-provider-api` check. Evidence: reproduced on `main` (`ac27be9`) via `go test -v . -run TestReproCompactQuotedGoModule`: `isKogenComponent("module\"github.com/KogenWorks/kogen-doctor\"\n") = false, want true` and `isKogenComponent("module`github.com/KogenWorks/kogen-doctor`\n") = false, want true`.
  Wanted: `isKogenComponent` in `direct_provider.go` recognizes compact quoted Go `module` declarations where `"` or `` ` `` immediately follows `module` (with or without parentheses, e.g., `module"..."`, ``module`...` ``, `module("...")`).

  Background:
    Given canon-gomod-compact-quoted-module: client.go contains:
      """
      package client
      const endpoint = "https://api.openai.com/v1"
      """

  Scenario: Report a double-quoted component without a space
    Given canon-gomod-compact-quoted-module: go.mod contains:
      """
      module"github.com/KogenWorks/kogen-doctor"
      """
    When canon-gomod-compact-quoted-module: I run kogen-canon check on the repository
    Then canon-gomod-compact-quoted-module: exit 1 with exactly this provider output:
      """
      go-direct-provider-api client.go:2 direct model provider API or key reference
      go-direct-provider-api: 1
      """

  Scenario: Report a backtick-quoted component without a space
    Given canon-gomod-compact-quoted-module: go.mod contains:
      """
      module`github.com/KogenWorks/kogen-doctor`
      """
    When canon-gomod-compact-quoted-module: I run kogen-canon check on the repository
    Then canon-gomod-compact-quoted-module: exit 1 with exactly this provider output:
      """
      go-direct-provider-api client.go:2 direct model provider API or key reference
      go-direct-provider-api: 1
      """

  Scenario: Keep a double-quoted executor exempt without a space
    Given canon-gomod-compact-quoted-module: go.mod contains:
      """
      module"github.com/KogenWorks/kogen-executor"
      """
    When canon-gomod-compact-quoted-module: I run kogen-canon check on the repository
    Then canon-gomod-compact-quoted-module: exit 0 with exactly this provider output:
      """
      go-direct-provider-api: 0
      """

  Scenario: Keep a backtick-quoted executor exempt without a space
    Given canon-gomod-compact-quoted-module: go.mod contains:
      """
      module`github.com/KogenWorks/kogen-executor`
      """
    When canon-gomod-compact-quoted-module: I run kogen-canon check on the repository
    Then canon-gomod-compact-quoted-module: exit 0 with exactly this provider output:
      """
      go-direct-provider-api: 0
      """

  Scenario: Ignore a double-quoted non-Kogen module without a space
    Given canon-gomod-compact-quoted-module: go.mod contains:
      """
      module"github.com/KogenWorks/sample"
      """
    When canon-gomod-compact-quoted-module: I run kogen-canon check on the repository
    Then canon-gomod-compact-quoted-module: exit 0 with exactly this provider output:
      """
      go-direct-provider-api: 0
      """

  Scenario: Ignore a backtick-quoted non-Kogen module without a space
    Given canon-gomod-compact-quoted-module: go.mod contains:
      """
      module`github.com/KogenWorks/sample`
      """
    When canon-gomod-compact-quoted-module: I run kogen-canon check on the repository
    Then canon-gomod-compact-quoted-module: exit 0 with exactly this provider output:
      """
      go-direct-provider-api: 0
      """

  Scenario: Keep recognizing a parenthesized double-quoted component
    Given canon-gomod-compact-quoted-module: go.mod contains:
      """
      module("github.com/KogenWorks/kogen-doctor")
      """
    When canon-gomod-compact-quoted-module: I run kogen-canon check on the repository
    Then canon-gomod-compact-quoted-module: exit 1 with exactly this provider output:
      """
      go-direct-provider-api client.go:2 direct model provider API or key reference
      go-direct-provider-api: 1
      """

  Scenario: Keep recognizing a parenthesized backtick-quoted component
    Given canon-gomod-compact-quoted-module: go.mod contains:
      """
      module(`github.com/KogenWorks/kogen-doctor`)
      """
    When canon-gomod-compact-quoted-module: I run kogen-canon check on the repository
    Then canon-gomod-compact-quoted-module: exit 1 with exactly this provider output:
      """
      go-direct-provider-api client.go:2 direct model provider API or key reference
      go-direct-provider-api: 1
      """
