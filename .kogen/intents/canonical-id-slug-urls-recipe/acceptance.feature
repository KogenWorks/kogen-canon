Feature: Add canonical ID and slug URLs recipe
  This feature checks recipes/any/canonical-id-slug-urls.md, INDEX.tsv,
  SOURCES.md and the built kogen-canon rules command across build, doctor and
  review phases.

  Scenario: The recipe file holds the exact 6 lines and 945 bytes
    Then canonical-id-slug-urls-recipe: the file "recipes/any/canonical-id-slug-urls.md" exists with 945 bytes and holds exactly these lines:
      """
      1. Look up DB-backed or title-generated records (posts, drops, issues, listings) strictly by immutable `:id`, never by slug alone, so title edits or typos never return 404.
      2. Store a deterministic `slug` derived from the title, add a backfill migration when adding the column to existing rows, and keep no redirect-history table.
      3. Return HTTP `301` (preserving query strings) to `/:prefix/:id/:slug` when the slug is missing (`/:prefix/:id`) or mismatched (`/:prefix/:id/:anything`), and return `404` when `:id` does not exist.
      4. Register fixed literal sub-routes (for example `/:prefix/:id/export` or `/:prefix/:id/code_snippet`) before the `/:prefix/:id/:slug` wildcard route.
      5. Emit the canonical `/:prefix/:id/:slug` URL in `<link rel="canonical">`, sitemaps, feeds, Markdown canonical `Link` headers, and internal links.
      6. Use plain slugs without an ID only for fixed static or marketing routes (for example `/pricing`, `/sponsors`).
      """

  Scenario: INDEX.tsv registers the recipe directly after parse-dates-with-small-local-model
    Then canonical-id-slug-urls-recipe: INDEX.tsv has one row for "recipes/any/canonical-id-slug-urls.md" directly after "recipes/any/parse-dates-with-small-local-model.md" with stack "any", globs "**/*", keywords "canonical url,canonicalization,slug,301,permalink,canonical link", bytes 945, kind "recipes" and "-" in the last two columns

  Scenario: SOURCES.md records the recipe provenance outside the tables
    Then canonical-id-slug-urls-recipe: the "Recipes:" note paragraph outside the tables of "SOURCES.md" contains the sentence "canonical-id-slug-urls: recurring URL canonicalization pattern across DB-backed web apps (26 December 2026)."

  Scenario: Build delivers the recipe for a matching task and omits recipes for an unrelated task
    Given canonical-id-slug-urls-recipe: a folder with "go.mod" containing "module example.com/app"
    When canonical-id-slug-urls-recipe: I run kogen-canon rules on the folder in phase "build" with task "Add canonical ID + slug URLs with 301 redirect"
    Then canonical-id-slug-urls-recipe: it exits 0 and prints a single line starting with "Recipe canonical-id-slug-urls:" containing each of:
      | immutable       |
      | 301             |
      | 404             |
      | sub-routes      |
      | rel="canonical" |
      | /pricing        |
    When canonical-id-slug-urls-recipe: I run kogen-canon rules on the folder in phase "build" with task "Adjust CSS padding"
    Then canonical-id-slug-urls-recipe: it exits 0 and prints no line starting with "Recipe "

  Scenario: Doctor includes the recipe and review omits all recipes
    Given canonical-id-slug-urls-recipe: a folder with "go.mod" containing "module example.com/app"
    When canonical-id-slug-urls-recipe: I run kogen-canon rules on the folder in phase "doctor" without a task
    Then canonical-id-slug-urls-recipe: it exits 0 and prints a line starting with "Recipe canonical-id-slug-urls:"
    When canonical-id-slug-urls-recipe: I run kogen-canon rules on the folder in phase "review" without a task
    Then canonical-id-slug-urls-recipe: it exits 0 and prints no line starting with "Recipe "
