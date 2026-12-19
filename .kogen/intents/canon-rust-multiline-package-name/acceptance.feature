Feature: Recognize multi-line-delimited Rust package names in direct provider checks
  This feature runs the actual kogen-canon check command on local synthetic repositories whose files only contain literal text.

  Scenario Outline: A Rust Kogen component with a provider reference is reported whichever string syntax its package name uses
    Given canon-rust-multiline-package-name: a repository file "Cargo.toml" containing:
      ```
      [package]
      <name_line>
      version = "0.1.0"
      ```
    And canon-rust-multiline-package-name: a repository file "src/lib.rs" containing:
      ```
      pub const URL: &str = "https://api.openai.com/v1";
      ```
    When canon-rust-multiline-package-name: I run the check command
    Then canon-rust-multiline-package-name: the standard output is exactly:
      ```
      go-direct-provider-api src/lib.rs:1 direct model provider API or key reference
      go-direct-provider-api: 1
      ```
    And canon-rust-multiline-package-name: the exit code is 1

    Examples:
      | name_line                              |
      | name = "kogen-context"                 |
