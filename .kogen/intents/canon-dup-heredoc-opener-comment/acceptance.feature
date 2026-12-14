Feature: Normalize comments after Elixir heredoc openers

  Scenario: Strip comments around a double-quoted heredoc
    Given canon-dup-heredoc-opener-comment: this Elixir source
      ```
      x = """ # doc
        a " # literal
        # still inside
        body
        """
      a = 1 # trailing
      ```
    When canon-dup-heredoc-opener-comment: the duplicate checker normalizes the source
    Then canon-dup-heredoc-opener-comment: the normalized lines are exactly
      ```
      1 x = """
      2 a " # literal
      3 # still inside
      4 body
      5 """
      6 a = 1
      ```

  Scenario Outline: Strip the opener comment for <form>
    Given canon-dup-heredoc-opener-comment: this Elixir source
      ```
      x = <opener> # doc
        a <quote> # literal
        # still inside
        body
        <closer>
      a = 1 # trailing
      ```
    When canon-dup-heredoc-opener-comment: the duplicate checker normalizes the source
    Then canon-dup-heredoc-opener-comment: the normalized lines are exactly
      ```
      1 x = <opener>
      2 a <quote> # literal
      3 # still inside
      4 body
      5 <closer>
      6 a = 1
      ```

    Examples:
      | form                      | opener | quote | closer |
      | a single-quoted heredoc   | '''    | '     | '''    |
      | a double-quoted ~s heredoc | ~s"""  | "     | """    |
      | a double-quoted ~S heredoc | ~S"""  | "     | """    |
      | a single-quoted ~s heredoc | ~s'''  | '     | '''    |
      | a single-quoted ~S heredoc | ~S'''  | '     | '''    |

  Scenario: Recognize a sigil closer with a modifier after a commented opener
    Given canon-dup-heredoc-opener-comment: this Elixir source
      ```
      x = ~w""" # doc
        alpha # literal
        """a # closing
      a = 1 # trailing
      ```
    When canon-dup-heredoc-opener-comment: the duplicate checker normalizes the source
    Then canon-dup-heredoc-opener-comment: the normalized lines are exactly
      ```
      1 x = ~w"""
      2 alpha # literal
      3 """a
      4 a = 1
      ```
