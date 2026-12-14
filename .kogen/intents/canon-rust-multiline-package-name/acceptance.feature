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
      | name = """kogen-context"""             |
      | name = '''kogen-context'''             |
      | name = """kogen-context""" # crate     |
      | name = '''kogen-context''' # crate     |
      | name = """kogen"""                     |
      | name = "kogen-context"                 |
      | name = 'kogen-context'                 |

  Scenario Outline: A Rust package that is not a checked Kogen component produces no output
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
    Then canon-rust-multiline-package-name: there is no standard output
    And canon-rust-multiline-package-name: the exit code is 0

    Examples:
      | name_line                       |
      | name = """kogen-executor"""     |
      | name = '''kogen-executor'''     |
      | name = """my-app"""             |
      | name = '''my-app'''             |
      | name = """kogenic"""            |

  Scenario: Only a package name in the package table decides whether a Rust package is a Kogen component
    Given canon-rust-multiline-package-name: a repository file "Cargo.toml" containing:
      ```
      [package]
      name = '''my-app'''
      version = "0.1.0"

      [[bin]]
      name = '''kogen-tool'''
      path = "src/main.rs"
      ```
    And canon-rust-multiline-package-name: a repository file "src/main.rs" containing:
      ```
      const KEY: &str = "OPENAI_API_KEY";
      ```
    When canon-rust-multiline-package-name: I run the check command
    Then canon-rust-multiline-package-name: there is no standard output
    And canon-rust-multiline-package-name: the exit code is 0
