Feature: Elixir Oban on SQLite recipe
  This feature verifies recipes/elixir/oban-on-sqlite.md, its INDEX.tsv row, preservation of
  rules/phoenix/contexts.md and the built kogen-canon rules command on an Elixir fixture repository.

  Scenario: Recipe documents Oban on SQLite setup, verified behaviours and unverified areas
    Then oban-on-sqlite-recipe: "recipes/elixir/oban-on-sqlite.md" exists and contains the required setup steps
    And oban-on-sqlite-recipe: "recipes/elixir/oban-on-sqlite.md" lists the verified behaviours and what was not verified
    And oban-on-sqlite-recipe: "rules/phoenix/contexts.md" keeps its existing rules unchanged:
      """
      - PC2. Context functions take the current scope and return not-found for rows the scope cannot see.
      - PC3. Phoenix.Token for signed expiring tokens; verify webhook signatures before using the body.
      - PC4. Oban workers return `:ok`, `{:error, _}` or `{:snooze, s}`; set `unique` for dedupe; `insert_all` does not enforce it on the Basic engine.
      - PC5. Oban `rescue_after` is milliseconds, `max_age` is seconds.
      - PC6. Enqueue jobs inside the `Ecto.Multi` that writes their data.
      """

  Scenario: kogen-canon rules delivers the Oban on SQLite recipe to Elixir builds
    Given oban-on-sqlite-recipe: a fixture repository with "mix.exs"
    And oban-on-sqlite-recipe: a task file about adding Oban to a SQLite app
    When oban-on-sqlite-recipe: I run kogen-canon rules on the repository for phases "build" and "review" with that task file
    Then oban-on-sqlite-recipe: phase "build" exits 0 and prints a "Recipe oban-on-sqlite:" line containing "Oban.Engines.Lite"
    And oban-on-sqlite-recipe: phase "review" exits 0 and prints no line starting with "Recipe "
    And oban-on-sqlite-recipe: phase "build" with an unrelated task exits 0 and omits "Recipe oban-on-sqlite:"

  Scenario: INDEX.tsv registers the Oban on SQLite recipe with exact byte size
    Then oban-on-sqlite-recipe: INDEX.tsv has a row for "recipes/elixir/oban-on-sqlite.md" with stack "elixir", globs "lib/**,config/**,priv/repo/migrations/**", kind "recipes", exact file byte size and keywords including "Oban", "SQLite", "ecto_sqlite3" and "database is locked"
