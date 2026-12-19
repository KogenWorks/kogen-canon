Feature: Recognize Rust Kogen packages in quoted tables and continued names

  Background:
    Given canon-rust-toml-quoted-pkg-cont: a repository file "src/main.rs" containing:
      ```
      fn main() { let _ = "api.openai.com"; }
      ```

  Scenario Outline: Report a Kogen package under a <form> header
    Given canon-rust-toml-quoted-pkg-cont: a repository file "Cargo.toml" containing:
      ```
      <header>
      name = "kogen-context"
      ```
    When canon-rust-toml-quoted-pkg-cont: I run kogen-canon check on the repository
    Then canon-rust-toml-quoted-pkg-cont: check exits 1 with empty stderr and this stdout:
      ```
      go-direct-provider-api src/main.rs:1 direct model provider API or key reference
      go-direct-provider-api: 1
      ```

    Examples:
      | form                                | header                |
      | bare                                | [package]             |
