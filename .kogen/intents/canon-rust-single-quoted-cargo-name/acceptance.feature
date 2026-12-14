Feature: Recognize single-quoted Rust package names in direct provider checks
  This feature runs the actual kogen-canon check command on local synthetic repositories whose files only contain literal text.

  Scenario Outline: A Rust Kogen component with a provider reference is reported whichever quote style its package name uses
    Given canon-rust-single-quoted-cargo-name: a repository file "Cargo.toml" containing:
      """
      [package]
      <name_line>
      version = "0.1.0"
      """
    And canon-rust-single-quoted-cargo-name: a repository file "src/lib.rs" containing:
      """
      pub const URL: &str = "https://api.openai.com/v1";
      """
    When canon-rust-single-quoted-cargo-name: I run the check command
    Then canon-rust-single-quoted-cargo-name: the standard output is exactly:
      """
      go-direct-provider-api src/lib.rs:1 direct model provider API or key reference
      go-direct-provider-api: 1
      """
    And canon-rust-single-quoted-cargo-name: the exit code is 1

    Examples:
      | name_line                  |
      | name = 'kogen-context'     |
      | name = "kogen-context"     |
      | name = 'kogen'             |

  Scenario Outline: A clean Rust Kogen component reports a zero count for the provider check
    Given canon-rust-single-quoted-cargo-name: a repository file "Cargo.toml" containing:
      """
      [package]
      <name_line>
      version = "0.1.0"
      """
    And canon-rust-single-quoted-cargo-name: a repository file "src/lib.rs" containing:
      """
      pub fn run() {}
      """
    When canon-rust-single-quoted-cargo-name: I run the check command
    Then canon-rust-single-quoted-cargo-name: the standard output is exactly:
      """
      go-direct-provider-api: 0
      """
    And canon-rust-single-quoted-cargo-name: the exit code is 0

    Examples:
      | name_line                  |
      | name = 'kogen-context'     |
      | name = "kogen-context"     |

  Scenario Outline: A Rust package that is not a checked Kogen component produces no output
    Given canon-rust-single-quoted-cargo-name: a repository file "Cargo.toml" containing:
      """
      [package]
      <name_line>
      version = "0.1.0"
      """
    And canon-rust-single-quoted-cargo-name: a repository file "src/lib.rs" containing:
      """
      pub const URL: &str = "https://api.openai.com/v1";
      """
    When canon-rust-single-quoted-cargo-name: I run the check command
    Then canon-rust-single-quoted-cargo-name: there is no standard output
    And canon-rust-single-quoted-cargo-name: the exit code is 0

    Examples:
      | name_line                  |
      | name = 'kogen-executor'    |
      | name = "kogen-executor"    |
      | name = 'my-app'            |
      | name = "my-app"            |
      | name = 'kogenic'           |

  Scenario: Only a package name in the package table decides whether a Rust package is a Kogen component
    Given canon-rust-single-quoted-cargo-name: a repository file "Cargo.toml" containing:
      """
      [package]
      name = 'my-app'
      version = "0.1.0"

      [[bin]]
      name = 'kogen-tool'
      path = "src/main.rs"
      """
    And canon-rust-single-quoted-cargo-name: a repository file "src/main.rs" containing:
      """
      const KEY: &str = "OPENAI_API_KEY";
      """
    When canon-rust-single-quoted-cargo-name: I run the check command
    Then canon-rust-single-quoted-cargo-name: there is no standard output
    And canon-rust-single-quoted-cargo-name: the exit code is 0

  Scenario: A repository with Go and Rust Kogen components reports the provider check once
    Given canon-rust-single-quoted-cargo-name: a repository file "go.mod" containing:
      """
      module example.com/kogen-cli

      go 1.22
      """
    And canon-rust-single-quoted-cargo-name: a repository file "rust/Cargo.toml" containing:
      """
      [package]
      name = 'kogen-context'
      version = "0.1.0"
      """
    And canon-rust-single-quoted-cargo-name: a repository file "rust/src/lib.rs" containing:
      """
      pub fn run() {}
      """
    When canon-rust-single-quoted-cargo-name: I run the check command
    Then canon-rust-single-quoted-cargo-name: the output line "go-direct-provider-api: 0" appears 1 time
    And canon-rust-single-quoted-cargo-name: the exit code is 0
