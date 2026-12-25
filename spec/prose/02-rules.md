# 02 Canon rules delivery

`kogen-canon rules` delivers stack-applicable rules, recipes, and coded-check summaries from the binary's embedded canon.

**RUL-1 — CLI validation and unreadable paths.** `kogen-canon rules <repo-dir> --phase <build|review|doctor> [--task <file>]` accepts options in any position. Wrong arguments, an unknown or missing phase, or an unreadable task file, repository folder, non-skipped subfolder, or evidence file exits `2` with empty standard output and one line on standard error (usage errors name `build`, `review`, and `doctor`). Unreadable skipped directories (`.git`, `.kogen/local`, and marker-backed `deps`, `_build`, and `node_modules`) are ignored.

**RUL-2 — Stack detection.** Stacks are detected from repository files: `go` (`go.mod` at root or nested), `elixir` (`mix.exs`), `phoenix` (`{:phoenix,` in `mix.exs`), `ecto` (`ecto`, `ecto_sql`, or `phoenix_ecto` in `mix.exs`), `postgresql` (`postgrex` in `mix.exs`, `github.com/lib/pq` or `github.com/jackc/pgx` in `go.mod`, or `pg`/`postgres` in `package.json`), `cucumber` (`github.com/cucumber/godog` in `go.mod`, `@cucumber/cucumber` in `package.json` or in `scripts/cucumber-tools.sh` or `scripts/check-cucumber.js`), `astro` (root `package.json` with `astro` or regular root `astro.config.{mjs,ts,js,cjs}`), `static-site` (root `package.json` without Astro), `ios` (regular `project.yml` with a `targets:` line or regular `project.pbxproj`), and `any` whenever at least one stack is detected. Unrecognized repositories print nothing and exit `0`. A symlinked repository root produces the same output as the physical root.

**RUL-3 — Phase formatting.** `build` prints rule lines (stripped of ` Check: ` annotations) and `Recipe <name>: <steps>` lines. `review` prints `Breach: <id>. <wording>` (using curated wordings from `rules/phases.tsv` when present, otherwise `Breach: <rule>`) and omits all recipes. `doctor` prints all build lines followed by all review lines of the same rules.

**RUL-4 — Task ranking and recipe filtering.** When `--task <file>` is given, entries whose triggers match the task text (case-insensitive) appear first, then curated rules, then remaining entries, ordered by stack (`go`, `phoenix`, `elixir`, `static-site`, `astro`, `ecto`, `postgresql`, `cucumber`, `ios`, `any`), rules before recipes, and canon order. In `build` with `--task`, only recipes whose keywords match the task are included; without `--task` and in `doctor`, all applicable recipes are kept.

**RUL-5 — Coded check summary lines.** Every non-empty phase answer ends with one `Check: <id> (<n> real problems)` line per coded check of the detected stacks from `rules/checks.tsv`, sorted from most to fewest real problems.

**RUL-6 — File-glob rule lookup.** `kogen-canon rules <file>...` (when no argument starts with `--`) matches each relative path without reading it from disk against `INDEX.tsv` rows of kind `rules` (globs without `/` match the basename; globs with `/` match path segments with `**` matching zero or more directories) and concatenates matching rule files once each in `INDEX.tsv` order.

**RUL-7 — Embedded canon index integrity.** Every file path listed in `INDEX.tsv` exists with the exact byte count recorded in its `bytes` column, and every coded check listed in `rules/checks.tsv` has a matching `check` entry in `INDEX.tsv`.
