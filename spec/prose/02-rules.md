# Rules Command Contract

Caller-visible contract for `kogen-canon rules`.

## RUL-1: Invalid Arguments, Phases, and Unreadable Paths

- `kogen-canon rules <repo-dir> --phase <build|review|doctor> [--task <file>]` accepts options in any position. Missing or duplicate `<repo-dir>`, missing or unknown `--phase`, unknown flags, missing option values, or an unreadable `--task` file exit 2 with one line on standard error and nothing on standard output.
- A missing, non-directory, or unreadable repository path, an unreadable non-skipped subdirectory, or an unreadable stack evidence file exits 2 with one line on standard error and nothing on standard output.

## RUL-2: Unreadable Skipped Directories Ignored

- Unreadable directories skipped during scanning — `.git`, `<root>/.kogen/local`, `deps` and `_build` alongside a non-directory `mix.exs`, and `node_modules` alongside a regular `package.json` — are ignored and do not cause `kogen-canon rules` to fail.

## RUL-3: Stack Detection and Symlinked Roots

- Stack detection recognizes `go` (`go.mod`), `elixir` (`mix.exs`), `phoenix` (`{:phoenix,` in `mix.exs`), `ecto` (`ecto`, `ecto_sql`, or `phoenix_ecto` in `mix.exs`), `postgresql` (`postgrex` in Mix, `pgx` or `lib/pq` in Go, `pg` or `postgres` in npm), `cucumber` (`godog` in Go, `@cucumber/cucumber` in npm or in `scripts/cucumber-tools.sh` / `scripts/check-cucumber.js`), `astro` (root `package.json` depending on `astro`, or regular root `astro.config.{mjs,ts,js,cjs}`), `static-site` (root `package.json` without Astro), and `ios` (regular `project.yml` with a `targets:` line or regular `project.pbxproj`).
- Stack `any` joins whenever at least one other stack is detected. An empty repository with no recognized stack produces empty standard output and exits 0.
- Running `kogen-canon rules` against a symlinked repository root detects the same stacks and produces the same output as the resolved directory.

## RUL-4: Phase Formatting

- `build` prints rule lines followed by single-line `Recipe <name>: <steps>` entries, and ends with `Check: <id> (<n> real problems)` lines for applicable coded checks.
- `review` prints `Breach: <id>. <wording>` (using `rules/phases.tsv` for curated rules and `Breach: <rule>` otherwise), omits all recipes, and ends with applicable `Check:` lines.
- `doctor` prints the `build` lines, then the `review` lines of the same entries, and ends with applicable `Check:` lines.

## RUL-5: Task Ranking and Recipe Filtering

- With `--task <file>`, entries whose trigger words appear in the task text (case-insensitive) rank before curated rules, which rank before remaining entries; within each group entries follow stack order, rules before recipes, and canon order.
- In `build` phase with `--task`, only recipes whose keywords match the task text are emitted; without `--task`, all applicable recipes are emitted. In `doctor` phase with `--task`, all applicable recipes are retained.

## RUL-6: File-Glob Lookup in INDEX.tsv Order

- `kogen-canon rules <file>...` (arguments without a `--` prefix) prints the complete content of each matching `rules` file once in `INDEX.tsv` order without reading the named files from disk.
- Globs without `/` match the base name; globs with `/` match path segments with `**` matching zero or more directories.

## RUL-7: INDEX.tsv Byte Counts and rules/checks.tsv Parity

- Every file-backed row in `INDEX.tsv` exists in the repository and its `bytes` column equals the exact byte size of that file.
- Every coded check in `rules/checks.tsv` has a matching `check` entry in `INDEX.tsv`, and `kogen-canon rules` emits applicable `Check:` lines ordered by descending `real_problems`.
