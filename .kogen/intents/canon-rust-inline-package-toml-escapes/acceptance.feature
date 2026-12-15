Feature: Decode inline Cargo package names as TOML basic strings
  This feature observes Rust component classification through the local direct-provider check.

  Scenario Outline: Reject a non-TOML escape in <case>
    Given canon-rust-inline-package-toml-escapes: a Rust crate with this Cargo.toml:
      ```
      <manifest>
      ```
    When canon-rust-inline-package-toml-escapes: I run kogen-canon check on the crate
    Then canon-rust-inline-package-toml-escapes: check exits 0 with empty stdout and stderr

    Examples:
      | case                             | manifest                                             |
      | a package table                  | [package]\nname = "kogen\\055context"                 |
      | a single-line inline octal name  | package = { name = "kogen\\055context" }              |
      | a multiline inline octal name    | package = { name = """kogen\\055context""" }          |
      | a single-line inline bell name   | package = { name = "kogen-\\a" }                      |
      | a multiline inline bell name     | package = { name = """kogen-\\a""" }                  |
      | a single-line inline vtab name   | package = { name = "kogen-\\v" }                      |
      | a multiline inline vtab name     | package = { name = """kogen-\\v""" }                  |

  Scenario Outline: Recognize a basic name with <case>
    Given canon-rust-inline-package-toml-escapes: a Rust crate with this Cargo.toml:
      ```
      <manifest>
      ```
    When canon-rust-inline-package-toml-escapes: I run kogen-canon check on the crate
    Then canon-rust-inline-package-toml-escapes: check exits 1 with empty stderr and this stdout:
      ```
      go-direct-provider-api src/main.rs:1 direct model provider API or key reference
      go-direct-provider-api: 1
      ```

    Examples:
      | case                               | manifest                                             |
      | escape e in a package table         | [package]\nname = "kogen-\\e"                         |
      | single-line inline escape e         | package = { name = "kogen-\\e" }                      |
      | multiline inline escape e           | package = { name = """kogen-\\e""" }                  |
      | Unicode in a package table          | [package]\nname = "kogen\\u002dcontext"               |
      | single-line inline Unicode          | package = { name = "kogen\\u002dcontext" }            |
      | multiline inline Unicode            | package = { name = """kogen\\u002dcontext""" }        |
      | hex in a package table              | [package]\nname = "kogen\\x2dcontext"                 |
      | single-line inline hex              | package = { name = "kogen\\x2dcontext" }              |
      | multiline inline hex                | package = { name = """kogen\\x2dcontext""" }          |
      | escaped backslash in a package table| [package]\nname = "kogen-\\\\executor"                 |
      | single-line inline escaped backslash| package = { name = "kogen-\\\\executor" }              |
      | multiline inline escaped backslash  | package = { name = """kogen-\\\\executor""" }          |
      | escaped quote in a package table    | [package]\nname = "kogen-\\"executor"                 |
      | single-line inline escaped quote    | package = { name = "kogen-\\"executor" }              |
      | multiline inline escaped quote      | package = { name = """kogen-\\"executor""" }          |

  Scenario Outline: Keep the inline <form> name literal
    Given canon-rust-inline-package-toml-escapes: a Rust crate with this Cargo.toml:
      ```
      package = { name = <quoted> }
      ```
    When canon-rust-inline-package-toml-escapes: I run kogen-canon check on the crate
    Then canon-rust-inline-package-toml-escapes: check exits 0 with empty stdout and stderr

    Examples:
      | form          | quoted                       |
      | single-quoted | 'kogen\\u002dcontext'         |
      | triple-quoted | '''kogen\\u002dcontext'''     |

  Scenario: Join a multiline inline basic name across a continuation
    Given canon-rust-inline-package-toml-escapes: a Rust crate with this Cargo.toml:
      ```
      package = { name = """ko\

          gen-context""" }
      ```
    When canon-rust-inline-package-toml-escapes: I run kogen-canon check on the crate
    Then canon-rust-inline-package-toml-escapes: check exits 1 with empty stderr and this stdout:
      ```
      go-direct-provider-api src/main.rs:1 direct model provider API or key reference
      go-direct-provider-api: 1
      ```

  Scenario: Keep an escaped backslash before a multiline newline
    Given canon-rust-inline-package-toml-escapes: a Rust crate with this Cargo.toml:
      ```
      package = { name = """ko\\
      gen-context""" }
      ```
    When canon-rust-inline-package-toml-escapes: I run kogen-canon check on the crate
    Then canon-rust-inline-package-toml-escapes: check exits 0 with empty stdout and stderr
