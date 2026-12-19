Feature: Recognize factored Go module declarations in the direct provider check
  This feature runs the built kogen-canon on local repositories with an inert URL string.

  Scenario Outline: Keep recognizing unfactored module declarations
    Given canon-direct-provider-module-block: the repository has this go.mod:
      """
      module <module>
      """
    And canon-direct-provider-module-block: the repository has this client.go:
      """
      package client

      const endpoint = "https://api.openai.com/v1"
      """
    When canon-direct-provider-module-block: I run kogen-canon check on the repository
    Then canon-direct-provider-module-block: the exit code is 1 and the provider output is exactly:
      """
      go-direct-provider-api client.go:3 direct model provider API or key reference
      go-direct-provider-api: 1
      """

    Examples:
      | module                                         |
      | github.com/KogenWorks/kogen-doctor              |
