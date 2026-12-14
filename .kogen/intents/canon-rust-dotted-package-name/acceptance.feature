Feature: Recognize dotted Cargo package names

  Background:
    Given canon-rust-dotted-package-name: a repository file "main.rs" containing:
      ```
      const ENDPOINT: &str = "https://api.openai.com/v1";
      ```

  Scenario Outline: Report a root dotted name with <form>
    Given canon-rust-dotted-package-name: a repository file "Cargo.toml" containing:
      ```
      <assignment>
      ```
    When canon-rust-dotted-package-name: I run kogen-canon check on the repository
    Then canon-rust-dotted-package-name: check exits 1 with empty stderr and stdout:
      ```
      go-direct-provider-api main.rs:1 direct model provider API or key reference
      go-direct-provider-api: 1
      ```

    Examples:
      | form                      | assignment                               |
      | bare segments             | package.name = "kogen-context"           |
      | double-quoted package     | "package".name = "kogen-context"         |
      | single-quoted package     | 'package'.name = 'kogen-context'         |
      | double-quoted name        | package."name" = "kogen-context"         |
      | single-quoted name        | package.'name' = 'kogen-context'         |
      | two double-quoted segments | "package" . "name"= 'kogen'             |
      | two single-quoted segments | 'package'. 'name' ="kogen"              |
      | mixed basic and literal   | "package" .'name' = "kogen-context"      |
      | mixed literal and basic   | 'package' ."name"="kogen-context"        |

  Scenario Outline: Report a root dotted name with <form> multiline value
    Given canon-rust-dotted-package-name: a repository file "Cargo.toml" containing:
      ```
      <key> = <delimiter>
      <crate><delimiter>
      ```
    When canon-rust-dotted-package-name: I run kogen-canon check on the repository
    Then canon-rust-dotted-package-name: check exits 1 with empty stderr and stdout:
      ```
      go-direct-provider-api main.rs:1 direct model provider API or key reference
      go-direct-provider-api: 1
      ```

    Examples:
      | form             | key                | delimiter | crate         |
      | a bare basic     | package.name       | """       | kogen-context |
      | a bare literal   | package.name       | '''       | kogen         |
      | a quoted basic   | "package" . 'name' | """       | kogen         |
      | a quoted literal | 'package' . "name" | '''       | kogen-context |

  Scenario Outline: Exclude a root dotted name with <form>
    Given canon-rust-dotted-package-name: a repository file "Cargo.toml" containing:
      ```
      <assignment>
      ```
    When canon-rust-dotted-package-name: I run kogen-canon check on the repository
    Then canon-rust-dotted-package-name: check exits 0 with empty stderr and stdout:
      ```
      ```

    Examples:
      | form                  | assignment                            |
      | a bare executor key   | package.name = "kogen-executor"       |
      | a quoted executor key | 'package'."name" = '''kogen-executor''' |
      | a bare non-Kogen key  | package.name = 'my-app'               |
      | a quoted non-Kogen key | "package".'name' = """kogenic"""    |

  Scenario Outline: Ignore a dotted name inside <table>
    Given canon-rust-dotted-package-name: a repository file "Cargo.toml" containing:
      ```
      <table>
      <assignment>
      ```
    When canon-rust-dotted-package-name: I run kogen-canon check on the repository
    Then canon-rust-dotted-package-name: check exits 0 with empty stderr and stdout:
      ```
      ```

    Examples:
      | table          | assignment                                 |
      | [dependencies] | package.name = "kogen-context"             |
      | [[bin]]        | 'package'."name" = '''kogen-context'''      |
      | [package]      | "package".'name' = 'kogen-context'         |
