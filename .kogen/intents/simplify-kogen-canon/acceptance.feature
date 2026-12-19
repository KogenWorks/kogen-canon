Feature: Simplify Go and Rust manifest detection
  This feature checks that removed manifest parsing code, files and test suites are gone, removed manifest forms are no longer recognized, and plain go.mod and Cargo.toml behavior stays intact.

  Scenario: Removed implementation files, test files and helper symbols are absent
    Given simplify-kogen-canon: the repository checkout
    When simplify-kogen-canon: I inspect the repository Go files
    Then simplify-kogen-canon: none of these files exist:
      | rust_inline_package.go       |
      | direct_provider_bom_test.go  |
      | rust_inline_escapes_test.go  |
      | rust_direct_provider_test.go |
      | gomod_comment_test.go        |
    And simplify-kogen-canon: none of these symbols appear in any Go file:
      | rustDecodeBasicName   |
      | rustMultilineQuote    |
      | rustInlinePackageName |
      | rustInlineString      |

  Scenario Outline: Removed Go manifest forms are not classified as Kogen components
    Given simplify-kogen-canon: a repository file "go.mod" containing:
      """
      <manifest>
      """
    And simplify-kogen-canon: a repository file "client.go" containing:
      """
      package client
      const endpoint = "https://api.openai.com/v1"
      """
    When simplify-kogen-canon: I run the check command
    Then simplify-kogen-canon: there are no provider findings
    And simplify-kogen-canon: the exit code is 0

    Examples:
      | manifest                                           |
      | module ( github.com/KogenWorks/kogen-doctor )      |
      | module(github.com/KogenWorks/kogen-doctor)         |
      | module "github.com/KogenWorks/kogen-doctor"        |
      | module `github.com/KogenWorks/kogen-doctor`        |
      | module github.com/KogenWorks/kogen-doctor//note    |

  Scenario: BOM-prefixed go.mod is not classified as a Kogen component
    Given simplify-kogen-canon: a repository file "go.mod" with a UTF-8 BOM followed by:
      """
      module github.com/KogenWorks/kogen-doctor
      """
    And simplify-kogen-canon: a repository file "client.go" containing:
      """
      package client
      const endpoint = "https://api.openai.com/v1"
      """
    When simplify-kogen-canon: I run the check command
    Then simplify-kogen-canon: there are no provider findings
    And simplify-kogen-canon: the exit code is 0

  Scenario Outline: Removed Rust manifest forms are not classified as Kogen components
    Given simplify-kogen-canon: a repository file "Cargo.toml" containing:
      """
      <manifest>
      """
    And simplify-kogen-canon: a repository file "src/main.rs" containing:
      """
      const ENDPOINT: &str = "https://api.openai.com/v1";
      """
    When simplify-kogen-canon: I run the check command
    Then simplify-kogen-canon: there are no provider findings
    And simplify-kogen-canon: the exit code is 0

    Examples:
      | manifest                                                    |
      | package = { name = "kogen-context", version = "0.1.0" }     |
      | package.name = "kogen-context"                              |
      | [package]\n"name" = "kogen-context"                         |
      | [package]\nname = 'kogen-context'                           |
      | [package]\nname = """kogen-context"""                       |
      | [package]\nname = "kogen\u002dcanon"                        |

  Scenario: BOM-prefixed Cargo.toml is not classified as a Kogen component
    Given simplify-kogen-canon: a repository file "Cargo.toml" with a UTF-8 BOM followed by:
      """
      [package]
      name = "kogen-context"
      """
    And simplify-kogen-canon: a repository file "src/main.rs" containing:
      """
      const ENDPOINT: &str = "https://api.openai.com/v1";
      """
    When simplify-kogen-canon: I run the check command
    Then simplify-kogen-canon: there are no provider findings
    And simplify-kogen-canon: the exit code is 0

  Scenario Outline: Plain go.mod Kogen components continue to be reported
    Given simplify-kogen-canon: a repository file "go.mod" containing:
      """
      module <module>
      go 1.22
      """
    And simplify-kogen-canon: a repository file "client.go" containing:
      """
      package client
      const endpoint = "https://api.openai.com/v1"
      """
    When simplify-kogen-canon: I run the check command
    Then simplify-kogen-canon: the provider findings are exactly:
      | client.go:2 |
    And simplify-kogen-canon: the exit code is 1

    Examples:
      | module                                    |
      | github.com/KogenWorks/kogen-doctor        |
      | kogen                                     |
      | example.org/kogen-doctor/v2               |

  Scenario Outline: Plain go.mod exempt modules remain unreported
    Given simplify-kogen-canon: a repository file "go.mod" containing:
      """
      module <module>
      go 1.22
      """
    And simplify-kogen-canon: a repository file "client.go" containing:
      """
      package client
      const endpoint = "https://api.openai.com/v1"
      """
    When simplify-kogen-canon: I run the check command
    Then simplify-kogen-canon: there are no provider findings
    And simplify-kogen-canon: the exit code is 0

    Examples:
      | module                               |
      | github.com/KogenWorks/kogen-executor |
      | example.com/sample                   |

  Scenario Outline: Plain Cargo.toml Kogen components continue to be reported
    Given simplify-kogen-canon: a repository file "Cargo.toml" containing:
      """
      [package]
      name = "<package>"
      version = "0.1.0"
      """
    And simplify-kogen-canon: a repository file "src/main.rs" containing:
      """
      const ENDPOINT: &str = "https://api.openai.com/v1";
      """
    When simplify-kogen-canon: I run the check command
    Then simplify-kogen-canon: the provider findings are exactly:
      | src/main.rs:1 |
    And simplify-kogen-canon: the exit code is 1

    Examples:
      | package       |
      | kogen-context |
      | kogen         |

  Scenario Outline: Plain Cargo.toml exempt packages remain unreported
    Given simplify-kogen-canon: a repository file "Cargo.toml" containing:
      """
      [package]
      name = "<package>"
      version = "0.1.0"
      """
    And simplify-kogen-canon: a repository file "src/main.rs" containing:
      """
      const ENDPOINT: &str = "https://api.openai.com/v1";
      """
    When simplify-kogen-canon: I run the check command
    Then simplify-kogen-canon: there are no provider findings
    And simplify-kogen-canon: the exit code is 0

    Examples:
      | package        |
      | kogen-executor |
      | my-app         |
