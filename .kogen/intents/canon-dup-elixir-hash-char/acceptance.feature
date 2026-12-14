Feature: Normalize Elixir character literals at token boundaries for duplicate scanning

  Scenario: Escaped hash literals retain the code after the hash
    Given canon-dup-elixir-hash-char: the Elixir source is:
      """
      a = ?\# + 1
      b = ?\# + 2
      """
    Then canon-dup-elixir-hash-char: the numbered normalized lines are exactly:
      """
      1: a = ?\# + 1
      2: b = ?\# + 2
      """

  Scenario: An identifier ending in a question mark does not shield a comment
    Given canon-dup-elixir-hash-char: the Elixir source is:
      """
      valid?#comment one
      valid?#comment two
      """
    Then canon-dup-elixir-hash-char: the numbered normalized lines are exactly:
      """
      1: valid?
      2: valid?
      """

  Scenario: A quote after an identifier ending in a question mark opens quoted text
    Given canon-dup-elixir-hash-char: the Elixir source is:
      """
      empty?"# string" # outside
      empty?'# charlist' # outside
      """
    Then canon-dup-elixir-hash-char: the numbered normalized lines are exactly:
      """
      1: empty?"# string"
      2: empty?'# charlist'
      """

  Scenario: Standalone character literals do not start a comment or open quoted text
    Given canon-dup-elixir-hash-char: the Elixir source is:
      """
      a = ?" + 1 # trailing
      b = ?' + 2 # trailing
      c = ?# + 3 # trailing
      d = ?\" + 4 # trailing
      e = ?\' + 5 # trailing
      """
    Then canon-dup-elixir-hash-char: the numbered normalized lines are exactly:
      """
      1: a = ?" + 1
      2: b = ?' + 2
      3: c = ?# + 3
      4: d = ?\" + 4
      5: e = ?\' + 5
      """

  Scenario: The check reports comment-only differences but not differences after escaped hashes
    Given canon-dup-elixir-hash-char: the Mix repository file "a.ex" contains:
      """
      valid?#comment one
      one = 1
      two = 2
      three = 3
      four = 4
      five = 5
      separator_a = :a
      a = ?\# + 1
      six = 6
      seven = 7
      eight = 8
      nine = 9
      ten = 10
      """
    And canon-dup-elixir-hash-char: the Mix repository file "b.exs" contains:
      """
      valid?#comment two
      one = 1
      two = 2
      three = 3
      four = 4
      five = 5
      separator_b = :b
      a = ?\# + 2
      six = 6
      seven = 7
      eight = 8
      nine = 9
      ten = 10
      """
    Then canon-dup-elixir-hash-char: the check exits 1 with exactly this output:
      """
      duplicate-code-block a.ex:1 same block as b.exs:1
      exunit-serial-without-reason: 0
      elixir-env-in-lib: 0
      per-test-db: 0
      swallowed-errors: 0
      home-config-defaults: 0
      handwritten-test-db: 0
      duplicate-code-block: 1
      """
