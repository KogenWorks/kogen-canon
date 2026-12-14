Feature: Ignore section text inside multiline Cargo strings

  Background:
    Given canon-rust-toml-multiline-section: a repository file "src/lib.rs" containing:
      ```
      fn main() { let _ = "api.openai.com"; }
      ```

  Scenario Outline: Recognize the package after a multiline <form> description
    Given canon-rust-toml-multiline-section: a repository file "Cargo.toml" containing:
      ```
      [package]
      description = <delimiter>
      [dependencies]
      <delimiter>
      name = "kogen-context"
      ```
    When canon-rust-toml-multiline-section: I run kogen-canon check on the repository
    Then canon-rust-toml-multiline-section: check exits 1 with empty stderr and this stdout:
      ```
      go-direct-provider-api src/lib.rs:1 direct model provider API or key reference
      go-direct-provider-api: 1
      ```

    Examples:
      | form    | delimiter |
      | basic   | """       |
      | literal | '''       |

  Scenario: Skip header text in another key after an escaped quote
    Given canon-rust-toml-multiline-section: a repository file "Cargo.toml" containing:
      ```
      [package]
      version = """
      \"""
      [section]
      """
      name = "kogen-context"
      ```
    When canon-rust-toml-multiline-section: I run kogen-canon check on the repository
    Then canon-rust-toml-multiline-section: check exits 1 with empty stderr and this stdout:
      ```
      go-direct-provider-api src/lib.rs:1 direct model provider API or key reference
      go-direct-provider-api: 1
      ```

  Scenario: Respect a real dependencies header
    Given canon-rust-toml-multiline-section: a repository file "Cargo.toml" containing:
      ```
      [package]
      description = """
      [section]
      """
      [dependencies] # actual header
      name = "kogen-context"
      ```
    When canon-rust-toml-multiline-section: I run kogen-canon check on the repository
    Then canon-rust-toml-multiline-section: check exits 0 with empty stderr and stdout

  Scenario: Do not enter the package at header text inside a string
    Given canon-rust-toml-multiline-section: a repository file "Cargo.toml" containing:
      ```
      [[bin]]
      description = '''
      [package]
      '''
      name = "kogen-context"
      ```
    When canon-rust-toml-multiline-section: I run kogen-canon check on the repository
    Then canon-rust-toml-multiline-section: check exits 0 with empty stderr and stdout
