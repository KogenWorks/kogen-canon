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
    Then canon-rules-refuses-an-unreadable-folder: it exits 0 with nothing on standard error and 21026 bytes on standard output with the SHA-256 "29317fff16fed41d3d8491f3d3d78996a8bcf15d1c57a9c60ff582500eca2137"

  Scenario Outline: A readable folder keeps its answer in every phase
    Given canon-rules-refuses-an-unreadable-folder: a folder with the file "<file>" containing "<content>"
    When canon-rules-refuses-an-unreadable-folder: I run rules with the folder for the phase "<phase>"
    Then canon-rules-refuses-an-unreadable-folder: it exits 0 with nothing on standard error and <bytes> bytes on standard output with the SHA-256 "<sha>"

    Examples:
      | file | content | phase | bytes | sha |
      | mix.exs | defmodule Demo.MixProject do end | build | 21026 | 29317fff16fed41d3d8491f3d3d78996a8bcf15d1c57a9c60ff582500eca2137 |
      | mix.exs | defmodule Demo.MixProject do end | review | 6704 | 9c9eb373b1e8d10dc9197a88afd56c33228ae2d3d375a61bf3ddab17c71c24cb |
      | mix.exs | defmodule Demo.MixProject do end | doctor | 27730 | 0a9fc28e8305f3049b1ef9b433547e57dfe552322bd272b271b63c3c54ce7224 |
      | go.mod | module example.com/demo | build | 8188 | 20e94dcb26e23cdb739446e0a8fe217e6e543dd7e6b2d5e2bb2d919a3b06acb1 |
      | go.mod | module example.com/demo | review | 3960 | 3b577d8af34e81259f966e94c32aff260fbc3d1c72dbe1e65def14f2e88e0006 |
      | go.mod | module example.com/demo | doctor | 11983 | 3676a61093704c8ef728368a9f75a13f12a0f5a88974dd51749cc640d2002ebc |

  Scenario: A package.json that is not valid JSON keeps its answer
    Given canon-rules-refuses-an-unreadable-folder: a folder with the file "package.json" containing "{"
    When canon-rules-refuses-an-unreadable-folder: I run rules with the folder for the phase "build"
    Then canon-rules-refuses-an-unreadable-folder: it exits 0 with nothing on standard error and 6613 bytes on standard output with the SHA-256 "f821674f8d0aed962e121fa5159e69eafee7ba9f0885ee91a91007d47f88c0ec"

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
