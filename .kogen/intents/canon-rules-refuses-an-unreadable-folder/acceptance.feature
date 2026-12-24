Feature: Rules refuse a folder that cannot be read
  This feature runs the built kogen-canon binary on fixture folders. The
  recorded sizes and SHA-256 values are the answers of the command for folders
  that can be read.

  Scenario Outline: A path that does not exist is refused in every phase
    Given canon-rules-refuses-an-unreadable-folder: an empty folder
    When canon-rules-refuses-an-unreadable-folder: I run rules with the path "<path>" for the phase "<phase>"
    Then canon-rules-refuses-an-unreadable-folder: it exits 2 with nothing on standard output and one line on standard error naming the given path and "no such file or directory"

    Examples:
      | path | phase |
      | /nonexistent/x | build |
      | /nonexistent/x | review |
      | /nonexistent/x | doctor |
      | missing/x | build |
      | missing/x | review |
      | missing/x | doctor |

  Scenario Outline: A path to a regular file is refused in every phase
    Given canon-rules-refuses-an-unreadable-folder: a folder with the file "mix.exs" containing "defmodule Demo.MixProject do end"
    When canon-rules-refuses-an-unreadable-folder: I run rules with the path of "mix.exs" in the folder for the phase "<phase>"
    Then canon-rules-refuses-an-unreadable-folder: it exits 2 with nothing on standard output and one line on standard error naming the given path and "not a directory"

    Examples:
      | phase |
      | build |
      | review |
      | doctor |

  Scenario: A given folder without read permission is refused
    Given canon-rules-refuses-an-unreadable-folder: a folder with the file "go.mod" containing "module example.com/demo"
    And canon-rules-refuses-an-unreadable-folder: "." in the folder has no read permission
    When canon-rules-refuses-an-unreadable-folder: I run rules with the folder for the phase "build"
    Then canon-rules-refuses-an-unreadable-folder: it exits 2 with nothing on standard output and one line on standard error naming the given path and "permission denied"

  Scenario: A mix.exs without read permission is refused
    Given canon-rules-refuses-an-unreadable-folder: a folder with the file "go.mod" containing "module example.com/demo"
    And canon-rules-refuses-an-unreadable-folder: a folder with the file "mix.exs" containing "defmodule Demo.MixProject do end"
    And canon-rules-refuses-an-unreadable-folder: "mix.exs" in the folder has no read permission
    When canon-rules-refuses-an-unreadable-folder: I run rules with the folder for the phase "build"
    Then canon-rules-refuses-an-unreadable-folder: it exits 2 with nothing on standard output and one line on standard error naming "mix.exs" below the given path and "permission denied"

  Scenario Outline: Every other file that decides the rules is refused when it cannot be read
    Given canon-rules-refuses-an-unreadable-folder: a folder with the file "go.mod" containing "module example.com/demo"
    And canon-rules-refuses-an-unreadable-folder: a folder with the file "<file>" containing "<content>"
    And canon-rules-refuses-an-unreadable-folder: "<file>" in the folder has no read permission
    When canon-rules-refuses-an-unreadable-folder: I run rules with the folder for the phase "build"
    Then canon-rules-refuses-an-unreadable-folder: it exits 2 with nothing on standard output and one line on standard error naming "<file>" below the given path and "permission denied"

    Examples:
      | file | content |
      | cli/go.mod | module example.com/cli |
      | package.json | {} |
      | web/package.json | {} |
      | project.yml | targets: |
      | Demo.xcodeproj/project.pbxproj | // project |
      | scripts/cucumber-tools.sh | npm install @cucumber/cucumber |
      | scripts/check-cucumber.js | require('@cucumber/cucumber') |

  Scenario: A subfolder without read permission is refused
    Given canon-rules-refuses-an-unreadable-folder: a folder with the file "go.mod" containing "module example.com/demo"
    And canon-rules-refuses-an-unreadable-folder: the subfolder "lib/private"
    And canon-rules-refuses-an-unreadable-folder: "lib/private" in the folder has no read permission
    When canon-rules-refuses-an-unreadable-folder: I run rules with the folder for the phase "build"
    Then canon-rules-refuses-an-unreadable-folder: it exits 2 with nothing on standard output and one line on standard error naming "lib/private" below the given path and "permission denied"

  Scenario: The message names the path through the link that was given
    Given canon-rules-refuses-an-unreadable-folder: a folder with the file "mix.exs" containing "defmodule Demo.MixProject do end"
    And canon-rules-refuses-an-unreadable-folder: "mix.exs" in the folder has no read permission
    When canon-rules-refuses-an-unreadable-folder: I run rules with a symbolic link to the folder for the phase "build"
    Then canon-rules-refuses-an-unreadable-folder: it exits 2 with nothing on standard output and one line on standard error naming "mix.exs" below the given path and "permission denied"

  Scenario: Folders the search skips may be unreadable
    Given canon-rules-refuses-an-unreadable-folder: a folder with the file "mix.exs" containing "defmodule Demo.MixProject do end"
    And canon-rules-refuses-an-unreadable-folder: a folder with the file "web/package.json" containing "{}"
    And canon-rules-refuses-an-unreadable-folder: the subfolder "_build"
    And canon-rules-refuses-an-unreadable-folder: the subfolder "deps"
    And canon-rules-refuses-an-unreadable-folder: the subfolder ".git"
    And canon-rules-refuses-an-unreadable-folder: the subfolder ".kogen/local"
    And canon-rules-refuses-an-unreadable-folder: the subfolder "web/node_modules"
    And canon-rules-refuses-an-unreadable-folder: "_build" in the folder has no read permission
    And canon-rules-refuses-an-unreadable-folder: "deps" in the folder has no read permission
    And canon-rules-refuses-an-unreadable-folder: ".git" in the folder has no read permission
    And canon-rules-refuses-an-unreadable-folder: ".kogen/local" in the folder has no read permission
    And canon-rules-refuses-an-unreadable-folder: "web/node_modules" in the folder has no read permission
    When canon-rules-refuses-an-unreadable-folder: I run rules with the folder for the phase "build"
    Then canon-rules-refuses-an-unreadable-folder: it exits 0 with nothing on standard error and 24103 bytes on standard output with the SHA-256 "a019756161d5efa5906ac66693f95f0174bd52ea631ec9f0675399a680c9d460"

  Scenario Outline: A readable folder keeps its answer in every phase
    Given canon-rules-refuses-an-unreadable-folder: a folder with the file "<file>" containing "<content>"
    When canon-rules-refuses-an-unreadable-folder: I run rules with the folder for the phase "<phase>"
    Then canon-rules-refuses-an-unreadable-folder: it exits 0 with nothing on standard error and <bytes> bytes on standard output with the SHA-256 "<sha>"

    Examples:
      | file | content | phase | bytes | sha |
      | mix.exs | defmodule Demo.MixProject do end | build | 24103 | a019756161d5efa5906ac66693f95f0174bd52ea631ec9f0675399a680c9d460 |
      | mix.exs | defmodule Demo.MixProject do end | review | 7606 | bca5a6637d1045277656ae270c0836d073305c0cd441ccbfeacfcc8dbe17d509 |
      | mix.exs | defmodule Demo.MixProject do end | doctor | 31709 | fd18950216b98c6e4b487fa1ebce4c33d0f3f7c0b66e18a76fb3cdbbe6f9f65f |
      | go.mod | module example.com/demo | build | 9519 | fdc11aed165ce44de4548f3246c334c7da7d4320863231fa8731e00394733d36 |
      | go.mod | module example.com/demo | review | 5355 | 27a778a2b8e603f4219b0814b4c7cd442c659ea41eacb8d235a4cc0b5823a6ab |
      | go.mod | module example.com/demo | doctor | 14709 | a43d718b1b9144659d4f9dd6c6a36d6a7c208561820fa5f95bc481a0fee35873 |

  Scenario: A package.json that is not valid JSON keeps its answer
    Given canon-rules-refuses-an-unreadable-folder: a folder with the file "package.json" containing "{"
    When canon-rules-refuses-an-unreadable-folder: I run rules with the folder for the phase "build"
    Then canon-rules-refuses-an-unreadable-folder: it exits 0 with nothing on standard error and 7148 bytes on standard output with the SHA-256 "75f946010e41267f4b131ab58d56c41cd67159835f4874961dbfac6723c86e2e"

  Scenario Outline: An empty folder still prints nothing in every phase
    Given canon-rules-refuses-an-unreadable-folder: an empty folder
    When canon-rules-refuses-an-unreadable-folder: I run rules with the folder for the phase "<phase>"
    Then canon-rules-refuses-an-unreadable-folder: it exits 0 with nothing on standard error and 0 bytes on standard output with the SHA-256 "e3b0c44298fc1c149afbf4c8996fb92427ae41e4649b934ca495991b7852b855"

    Examples:
      | phase |
      | build |
      | review |
      | doctor |

  Scenario: The README says when the command exits 2
    Then canon-rules-refuses-an-unreadable-folder: the README paragraph with "exits 2" also says "cannot be read"

  Scenario: The repository's own checks pass
    Then canon-rules-refuses-an-unreadable-folder: make check passes in the repository
