# kogen-canon

Rules, recipes and checks per stack. Each check finds a problem a repository's own checks miss; rules are prose only where no check can catch the problem. A rule is removed in the same change that adds a check deciding it, or when reading shows that breaking it causes no fault. Kogen hands each phase only the entries its routing names, and Verify and kogen-doctor run the checks.

- `rules/`, `recipes/`, `checks/`: the canon by language, framework, tool or database.
- `rules/phases.tsv`: curated Go and Elixir rule ids, task triggers and breach wordings for `kogen-canon rules`.
- `rules/checks.tsv`: each coded check of `kogen-canon check` with its stack and the number of real problems it found in the Studio Lab record canon-checks-real-problems-20261210 (`record_row` names the record row).
- `INDEX.tsv`: every entry with its stack, phase and kind. Elixir rule-file byte counts are measured with `wc -c rules/elixir/style.md rules/elixir/exunit.md`.
- `SOURCES.md`: where each entry came from.

Elixir checks belong in Credo, which reads the syntax tree in each project's own checks. Canon keeps no reader for Elixir source.

Print the complete rule files matching any file name with `kogen-canon rules <file>...`. Names are relative to the repository root and are not read. Rules are concatenated once each in `INDEX.tsv` order. Globs without a slash match the base name; globs with a slash match path segments, with `**` matching zero or more directories.

Run `kogen-canon rules <repo-dir> --phase <build|review|doctor> [--task <file>]`. Options may appear in any position.

The command exits 2, with one line on standard error and nothing on standard output, for wrong usage or an unknown phase, and when the task file, the folder (also when it does not exist or is not a folder), a folder below it that the search does not skip, or an evidence file from the table below cannot be read.

| Route | Evidence |
|---|---|
| Go, Elixir, Phoenix | `go.mod`, `mix.exs`, or `{:phoenix,` in Mix respectively |
| Static site | Root `package.json`, without Astro |
| Astro | Root `package.json` with astro in dependencies or devDependencies, or a regular root `astro.config.mjs`, `astro.config.ts`, `astro.config.js` or `astro.config.cjs` |
| Ecto | Mix dependency on ecto, ecto_sql or phoenix_ecto |
| PostgreSQL | postgrex in Mix, pgx or lib/pq in Go, pg or postgres in npm |
| Cucumber | Godog in Go, @cucumber/cucumber in npm or a reference to that package in scripts/cucumber-tools.sh or scripts/check-cucumber.js |
| iOS | Regular `project.yml` with a line starting with `targets:`, or regular `project.pbxproj` |
| Any | At least one detected route. No matches produce no output. |

Build keeps all applicable rules and checks. With `--task`, it includes only recipes whose keywords occur in the request, ignoring case. Without a task, it includes all applicable recipes. Doctor retains the full list.

For a slow suite, start with [diagnosis](recipes/any/diagnose-slow-test-suite.md) and [measurement](recipes/any/measure-test-suite-improvements.md). Follow the resource causing the delay.

- [Parallel tests](recipes/any/parallelize-independent-tests.md) and [shared preparation](recipes/any/share-expensive-test-preparation.md)
- [Cucumber scenarios](recipes/cucumber/parallelize-acceptance-scenarios.md) and [worker isolation](recipes/cucumber/isolate-worker-state.md)
- [PostgreSQL waits](recipes/postgresql/diagnose-lock-contention.md), [deadlocks](recipes/postgresql/diagnose-deadlocks.md) and [database templates](recipes/postgresql/reuse-migrated-test-databases.md)
- [Ecto owners](recipes/ecto/isolate-sandbox-owners.md), [Phoenix cases](recipes/phoenix/move-suite-to-sql-sandbox.md) and [ExUnit scheduling](recipes/elixir/parallelize-slow-exunit-suite.md)

Build prints rules to follow and recipes as one line `Recipe <name>: <steps>`; review prints breaches to look for (`Breach: <id>. <wording>` from `rules/phases.tsv`, otherwise `Breach: <rule>`) and no recipes; doctor prints the build lines, then the review lines of the same entries. Entries whose trigger words appear in the task file come first (the trigger column of `rules/phases.tsv` for curated rules, the keywords of the file's `INDEX.tsv` row otherwise), then the curated rules, then the rest, each group ordered by stack (go, phoenix, elixir, static-site, astro, ecto, postgresql, cucumber, ios, any), rules before recipes and canon order. Every answer ends with one line `Check: <id> (<n> real problems)` per coded check of the detected stacks, most real problems first, as counted in `rules/checks.tsv`. The canon is embedded in the binary, so the command needs no particular working directory.

Run `make check` before finishing a change.

## Install

```sh
go install github.com/KogenWorks/kogen-canon@latest
```

To make it one of a Kogen project's checks, add a named check to that project's `.kogen/project.yaml`:

```yaml
commands:
  checks:
    - name: canon
      run: 'kogen-canon check .'
```

The coded checks are for Go. Elixir checks stay in Credo.
