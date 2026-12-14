Feature: Close Elixir heredocs only at a valid closing line
  This feature observes the original line numbers and normalized text, and checks their effect on duplicate detection.
  The Go string from the reported repro is "def a do\n  \"\"\"\n  \"\"\"not a closer # keep me\n  # still inside heredoc\n  \"\"\"\nend\n".

  Scenario: Preserve the reported double-quoted heredoc
    Given canon-dup-blocks-heredoc-close: this Elixir source:
      ```
      def a do
        """
        """not a closer # keep me
        # still inside heredoc
        """
      end
      ```
    When canon-dup-blocks-heredoc-close: I normalize the source
    Then canon-dup-blocks-heredoc-close: the numbered normalized lines are exactly:
      ```
      1 def a do
      2 """
      3 """not a closer # keep me
      4 # still inside heredoc
      5 """
      6 end
      ```

  Scenario Outline: Keep body text until a matching closer
    Given canon-dup-blocks-heredoc-close: this Elixir source:
      ```
      def a do
        <delimiter>
        <delimiter>not a closer # keep me
        <delimiter># no separating space
        <delimiter> more text # keep that too
        # still inside heredoc
        <closer>
        # outside heredoc
      end # trailing comment
      ```
    When canon-dup-blocks-heredoc-close: I normalize the source
    Then canon-dup-blocks-heredoc-close: the numbered normalized lines are exactly:
      ```
      1 def a do
      2 <delimiter>
      3 <delimiter>not a closer # keep me
      4 <delimiter># no separating space
      5 <delimiter> more text # keep that too
      6 # still inside heredoc
      7 <delimiter>
      9 end
      ```

    Examples: Bare closing lines
      | delimiter | closer |
      | """       | """    |
      | '''       | '''    |

    Examples: Commented closing lines
      | delimiter | closer                |
      | """       | """ # closing comment |
      | '''       | ''' # closing comment |

  Scenario: Close with whitespace alone after the delimiter
    Given canon-dup-blocks-heredoc-close: this Elixir source:
      ```
      def a do
        '''
        '''not a closer # keep me
        # still inside heredoc
        '''	
        # outside heredoc
      end # trailing comment
      ```
    When canon-dup-blocks-heredoc-close: I normalize the source
    Then canon-dup-blocks-heredoc-close: the numbered normalized lines are exactly:
      ```
      1 def a do
      2 '''
      3 '''not a closer # keep me
      4 # still inside heredoc
      5 '''
      7 end
      ```

  Scenario: Count retained heredoc lines in a repeated block
    Given canon-dup-blocks-heredoc-close: this Elixir source:
      ```
      def a do
        """
        """not a closer # keep me
        # still inside heredoc
        """
      end
      ```
    When canon-dup-blocks-heredoc-close: I check two copies of the source in a Mix repository
    Then canon-dup-blocks-heredoc-close: check exits 1 with exactly this output:
      ```
      duplicate-code-block a.ex:1 same block as b.ex:1
      exunit-serial-without-reason: 0
      elixir-env-in-lib: 0
      per-test-db: 0
      swallowed-errors: 0
      home-config-defaults: 0
      handwritten-test-db: 0
      duplicate-code-block: 1
      ```
