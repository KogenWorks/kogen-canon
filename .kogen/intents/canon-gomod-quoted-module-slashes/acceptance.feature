Feature: Recognize Kogen Go modules with quoted slashes
  This feature runs kogen-canon check on local fixture text; Go does not build the fixture or resolve its module path.

  Background:
    Given canon-gomod-quoted-module-slashes: a repository file "main.go" containing:
      """
      package main

      const u = "https://api.openai.com/v1"
      """

  Scenario: A commented-out module directive is ignored
    Given canon-gomod-quoted-module-slashes: a repository file "go.mod" containing:
      """
      // module github.com/KogenAI/kogen-doctor
      """
    When canon-gomod-quoted-module-slashes: I run the check command
    Then canon-gomod-quoted-module-slashes: the command exits 0 and reports this provider output:
      """
      go-direct-provider-api: 0
      """

  Scenario: Unquoted module with a trailing comment
    Given canon-gomod-quoted-module-slashes: a repository file "go.mod" containing:
      """
      module github.com/KogenAI/kogen-doctor // comment
      """
    When canon-gomod-quoted-module-slashes: I run the check command
    Then canon-gomod-quoted-module-slashes: the command exits 1 and reports this provider output:
      """
      go-direct-provider-api main.go:3 direct model provider API or key reference
      go-direct-provider-api: 1
      """
