Feature: Check Rust Kogen components for direct provider access
  This feature runs the actual kogen-canon check command on local synthetic repositories whose files only contain literal text.

  Scenario Outline: A Rust Kogen component with a direct provider endpoint or API key is reported
    Given canon-direct-provider-rust-components: a repository file "Cargo.toml" containing:
      """
      [package]
      name = "<package>"
      version = "0.1.0"
      """
    And canon-direct-provider-rust-components: a repository file "src/main.rs" containing:
      """
      fn main() {
          let url = "https://api.openai.com/v1/responses";
          let key = std::env::var("OPENAI_API_KEY");
      }
      """
    When canon-direct-provider-rust-components: I run the check command
    Then canon-direct-provider-rust-components: the provider findings are exactly:
      | src/main.rs:2 |
      | src/main.rs:3 |
    And canon-direct-provider-rust-components: the exit code is 1

    Examples:
      | package        |
      | kogen-context  |
      | kogen          |
      | kogen-doctor   |

  Scenario Outline: A Rust package that is not a checked Kogen component is not reported
    Given canon-direct-provider-rust-components: a repository file "Cargo.toml" containing:
      """
      [package]
      name = "<package>"
      version = "0.1.0"
      """
    And canon-direct-provider-rust-components: a repository file "src/main.rs" containing:
      """
      fn main() {
          let url = "https://api.openai.com/v1/responses";
          let key = std::env::var("OPENAI_API_KEY");
      }
      """
    When canon-direct-provider-rust-components: I run the check command
    Then canon-direct-provider-rust-components: there are no provider findings
    And canon-direct-provider-rust-components: the exit code is 0

    Examples:
      | package         |
      | my-app          |
      | kogen-executor  |
      | kogenic         |

  Scenario: A clean Rust Kogen component passes
    Given canon-direct-provider-rust-components: a repository file "Cargo.toml" containing:
      """
      [package]
      name = "kogen-context"
      version = "0.1.0"
      """
    And canon-direct-provider-rust-components: a repository file "src/main.rs" containing:
      """
      fn main() {
          println!("hello");
      }
      """
    When canon-direct-provider-rust-components: I run the check command
    Then canon-direct-provider-rust-components: there are no provider findings
    And canon-direct-provider-rust-components: the exit code is 0

  Scenario: Only the package name decides whether a Rust package is a Kogen component
    Given canon-direct-provider-rust-components: a repository file "Cargo.toml" containing:
      """
      [package]
      name = "my-app"
      version = "0.1.0"

      [[bin]]
      name = "kogen-tool"
      path = "src/main.rs"
      """
    And canon-direct-provider-rust-components: a repository file "src/main.rs" containing:
      """
      fn main() {
          let key = std::env::var("OPENAI_API_KEY");
      }
      """
    When canon-direct-provider-rust-components: I run the check command
    Then canon-direct-provider-rust-components: there are no provider findings
    And canon-direct-provider-rust-components: the exit code is 0

  Scenario: Rust integration tests of a Kogen component are not reported
    Given canon-direct-provider-rust-components: a repository file "Cargo.toml" containing:
      """
      [package]
      name = "kogen-context"
      version = "0.1.0"
      """
    And canon-direct-provider-rust-components: a repository file "src/lib.rs" containing:
      """
      pub fn run() {}
      """
    And canon-direct-provider-rust-components: a repository file "tests/api.rs" containing:
      """
      const KEY: &str = "OPENAI_API_KEY";
      """
    When canon-direct-provider-rust-components: I run the check command
    Then canon-direct-provider-rust-components: there are no provider findings
    And canon-direct-provider-rust-components: the exit code is 0

  Scenario: The closest Cargo.toml decides in nested Rust packages
    Given canon-direct-provider-rust-components: a repository file "Cargo.toml" containing:
      """
      [package]
      name = "kogen-context"
      version = "0.1.0"
      """
    And canon-direct-provider-rust-components: a repository file "src/main.rs" containing:
      """
      const KEY: &str = "OPENAI_API_KEY";
      """
    And canon-direct-provider-rust-components: a repository file "sample/Cargo.toml" containing:
      """
      [package]
      name = "my-app"
      version = "0.1.0"
      """
    And canon-direct-provider-rust-components: a repository file "sample/src/main.rs" containing:
      """
      const KEY: &str = "OPENAI_API_KEY";
      """
    And canon-direct-provider-rust-components: a repository file "tool/Cargo.toml" containing:
      """
      [package]
      name = "kogen-verify"
      version = "0.1.0"
      """
    And canon-direct-provider-rust-components: a repository file "tool/src/main.rs" containing:
      """
      const HOST: &str = "https://api.anthropic.com";
      """
    When canon-direct-provider-rust-components: I run the check command
    Then canon-direct-provider-rust-components: the provider findings are exactly:
      | src/main.rs:1 |
      | tool/src/main.rs:1 |
    And canon-direct-provider-rust-components: the exit code is 1
