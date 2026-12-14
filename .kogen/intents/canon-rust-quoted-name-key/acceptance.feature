Feature: Recognize quoted Cargo package name keys

  The key forms `"name" = ...` and `'name' = ...` are equivalent to bare `name = ...`.
  The first two examples cover `[package]\n"name" = "kogen-demo"\nversion = "0.1.0"`
  and its `'name' = "kogen-demo"` counterpart.

  Scenario Outline: Report a Kogen crate with a <form> name key and value
    Given canon-rust-quoted-name-key: a repository file "Cargo.toml" containing:
      ```
      [package]
      <key> = <value>
      version = "0.1.0"
      ```
    And canon-rust-quoted-name-key: a repository file "lib.rs" containing:
      ```
      <reference>
      ```
    When canon-rust-quoted-name-key: I run kogen-canon check on the repository
    Then canon-rust-quoted-name-key: check exits 1 with empty stderr and this stdout:
      ```
      go-direct-provider-api lib.rs:1 direct model provider API or key reference
      go-direct-provider-api: 1
      ```

    Examples:
      | form                          | key    | value        | reference                |
      | double-quoted key and basic   | "name" | "kogen-demo" | https://api.openai.com/v1 |
      | single-quoted key and basic   | 'name' | "kogen-demo" | https://api.openai.com/v1 |
      | double-quoted key and literal | "name" | 'kogen-demo' | OPENAI_API_KEY           |
      | single-quoted key and literal | 'name' | 'kogen-demo' | OPENAI_API_KEY           |

  Scenario Outline: Report a Kogen crate with a <form> multiline name
    Given canon-rust-quoted-name-key: a repository file "Cargo.toml" containing:
      ```
      [package]
      <key> = <delimiter>
      kogen-demo<delimiter>
      version = "0.1.0"
      ```
    And canon-rust-quoted-name-key: a repository file "lib.rs" containing:
      ```
      https://api.openai.com/v1
      ```
    When canon-rust-quoted-name-key: I run kogen-canon check on the repository
    Then canon-rust-quoted-name-key: check exits 1 with empty stderr and this stdout:
      ```
      go-direct-provider-api lib.rs:1 direct model provider API or key reference
      go-direct-provider-api: 1
      ```

    Examples:
      | form                          | key    | delimiter |
      | double-quoted key and basic   | "name" | """       |
      | single-quoted key and basic   | 'name' | """       |
      | double-quoted key and literal | "name" | '''       |
      | single-quoted key and literal | 'name' | '''       |

  Scenario Outline: Keep the quoted <crate> package exempt
    Given canon-rust-quoted-name-key: a repository file "Cargo.toml" containing:
      ```
      [package]
      "name" = "<crate>"
      version = "0.1.0"
      ```
    And canon-rust-quoted-name-key: a repository file "lib.rs" containing:
      ```
      https://api.openai.com/v1
      ```
    When canon-rust-quoted-name-key: I run kogen-canon check on the repository
    Then canon-rust-quoted-name-key: check exits 0 with empty stderr and stdout

    Examples:
      | crate          |
      | kogen-executor |
      | my-app         |

  Scenario: Ignore a quoted name outside the package table
    Given canon-rust-quoted-name-key: a repository file "Cargo.toml" containing:
      ```
      [[bin]]
      "name" = "kogen-demo"
      path = "lib.rs"
      [package]
      name = "my-app"
      version = "0.1.0"
      ```
    And canon-rust-quoted-name-key: a repository file "lib.rs" containing:
      ```
      https://api.openai.com/v1
      ```
    When canon-rust-quoted-name-key: I run kogen-canon check on the repository
    Then canon-rust-quoted-name-key: check exits 0 with empty stderr and stdout
