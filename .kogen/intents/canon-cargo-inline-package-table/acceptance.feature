Feature: Recognize inline Cargo package names

  Scenario Outline: Report a component with <form>
    Given canon-cargo-inline-package-table: a Rust crate whose Cargo.toml contains:
      """
      <manifest>
      """
    When canon-cargo-inline-package-table: I run kogen-canon check on the crate
    Then canon-cargo-inline-package-table: check exits 1 with empty stderr and stdout:
      """
      go-direct-provider-api src/main.rs:1 direct model provider API or key reference
      go-direct-provider-api: 1
      """

    Examples:
      | form                | manifest                                                                |
      | bare keys           | package = { name = "kogen-context", version = "0.1.0" }                 |
      | an edition          | package = { name = "kogen-context", version = "0.1.0", edition = "2021" } |
      | double-quoted keys  | "package" = { "name" = "kogen-context", version = "0.1.0" }              |
      | single-quoted keys  | 'package' = { 'name' = 'kogen-context', version = "0.1.0" }              |
      | name after version  | package = { version = "0.1.0", "name" = 'kogen-context' }                |

  Scenario Outline: Exclude an inline package naming <form>
    Given canon-cargo-inline-package-table: a Rust crate whose Cargo.toml contains:
      """
      <manifest>
      """
    When canon-cargo-inline-package-table: I run kogen-canon check on the crate
    Then canon-cargo-inline-package-table: check exits 0 with empty stderr and stdout:
      """
      """

    Examples:
      | form                     | manifest                                                                                             |
      | the executor, bare keys  | package = { name = "kogen-executor", version = "0.1.0" }                                             |
      | the executor, double keys | "package" = { "name" = "kogen-executor", version = "0.1.0" }                                          |
      | the executor, single keys | 'package' = { 'name' = 'kogen-executor', version = "0.1.0" }                                          |
      | another crate, bare keys | package = { name = "my-app", version = "0.1.0" }                                                     |
      | another crate, double keys | "package" = { description = 'Example: name = "kogen-context"', "name" = "my-app", version = "0.1.0" } |
      | another crate, single keys | 'package' = { 'name' = 'my-app', version = "0.1.0" }                                                  |

  Scenario: Ignore an inline package inside another table
    Given canon-cargo-inline-package-table: a Rust crate whose Cargo.toml contains:
      """
      [dependencies]
      package = { name = "kogen-context", version = "0.1.0" }
      """
    When canon-cargo-inline-package-table: I run kogen-canon check on the crate
    Then canon-cargo-inline-package-table: check exits 0 with empty stderr and stdout:
      """
      """
