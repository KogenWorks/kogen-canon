Feature: canon-readme-install: README says how to install and run kogen-canon
  This feature checks that README.md tells a project how to get kogen-canon
  and how to run kogen-canon check as one of a Kogen project's checks.

  Scenario: README gives the install command
    When canon-readme-install: this command runs at the repository root
      """
      grep -q '^## Install$' README.md && grep -q 'go install github.com/KogenWorks/kogen-canon@latest' README.md
      """
    Then canon-readme-install: the command exits 0

  Scenario: README names the check and the Kogen project file
    When canon-readme-install: this command runs at the repository root
      """
      grep -q 'kogen-canon check \.' README.md && grep -q '\.kogen/project\.yaml' README.md
      """
    Then canon-readme-install: the command exits 0

  Scenario: The Install section is short and leaves the existing README text unchanged
    Then canon-readme-install: README.md is its earlier 4744 bytes, with SHA-256 "eaec67dbe5930504b00d92a0f2f44e07d6a31fdb160ee18c54c89c31fd7f0a4e", plus one added "## Install" section
    And canon-readme-install: the added section is at most 600 bytes
    And canon-readme-install: the added section contains "go install github.com/KogenWorks/kogen-canon@latest"
    And canon-readme-install: the added section contains "kogen-canon check ."
    And canon-readme-install: the added section contains ".kogen/project.yaml"
    And canon-readme-install: the added section contains "Go"
    And canon-readme-install: the added section contains "Elixir"
    And canon-readme-install: the added section contains "Credo"
