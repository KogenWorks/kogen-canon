Feature: Preserve escaped closers in raw Elixir sigils
  This feature reproduces the reported premature sigil closure.
  Problem: `normalizedLines` in `duplicate_blocks.go` (6.4 KB, line 72) disables backslash escapes whenever `rawSigil` is true (`else if c == '\\' && quote != '\`' && !rawSigil`), so an escaped closing delimiter inside a single-line uppercase Elixir sigil (such as `~S"hello \" # not a comment"`) closes the sigil prematurely and causes the rest of the line to be misparsed as code or a comment. Evidence: on `main` (`66033cc`), running `go test -v -run TestReproWakeDupRawSigilEscape .` on `x = ~S"hello \" # not a comment"` returned `"x = ~S\"hello \\\""` instead of preserving the full sigil literal.

  Scenario: Escaped closers keep inline hashes and real closers end sigils
    Given canon-dup-raw-sigil-escapes: this Elixir source:
      """
      x = ~S"hello \" # not a comment"
      # comment between assignments
      y = ~S(hello \) # still inside) # outside
      z = ~R/hello \/ # still inside/ # outside
      w = ~S"path\\" # outside after a backslash pair
      """
    When canon-dup-raw-sigil-escapes: I normalize the Elixir source
    Then canon-dup-raw-sigil-escapes: the numbered normalized lines are exactly:
      """
      1 x = ~S"hello \" # not a comment"
      3 y = ~S(hello \) # still inside)
      4 z = ~R/hello \/ # still inside/
      5 w = ~S"path\\"
      """

  Scenario: The checker distinguishes sigil content from trailing comments
    Given canon-dup-raw-sigil-escapes: a Mix fixture with these six-line Elixir blocks:
      | file | group   | assignment                                      |
      | a.ex | quoted  | x = ~S"hello \\" # not a comment"                |
      | b.ex | quoted  | x = ~S"hello \\" # different text"              |
      | c.ex | paired  | x = ~S(hello \\) # first) # outside               |
      | d.ex | paired  | x = ~S(hello \\) # second) # outside              |
      | e.ex | matched | x = ~S"hello \\" # same text" # first comment   |
      | f.ex | matched | x = ~S"hello \\" # same text" # second comment  |
    When canon-dup-raw-sigil-escapes: I run the built checker on the fixture
    Then canon-dup-raw-sigil-escapes: the check exits 1 and writes exactly:
      """
      duplicate-code-block e.ex:1 same block as f.ex:1
      exunit-serial-without-reason: 0
      elixir-env-in-lib: 0
      per-test-db: 0
      swallowed-errors: 0
      home-config-defaults: 0
      handwritten-test-db: 0
      duplicate-code-block: 1
      """
