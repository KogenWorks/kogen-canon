Feature: Simplify Go manifest detection
  This feature checks that removed manifest parsing code, files and test suites are gone, Go manifest forms follow Go's strict modfile parser, and plain go.mod behavior stays intact.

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

  Scenario Outline: Parser-accepted Go manifest forms are classified as Kogen components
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
    Then simplify-kogen-canon: the provider findings are exactly:
      | client.go:2 |
    And simplify-kogen-canon: the exit code is 1

    Examples:
      | manifest                                           |
      | module "github.com/KogenWorks/kogen-doctor"        |
      | module github.com/KogenWorks/kogen-doctor//note    |

  Scenario Outline: Parser-refused Go manifest forms fail with exit 2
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
    And simplify-kogen-canon: the exit code is 2

    Examples:
      | manifest                                           |
      | module ( github.com/KogenWorks/kogen-doctor )      |
      | module(github.com/KogenWorks/kogen-doctor)         |
      | module `github.com/KogenWorks/kogen-doctor`        |

  Scenario: BOM-prefixed go.mod is refused with exit 2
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
    And simplify-kogen-canon: the exit code is 2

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
