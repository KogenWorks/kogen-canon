Feature: Check Go Kogen components whose go.mod module line has a comment
  This feature runs the actual kogen-canon check command on local synthetic repositories whose files only contain literal text.

  Scenario Outline: A Kogen component whose module line has an attached comment is checked for provider access
    Given canon-gomod-inline-comment-provider: a repository file "go.mod" containing:
      """
      <module line>
      """
    And canon-gomod-inline-comment-provider: a repository file "main.go" containing:
      """
      package main

      const u = "https://api.openai.com/v1"
      """
    When canon-gomod-inline-comment-provider: I run the check command
    Then canon-gomod-inline-comment-provider: the provider findings are exactly:
      | main.go:3 |
    And canon-gomod-inline-comment-provider: the exit code is 1

    Examples:
      | module line                                            |
      | module github.com/KogenWorks/kogen-doctor//note        |
      | module "github.com/KogenWorks/kogen-doctor"//note      |

  Scenario Outline: A module with an attached comment that is not a checked Kogen component is not reported
    Given canon-gomod-inline-comment-provider: a repository file "go.mod" containing:
      """
      <module line>
      """
    And canon-gomod-inline-comment-provider: a repository file "main.go" containing:
      """
      package main

      const u = "https://api.openai.com/v1"
      """
    When canon-gomod-inline-comment-provider: I run the check command
    Then canon-gomod-inline-comment-provider: there are no provider findings
    And canon-gomod-inline-comment-provider: the exit code is 0

    Examples:
      | module line                                            |
      | module github.com/KogenWorks/kogen-executor//note      |
      | module "github.com/KogenWorks/kogen-executor"//note    |
      | module github.com/KogenWorks/sample//note              |
