Feature: Recognize compact factored Go module declarations
  This feature checks compact module(...) classification through Canon's local direct-provider scan.
  It reproduces the whitespace split at direct_provider.go:42-49, where strings.Fields leaves module( attached and fields[0] != "module" skips the declaration.

  Background:
    Given canon-gomod-compact-module-block: client.go contains:
      """
      package client

      const endpoint = "https://api.openai.com/v1"
      """

  Scenario: Report a compact single-line component
    Given canon-gomod-compact-module-block: go.mod contains:
      """
      module(github.com/KogenWorks/kogen-doctor)
      """
    When canon-gomod-compact-module-block: I run kogen-canon check on the repository
    Then canon-gomod-compact-module-block: exit 1 with exactly this provider output:
      """
      go-direct-provider-api client.go:3 direct model provider API or key reference
      go-direct-provider-api: 1
      """

  Scenario: Report a compact multiline component
    Given canon-gomod-compact-module-block: go.mod contains:
      """
      module(
      	github.com/KogenWorks/kogen-doctor
      )
      """
    When canon-gomod-compact-module-block: I run kogen-canon check on the repository
    Then canon-gomod-compact-module-block: exit 1 with exactly this provider output:
      """
      go-direct-provider-api client.go:3 direct model provider API or key reference
      go-direct-provider-api: 1
      """

  Scenario: Report a compact quoted component
    Given canon-gomod-compact-module-block: go.mod contains:
      """
      module("github.com/KogenWorks/kogen-doctor")
      """
    When canon-gomod-compact-module-block: I run kogen-canon check on the repository
    Then canon-gomod-compact-module-block: exit 1 with exactly this provider output:
      """
      go-direct-provider-api client.go:3 direct model provider API or key reference
      go-direct-provider-api: 1
      """

  Scenario: Ignore a compact non-Kogen module
    Given canon-gomod-compact-module-block: go.mod contains:
      """
      module(github.com/KogenWorks/sample)
      """
    When canon-gomod-compact-module-block: I run kogen-canon check on the repository
    Then canon-gomod-compact-module-block: exit 0 with exactly this provider output:
      """
      go-direct-provider-api: 0
      """

  Scenario: Keep a compact executor module exempt
    Given canon-gomod-compact-module-block: go.mod contains:
      """
      module(github.com/KogenWorks/kogen-executor)
      """
    When canon-gomod-compact-module-block: I run kogen-canon check on the repository
    Then canon-gomod-compact-module-block: exit 0 with exactly this provider output:
      """
      go-direct-provider-api: 0
      """
