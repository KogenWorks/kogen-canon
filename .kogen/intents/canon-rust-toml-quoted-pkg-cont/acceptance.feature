Feature: Recognize Rust Kogen packages in quoted tables and continued names

  The reported multiline value form is `name = """..."""`.
  The regression fixtures preserve these reported inputs (escape notation):
  `["package"]\nname = "kogen-context"\n`
  `[package]\nname = """\\\nkogen-context"""\n`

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
      | double-quoted                       | ["package"]           |
      | single-quoted                       | ['package']           |
      | spaced and commented double-quoted  | [ "package" ] # crate |
      | spaced and commented single-quoted  | [ 'package' ] # crate |

  Scenario: Join a continued multiline basic name
    Given canon-rust-toml-quoted-pkg-cont: a repository file "Cargo.toml" containing:
      ```
      [package]
      name = """\
      kogen-context"""
      ```
    When canon-rust-toml-quoted-pkg-cont: I run kogen-canon check on the repository
    Then canon-rust-toml-quoted-pkg-cont: check exits 1 with empty stderr and this stdout:
      ```
      go-direct-provider-api src/main.rs:1 direct model provider API or key reference
      go-direct-provider-api: 1
      ```

  Scenario: Join continued name fragments across padded CRLF lines
    Given canon-rust-toml-quoted-pkg-cont: a repository file "Cargo.toml" with these JSON-encoded bytes:
      ```
      "[package]\r\nname = \"\"\"ko\\ \t\r\n \t\r\n\tgen-context\\ \t\r\n   \"\"\"\r\n"
      ```
    When canon-rust-toml-quoted-pkg-cont: I run kogen-canon check on the repository
    Then canon-rust-toml-quoted-pkg-cont: check exits 1 with empty stderr and this stdout:
      ```
      go-direct-provider-api src/main.rs:1 direct model provider API or key reference
      go-direct-provider-api: 1
      ```

  Scenario Outline: Keep the continued <name> package silent
    Given canon-rust-toml-quoted-pkg-cont: a repository file "Cargo.toml" containing:
      ```
      ["package"]
      name = """<prefix>\
      <suffix>"""
      ```
    When canon-rust-toml-quoted-pkg-cont: I run kogen-canon check on the repository
    Then canon-rust-toml-quoted-pkg-cont: check exits 0 with empty stderr and stdout

    Examples:
      | name           | prefix | suffix   |
      | kogen-executor | kogen- | executor |
      | my-app         | my-    | app      |
