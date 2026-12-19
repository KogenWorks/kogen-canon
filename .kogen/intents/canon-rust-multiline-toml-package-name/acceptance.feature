Feature: Recognize Rust package names spanning TOML lines

  Background:
    Given canon-rust-multiline-toml-package-name: a repository file "src/main.rs" containing:
      ```
      fn main() { let _ = "api.openai.com"; }
      ```

  Scenario: Report the single-line reproduction counterpart
    Given canon-rust-multiline-toml-package-name: a repository file "Cargo.toml" containing:
      ```
      [package]
      name = "kogen-context"
      version = "0.1.0"
      ```
    When canon-rust-multiline-toml-package-name: I run kogen-canon check on the repository
    Then canon-rust-multiline-toml-package-name: check exits 1 with empty stderr and this stdout:
      ```
      go-direct-provider-api src/main.rs:1 direct model provider API or key reference
      go-direct-provider-api: 1
      ```
