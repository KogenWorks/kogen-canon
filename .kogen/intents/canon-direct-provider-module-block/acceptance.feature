Feature: Recognize factored Go module declarations in the direct provider check
  This feature runs the built kogen-canon on local repositories with an inert URL string.

  Scenario: Report the reproduced multiline module block
    Given canon-direct-provider-module-block: the repository has this go.mod:
      """
      module (
      	github.com/KogenWorks/kogen-doctor
      )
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

  Scenario Outline: Report multiline module blocks with quotes or comments
    Given canon-direct-provider-module-block: the repository has this go.mod:
      """
      module (<opening>
          <module><entry>
      )<closing>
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
      | opening    | module                                | entry          | closing    |
      |            | "github.com/KogenWorks/kogen-doctor"   |                |            |
      | // opening | github.com/KogenWorks/kogen-doctor     | // module path | // closing |
      | // opening | "github.com/KogenWorks/kogen-doctor"   | // module path | // closing |
      | // opening | `github.com/KogenWorks/kogen-doctor`   | // module path | // closing |

  Scenario Outline: Report single-line module blocks
    Given canon-direct-provider-module-block: the repository has this go.mod:
      """
      module ( <module> )<comment>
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
      | module                                | comment     |
      | github.com/KogenWorks/kogen-doctor     |             |
      | github.com/KogenWorks/kogen-doctor     | // manifest |
      | "github.com/KogenWorks/kogen-doctor"   |             |
      | "github.com/KogenWorks/kogen-doctor"   | // manifest |
      | `github.com/KogenWorks/kogen-doctor`   | // manifest |

  Scenario Outline: Preserve exemptions in factored module declarations
    Given canon-direct-provider-module-block: the repository has this go.mod:
      """
      module (
          <module>
      )
      """
    And canon-direct-provider-module-block: the repository has this client.go:
      """
      package client

      const endpoint = "https://api.openai.com/v1"
      """
    When canon-direct-provider-module-block: I run kogen-canon check on the repository
    Then canon-direct-provider-module-block: the exit code is 0 and the provider output is exactly:
      """
      go-direct-provider-api: 0
      """

    Examples:
      | module                               |
      | github.com/KogenWorks/kogen-executor  |
      | github.com/KogenWorks/sample          |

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
      | "github.com/KogenWorks/kogen-doctor"// manifest |
      | `github.com/KogenWorks/kogen-doctor`// manifest |
      | github.com/KogenWorks/kogen-doctor// manifest  |
      | "github.com/KogenWorks/kogen-doctor"            |
