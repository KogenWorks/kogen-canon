Feature: Recognize Elixir rescue section boundaries

  Scenario: A commented rescue header still starts rescue
    Given canon-elixir-swallowed-rescue-comment-else: a Mix repository with lib/b.ex containing:
      """
      def run do
        risky()
      rescue # ignore
        _ -> :ok
      end
      """
    When canon-elixir-swallowed-rescue-comment-else: I run kogen-canon check on the repository
    Then canon-elixir-swallowed-rescue-comment-else: the check exits 1 with exactly these swallowed-errors lines:
      """
      swallowed-errors lib/b.ex:4 clause discards the failure cause
      swallowed-errors: 1
      """

  Scenario: A plain sibling else ends rescue
    Given canon-elixir-swallowed-rescue-comment-else: a Mix repository with lib/b.ex containing:
      """
      def run do
        try do
          risky()
        rescue
          e -> raise e
        else
          _ -> :ok
        end
      end
      """
    When canon-elixir-swallowed-rescue-comment-else: I run kogen-canon check on the repository
    Then canon-elixir-swallowed-rescue-comment-else: the check exits 0 with exactly these swallowed-errors lines:
      """
      swallowed-errors: 0
      """

  Scenario: A commented sibling else ends rescue
    Given canon-elixir-swallowed-rescue-comment-else: a Mix repository with lib/b.ex containing:
      """
      def run do
        try do
          risky()
        rescue
          e -> raise e
        else # successful result
          _ -> :ok
        end
      end
      """
    When canon-elixir-swallowed-rescue-comment-else: I run kogen-canon check on the repository
    Then canon-elixir-swallowed-rescue-comment-else: the check exits 0 with exactly these swallowed-errors lines:
      """
      swallowed-errors: 0
      """

  Scenario: A plain sibling after ends rescue
    Given canon-elixir-swallowed-rescue-comment-else: a Mix repository with lib/b.ex containing:
      """
      def run do
        try do
          risky()
        rescue
          e -> raise e
        after
          case cleanup_status() do
            _ -> :ok
          end
        end
      end
      """
    When canon-elixir-swallowed-rescue-comment-else: I run kogen-canon check on the repository
    Then canon-elixir-swallowed-rescue-comment-else: the check exits 0 with exactly these swallowed-errors lines:
      """
      swallowed-errors: 0
      """

  Scenario: A commented sibling after ends rescue
    Given canon-elixir-swallowed-rescue-comment-else: a Mix repository with lib/b.ex containing:
      """
      def run do
        try do
          risky()
        rescue
          e -> raise e
        after # release resources
          case cleanup_status() do
            _ -> :ok
          end
        end
      end
      """
    When canon-elixir-swallowed-rescue-comment-else: I run kogen-canon check on the repository
    Then canon-elixir-swallowed-rescue-comment-else: the check exits 0 with exactly these swallowed-errors lines:
      """
      swallowed-errors: 0
      """

  Scenario: Nested sections leave the rescue active
    Given canon-elixir-swallowed-rescue-comment-else: a Mix repository with lib/b.ex containing:
      """
      def run do
        try do
          risky()
        rescue
          ArgumentError ->
            try do
              if ready() do
                recover()
              else
                defer()
              end
            after
              release()
            end
          _ -> :ok
        end
        case read() do
          {:error, _} -> :ok
        end
      end
      """
    When canon-elixir-swallowed-rescue-comment-else: I run kogen-canon check on the repository
    Then canon-elixir-swallowed-rescue-comment-else: the check exits 1 with exactly these swallowed-errors lines:
      """
      swallowed-errors lib/b.ex:15 clause discards the failure cause
      swallowed-errors lib/b.ex:18 clause discards the failure cause
      swallowed-errors: 2
      """
