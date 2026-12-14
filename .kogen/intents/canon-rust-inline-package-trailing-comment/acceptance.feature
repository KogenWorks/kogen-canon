Feature: Ignore comments in inline Cargo package tables

  Scenario Outline: Report a component with <form>
    Given canon-rust-inline-package-trailing-comment: a Rust crate whose Cargo.toml contains:
      """
      <manifest>
      """
    When canon-rust-inline-package-trailing-comment: I run kogen-canon check on the crate
    Then canon-rust-inline-package-trailing-comment: check exits 1 with empty stderr and stdout:
      """
      go-direct-provider-api src/main.rs:1 direct model provider API or key reference
      go-direct-provider-api: 1
      """

    Examples:
      | form                               | manifest                                                                       |
      | a trailing comment before the brace | package = {\n  name = "kogen-context" # crate name\n}                            |
      | a trailing comment before the comma | package = {\n  name = "kogen-context" # crate name\n  , version = "0.1.0"\n}    |
      | a leading comment                  | package = {\n  # } , these delimiters are only text\n  name = "kogen-context"\n} |
      | a hash in a double-quoted name      | package = { name = "kogen-executor#" }                                          |
      | a hash in a single-quoted name      | package = { name = 'kogen-executor#' }                                          |
      | a hash in a multiline basic name    | package = { name = """\nkogen-executor#""" }                                   |
      | a hash in a multiline literal name  | package = { name = '''\nkogen-executor#''' }                                    |

  Scenario Outline: Exclude an inline package with <form>
    Given canon-rust-inline-package-trailing-comment: a Rust crate whose Cargo.toml contains:
      """
      <manifest>
      """
    When canon-rust-inline-package-trailing-comment: I run kogen-canon check on the crate
    Then canon-rust-inline-package-trailing-comment: check exits 0 with empty stderr and stdout:
      """
      """

    Examples:
      | form                 | manifest                                                              |
      | a non-Kogen name     | package = {\n  name = "my-app" # crate name\n}                          |
      | a commented-out name | package = {\n  # name = "kogen-context",\n  version = "0.1.0"\n}        |
