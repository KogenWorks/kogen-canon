Feature: Close modifier-suffixed Elixir heredoc sigils

  Scenario: Close the word heredoc sigil
    Given canon-dup-heredoc-sigil-mod: this Elixir source:
      ```
      ~w"""
      foo
      """a
      # comment only
      result = :ok # trailing comment
      ```
    When canon-dup-heredoc-sigil-mod: I normalize the source
    Then canon-dup-heredoc-sigil-mod: the numbered normalized lines are exactly:
      ```
      1 ~w"""
      2 foo
      3 """a
      5 result = :ok
      ```

  Scenario: Close the word list heredoc sigil
    Given canon-dup-heredoc-sigil-mod: this Elixir source:
      ```
      ~w"""
      foo bar
      """a
      # comment only
      result = :ok # trailing comment
      ```
    When canon-dup-heredoc-sigil-mod: I normalize the source
    Then canon-dup-heredoc-sigil-mod: the numbered normalized lines are exactly:
      ```
      1 ~w"""
      2 foo bar
      3 """a
      5 result = :ok
      ```

  Scenario: Close the regex heredoc sigil
    Given canon-dup-heredoc-sigil-mod: this Elixir source:
      ```
      ~r"""
        foo
        """i # closing note
      # comment only
      result = :ok # trailing comment
      ```
    When canon-dup-heredoc-sigil-mod: I normalize the source
    Then canon-dup-heredoc-sigil-mod: the numbered normalized lines are exactly:
      ```
      1 ~r"""
      2 foo
      3 """i
      5 result = :ok
      ```

  Scenario: Close the multi-letter regex heredoc sigil
    Given canon-dup-heredoc-sigil-mod: this Elixir source:
      ```
      ~r"""
        foo
        """cs# closing note
      # comment only
      result = :ok # trailing comment
      ```
    When canon-dup-heredoc-sigil-mod: I normalize the source
    Then canon-dup-heredoc-sigil-mod: the numbered normalized lines are exactly:
      ```
      1 ~r"""
      2 foo
      3 """cs
      5 result = :ok
      ```

  Scenario: Close the apostrophe-delimited word heredoc sigil
    Given canon-dup-heredoc-sigil-mod: this Elixir source:
      ```
      ~w'''
        foo
        '''a # closing note
      # comment only
      result = :ok # trailing comment
      ```
    When canon-dup-heredoc-sigil-mod: I normalize the source
    Then canon-dup-heredoc-sigil-mod: the numbered normalized lines are exactly:
      ```
      1 ~w'''
      2 foo
      3 '''a
      5 result = :ok
      ```

  Scenario: Close the ASCII letters and digits heredoc sigil
    Given canon-dup-heredoc-sigil-mod: this Elixir source:
      ```
      ~r"""
        foo
        """A7
      # comment only
      result = :ok # trailing comment
      ```
    When canon-dup-heredoc-sigil-mod: I normalize the source
    Then canon-dup-heredoc-sigil-mod: the numbered normalized lines are exactly:
      ```
      1 ~r"""
      2 foo
      3 """A7
      5 result = :ok
      ```

  Scenario: Preserve ordinary heredoc closure
    Given canon-dup-heredoc-sigil-mod: this Elixir source:
      ```
      text = """
        """not a closer # literal
        # still inside
        """ # closing note
      # comment only
      result = :ok # trailing comment
      ```
    When canon-dup-heredoc-sigil-mod: I normalize the source
    Then canon-dup-heredoc-sigil-mod: the numbered normalized lines are exactly:
      ```
      1 text = """
      2 """not a closer # literal
      3 # still inside
      4 """
      6 result = :ok
      ```

  Scenario: Preserve body text before a real sigil closer
    Given canon-dup-heredoc-sigil-mod: this Elixir source:
      ```
      ~w"""
        text containing """a # literal
        """a_ # literal
        """é # literal
        """ a # literal
        # still inside
        """a	
      # comment only
      result = :ok # trailing comment
      ```
    When canon-dup-heredoc-sigil-mod: I normalize the source
    Then canon-dup-heredoc-sigil-mod: the numbered normalized lines are exactly:
      ```
      1 ~w"""
      2 text containing """a # literal
      3 """a_ # literal
      4 """é # literal
      5 """ a # literal
      6 # still inside
      7 """a
      9 result = :ok
      ```

  Scenario: Ignore repeated comments after modifier-closed sigils
    Given canon-dup-heredoc-sigil-mod: this shared source after two different heredoc sigils:
      ```
      # first note
      # second note
      # third note
      # fourth note
      # fifth note
      # sixth note
      ```
    When canon-dup-heredoc-sigil-mod: I check the Mix repository
    Then canon-dup-heredoc-sigil-mod: check exits 0 with exactly this output:
      ```
      exunit-serial-without-reason: 0
      elixir-env-in-lib: 0
      per-test-db: 0
      swallowed-errors: 0
      home-config-defaults: 0
      handwritten-test-db: 0
      duplicate-code-block: 0
      ```

  Scenario: Report repeated code after modifier-closed sigils
    Given canon-dup-heredoc-sigil-mod: this shared source after two different heredoc sigils:
      ```
      x = 1
      y = 2
      z = 3
      u = 4
      v = 5
      w = 6
      ```
    When canon-dup-heredoc-sigil-mod: I check the Mix repository
    Then canon-dup-heredoc-sigil-mod: check exits 1 with exactly this output:
      ```
      duplicate-code-block a.ex:4 same block as b.ex:4
      exunit-serial-without-reason: 0
      elixir-env-in-lib: 0
      per-test-db: 0
      swallowed-errors: 0
      home-config-defaults: 0
      handwritten-test-db: 0
      duplicate-code-block: 1
      ```
