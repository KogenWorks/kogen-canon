Feature: Recognize Elixir sigil names in duplicate normalization

  Scenario: Different hash content in S2 makes blocks distinct
    Given canon-dup-sigil-digits: these Elixir assignment values in a.ex and b.ex:
      """
      ~S2/value # first/
      ~S2/value # second/
      """
    When canon-dup-sigil-digits: I run the built checker on the Elixir pair
    Then canon-dup-sigil-digits: the check exits 0 and writes:
      """
      exunit-serial-without-reason: 0
      elixir-env-in-lib: 0
      per-test-db: 0
      swallowed-errors: 0
      home-config-defaults: 0
      handwritten-test-db: 0
      duplicate-code-block: 0
      """

  Scenario: A raw digit sigil closes after a backslash
    Given canon-dup-sigil-digits: these Elixir assignment values in a.ex and b.ex:
      """
      ~S2/can't\/ # first
      ~S2/can't\/ # second
      """
    When canon-dup-sigil-digits: I run the built checker on the Elixir pair
    Then canon-dup-sigil-digits: the check exits 1 and writes:
      """
      duplicate-code-block a.ex:2 same block as b.ex:2
      exunit-serial-without-reason: 0
      elixir-env-in-lib: 0
      per-test-db: 0
      swallowed-errors: 0
      home-config-defaults: 0
      handwritten-test-db: 0
      duplicate-code-block: 1
      """

  Scenario: Uppercase letters and digits can alternate in a sigil name
    Given canon-dup-sigil-digits: these Elixir assignment values in a.ex and b.ex:
      """
      ~S2T0/value # first/
      ~S2T0/value # second/
      """
    When canon-dup-sigil-digits: I run the built checker on the Elixir pair
    Then canon-dup-sigil-digits: the check exits 0 and writes:
      """
      exunit-serial-without-reason: 0
      elixir-env-in-lib: 0
      per-test-db: 0
      swallowed-errors: 0
      home-config-defaults: 0
      handwritten-test-db: 0
      duplicate-code-block: 0
      """

  Scenario: A lowercase sigil name cannot have a suffix
    Given canon-dup-sigil-digits: these Elixir assignment values in a.ex and b.ex:
      """
      ~ss/value # first/
      ~ss/value # second/
      """
    When canon-dup-sigil-digits: I run the built checker on the Elixir pair
    Then canon-dup-sigil-digits: the check exits 1 and writes:
      """
      duplicate-code-block a.ex:2 same block as b.ex:2
      exunit-serial-without-reason: 0
      elixir-env-in-lib: 0
      per-test-db: 0
      swallowed-errors: 0
      home-config-defaults: 0
      handwritten-test-db: 0
      duplicate-code-block: 1
      """

  Scenario: An uppercase sigil name cannot contain lowercase letters
    Given canon-dup-sigil-digits: these Elixir assignment values in a.ex and b.ex:
      """
      ~Ss/value # first/
      ~Ss/value # second/
      """
    When canon-dup-sigil-digits: I run the built checker on the Elixir pair
    Then canon-dup-sigil-digits: the check exits 1 and writes:
      """
      duplicate-code-block a.ex:2 same block as b.ex:2
      exunit-serial-without-reason: 0
      elixir-env-in-lib: 0
      per-test-db: 0
      swallowed-errors: 0
      home-config-defaults: 0
      handwritten-test-db: 0
      duplicate-code-block: 1
      """
