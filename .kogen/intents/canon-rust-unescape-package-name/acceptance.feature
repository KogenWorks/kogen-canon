Feature: Decode basic Rust package names before classification

  This feature replaces the false classification reproduced at 23cc85b for `[package]\nname = "kogen\u002dcanon"\n`.
  The supplied counterexamples are `[package]\nname = "kogen\u002dexecutor"\n` and `[package]\nname = 'kogen\u002dcanon'\n`.

  Scenario Outline: Recognize an escaped package-table name in <form>
    Given canon-rust-unescape-package-name: a Rust crate with this Cargo.toml:
      ```
      [package]
      <assignment>
      ```
    When canon-rust-unescape-package-name: I run kogen-canon check on the crate
    Then canon-rust-unescape-package-name: check exits 1 with empty stderr and this stdout:
      ```
      go-direct-provider-api src/main.rs:1 direct model provider API or key reference
      go-direct-provider-api: 1
      ```

    Examples:
      | form                      | assignment                       |
      | a basic string            | name = "kogen\\u002dcanon"       |
      | a long Unicode escape     | name = "kogen\\U0000002dcanon"   |
      | a same-line triple string | name = """kogen\\u002dcanon"""   |

  Scenario: Recognize an escaped root dotted name
    Given canon-rust-unescape-package-name: a Rust crate with this Cargo.toml:
      ```
      package.name = "kogen\u002dcanon"
      ```
    When canon-rust-unescape-package-name: I run kogen-canon check on the crate
    Then canon-rust-unescape-package-name: check exits 1 with empty stderr and this stdout:
      ```
      go-direct-provider-api src/main.rs:1 direct model provider API or key reference
      go-direct-provider-api: 1
      ```

  Scenario: Recognize an escaped name spanning lines
    Given canon-rust-unescape-package-name: a Rust crate with this Cargo.toml:
      ```
      [package]
      name = """
      kogen\u002dcanon
      """
      ```
    When canon-rust-unescape-package-name: I run kogen-canon check on the crate
    Then canon-rust-unescape-package-name: check exits 1 with empty stderr and this stdout:
      ```
      go-direct-provider-api src/main.rs:1 direct model provider API or key reference
      go-direct-provider-api: 1
      ```

  Scenario Outline: Keep the crate silent for <form>
    Given canon-rust-unescape-package-name: a Rust crate with this Cargo.toml:
      ```
      [package]
      <assignment>
      ```
    When canon-rust-unescape-package-name: I run kogen-canon check on the crate
    Then canon-rust-unescape-package-name: check exits 0 with empty stderr and stdout

    Examples:
      | form                           | assignment                          |
      | the escaped executor name      | name = "kogen\\u002dexecutor"       |
      | a single-quoted literal name   | name = 'kogen\\u002dcanon'          |
      | a triple-quoted literal name   | name = '''kogen\\u002dcanon'''      |
      | an unknown escape              | name = "kogen-\\q"                 |
      | a non-TOML octal escape        | name = "kogen-\\141"               |
      | an incomplete Unicode escape   | name = "kogen-\\u002"              |
      | a malformed triple-string name | name = """kogen-\\q"""             |

  Scenario: Reject a malformed escaped root dotted name
    Given canon-rust-unescape-package-name: a Rust crate with this Cargo.toml:
      ```
      package.name = "kogen-\q"
      ```
    When canon-rust-unescape-package-name: I run kogen-canon check on the crate
    Then canon-rust-unescape-package-name: check exits 0 with empty stderr and stdout
