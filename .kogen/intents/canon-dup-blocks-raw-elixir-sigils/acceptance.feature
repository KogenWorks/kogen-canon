Feature: Recognize raw Elixir sigil endings in duplicate scans
  This feature covers normalizedLines(..., false).

  Historical problem report: In `duplicate_blocks.go`, `normalizedLines` (lines 55-92) treats `\` as an escape inside all Elixir sigils because it sets `escaped = true` whenever `quote != '`'`. Uppercase Elixir sigils (`~S`, `~C`, `~R`, `~W`, etc.) are raw and do not interpret backslash escapes, so a raw sigil ending with a literal backslash swallows its closing delimiter and leaves `quote` open across subsequent lines. Reproduced on `kogen-canon` `main` (`go test -v -run TestReproCanonBugs .`): `normalizedLines("x = ~S\"path\\\"\n# comment here\ny = 1\n", false)` returned `[{text:x = ~S"path\" line:1} {text:# comment here line:2} {text:y = 1 line:3}]` instead of stripping `# comment here`.

  Scenario Outline: A raw sigil closes before a following comment
    Given canon-dup-blocks-raw-elixir-sigils: this Elixir source:
      """
      x = <sigil>
      # comment here
      y = 1
      """
    When canon-dup-blocks-raw-elixir-sigils: I normalize the Elixir source
    Then canon-dup-blocks-raw-elixir-sigils: the numbered normalized lines are exactly:
      """
      1 x = <sigil>
      3 y = 1
      """

    Examples:
      | sigil       |
      | ~S"path\\"  |
      | ~R/dir\\/   |
      | ~C'a\\'     |

  Scenario: Lowercase sigils still escape delimiters around a raw sigil
    Given canon-dup-blocks-raw-elixir-sigils: this Elixir source:
      """
      x = ~s"a\"b"
      y = ~s"a\"#b" # outside
      z = ~S"path\" # outside
      w = ~s"a\"#c" # outside
      """
    When canon-dup-blocks-raw-elixir-sigils: I normalize the Elixir source
    Then canon-dup-blocks-raw-elixir-sigils: the numbered normalized lines are exactly:
      """
      1 x = ~s"a\"b"
      2 y = ~s"a\"#b"
      3 z = ~S"path\"
      4 w = ~s"a\"#c"
      """

  Scenario: The check finds duplicates after a raw sigil
    Given canon-dup-blocks-raw-elixir-sigils: the repository file "mix.exs" contains:
      """
      defmodule Sample.MixProject do
        use Mix.Project
        def project, do: [app: :sample, version: "0.1.0"]
      end
      """
    And canon-dup-blocks-raw-elixir-sigils: the repository file "a.ex" contains:
      """
      x = ~S"path\"
      v1 = 1 # a
      v2 = 2 # a
      v3 = 3 # a
      v4 = 4 # a
      v5 = 5 # a
      v6 = 6 # a
      """
    And canon-dup-blocks-raw-elixir-sigils: the repository file "b.ex" contains:
      """
      v1 = 1 # b
      v2 = 2 # b
      v3 = 3 # b
      v4 = 4 # b
      v5 = 5 # b
      v6 = 6 # b
      """
    When canon-dup-blocks-raw-elixir-sigils: I run the check command
    Then canon-dup-blocks-raw-elixir-sigils: the check exits 1 with exactly this output:
      """
      duplicate-code-block a.ex:2 same block as b.ex:1
      exunit-serial-without-reason: 0
      elixir-env-in-lib: 0
      per-test-db: 0
      swallowed-errors: 0
      home-config-defaults: 0
      handwritten-test-db: 0
      duplicate-code-block: 1
      """
