Feature: Recognize Kogen manifests with a leading UTF-8 BOM

  Scenario: Report a BOM-prefixed single-line Go component
    Given canon-direct-provider-utf8-bom: the manifest "go.mod" starts with a UTF-8 BOM followed by:
      """
      module github.com/KogenWorks/kogen-doctor
      """
    And canon-direct-provider-utf8-bom: the source file "client.go" contains:
      """
      package client
      const endpoint = "https://api.openai.com/v1"
      """
    When canon-direct-provider-utf8-bom: I run kogen-canon check on the repository
    Then canon-direct-provider-utf8-bom: check exits 1 with this provider output:
      """
      go-direct-provider-api client.go:2 direct model provider API or key reference
      go-direct-provider-api: 1
      """

  Scenario: Report a BOM-prefixed factored Go component
    Given canon-direct-provider-utf8-bom: the manifest "go.mod" starts with a UTF-8 BOM followed by:
      """
      module (
        github.com/KogenWorks/kogen-doctor
      )
      """
    And canon-direct-provider-utf8-bom: the source file "client.go" contains:
      """
      package client
      const endpoint = "https://api.openai.com/v1"
      """
    When canon-direct-provider-utf8-bom: I run kogen-canon check on the repository
    Then canon-direct-provider-utf8-bom: check exits 1 with this provider output:
      """
      go-direct-provider-api client.go:2 direct model provider API or key reference
      go-direct-provider-api: 1
      """

  Scenario: Report a BOM-prefixed Rust component
    Given canon-direct-provider-utf8-bom: the manifest "Cargo.toml" starts with a UTF-8 BOM followed by:
      """
      [package]
      name = "kogen-context"
      """
    And canon-direct-provider-utf8-bom: the source file "client.rs" contains:
      """
      const ENDPOINT: &str = "https://api.openai.com/v1";
      """
    When canon-direct-provider-utf8-bom: I run kogen-canon check on the repository
    Then canon-direct-provider-utf8-bom: check exits 1 with this provider output:
      """
      go-direct-provider-api client.rs:1 direct model provider API or key reference
      go-direct-provider-api: 1
      """

  Scenario Outline: Preserve the Go exemptions with a leading BOM
    Given canon-direct-provider-utf8-bom: the manifest "go.mod" starts with a UTF-8 BOM followed by:
      """
      module github.com/KogenWorks/<name>
      """
    And canon-direct-provider-utf8-bom: the source file "client.go" contains:
      """
      package client
      const endpoint = "https://api.openai.com/v1"
      """
    When canon-direct-provider-utf8-bom: I run kogen-canon check on the repository
    Then canon-direct-provider-utf8-bom: check exits 0 with this provider output:
      """
      go-direct-provider-api: 0
      """

    Examples:
      | name           |
      | kogen-executor |
      | sample         |

  Scenario Outline: Preserve the Rust exemptions with a leading BOM
    Given canon-direct-provider-utf8-bom: the manifest "Cargo.toml" starts with a UTF-8 BOM followed by:
      """
      [package]
      name = "<name>"
      """
    And canon-direct-provider-utf8-bom: the source file "client.rs" contains:
      """
      const ENDPOINT: &str = "https://api.openai.com/v1";
      """
    When canon-direct-provider-utf8-bom: I run kogen-canon check on the repository
    Then canon-direct-provider-utf8-bom: check exits 0 with this provider output:
      """
      """

    Examples:
      | name           |
      | kogen-executor |
      | my-app         |
