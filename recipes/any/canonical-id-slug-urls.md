1. Look up DB-backed or title-generated records (posts, drops, issues, listings) strictly by immutable `:id`, never by slug alone, so title edits or typos never return 404.
2. Store a deterministic `slug` derived from the title, add a backfill migration when adding the column to existing rows, and keep no redirect-history table.
3. Return HTTP `301` (preserving query strings) to `/:prefix/:id/:slug` when the slug is missing (`/:prefix/:id`) or mismatched (`/:prefix/:id/:anything`), and return `404` when `:id` does not exist.
4. Register fixed literal sub-routes (for example `/:prefix/:id/export` or `/:prefix/:id/code_snippet`) before the `/:prefix/:id/:slug` wildcard route.
5. Emit the canonical `/:prefix/:id/:slug` URL in `<link rel="canonical">`, sitemaps, feeds, Markdown canonical `Link` headers, and internal links.
6. Use plain slugs without an ID only for fixed static or marketing routes (for example `/pricing`, `/sponsors`).
