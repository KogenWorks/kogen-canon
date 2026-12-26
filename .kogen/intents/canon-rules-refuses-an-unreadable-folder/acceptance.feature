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
    Then canon-rules-refuses-an-unreadable-folder: it exits 0 with nothing on standard error and 25617 bytes on standard output with the SHA-256 "71bf83aa81f46888518b5285249efe7f537a1b5c8221a08e1389178f3c300fc7"

  Scenario Outline: A readable folder keeps its answer in every phase
    Given canon-rules-refuses-an-unreadable-folder: a folder with the file "<file>" containing "<content>"
    When canon-rules-refuses-an-unreadable-folder: I run rules with the folder for the phase "<phase>"
    Then canon-rules-refuses-an-unreadable-folder: it exits 0 with nothing on standard error and <bytes> bytes on standard output with the SHA-256 "<sha>"

    Examples:
      | file | content | phase | bytes | sha |
      | mix.exs | defmodule Demo.MixProject do end | build | 25617 | 71bf83aa81f46888518b5285249efe7f537a1b5c8221a08e1389178f3c300fc7 |
      | mix.exs | defmodule Demo.MixProject do end | review | 7606 | bca5a6637d1045277656ae270c0836d073305c0cd441ccbfeacfcc8dbe17d509 |
      | mix.exs | defmodule Demo.MixProject do end | doctor | 33785 | 1ce28f5ce4a9b298509d792fa80227312e1b07bcdf9b6239d5c1d53bc13f1ee8 |
      | go.mod | module example.com/demo | build | 11033 | 865eff8b49dccaad25e2960718be85cf17c833256f628ed8c14a3cd44ad3cc1e |
      | go.mod | module example.com/demo | review | 5355 | 27a778a2b8e603f4219b0814b4c7cd442c659ea41eacb8d235a4cc0b5823a6ab |
      | go.mod | module example.com/demo | doctor | 16785 | 8c0e745362243482751fd84f440df0126b0f17f7dae5dac5f46bb2c78d054f0b |

  Scenario: A package.json that is not valid JSON keeps its answer
    Given canon-rules-refuses-an-unreadable-folder: a folder with the file "package.json" containing "{"
    When canon-rules-refuses-an-unreadable-folder: I run rules with the folder for the phase "build"
    Then canon-rules-refuses-an-unreadable-folder: it exits 0 with nothing on standard error and 8662 bytes on standard output with the SHA-256 "c4cb8eaeae5baff68c1a86b5142db30463c847f63cff6960019812d30578e0b1"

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
