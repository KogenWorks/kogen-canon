# kogen-canon

Rules, recipes and checks per stack. Each check finds a problem a repository's own checks miss; rules are prose only where no check can catch the problem. Kogen hands each phase only the entries its routing names, and Verify and kogen-doctor run the checks.

- `rules/`, `recipes/`, `checks/`: the canon per stack (`any`, `elixir`, `phoenix`, `go`, `static-site`).
- `rules/phases.tsv`: curated Go and Elixir rule ids, task triggers and breach wordings for `kogen-canon rules`.
- `rules/checks.tsv`: each coded check of `kogen-canon check` with its stack and the number of real problems it found in the Studio Lab record canon-checks-real-problems-20261210 (`record_row` names the record row).
- `INDEX.tsv`: every entry with its stack, phase and kind. Elixir rule-file byte counts are measured with `wc -c rules/elixir/style.md rules/elixir/exunit.md`.
- `SOURCES.md`: where each entry came from.

Print the complete rule files matching any file name with `kogen-canon rules <file>...`. Names are relative to the repository root and are not read. Rules are concatenated once each in `INDEX.tsv` order. Globs without a slash match the base name; globs with a slash match path segments, with `**` matching zero or more directories.

Print rules with `kogen-canon rules <repo-dir> --phase <build|review|doctor> [--task <file>]`. Options may appear in any position. The command selects from the complete canon: every rule of `rules/<stack>/*.md` and every recipe of `recipes/<stack>/*.md` listed in `INDEX.tsv`, for the repository's stacks. Go is detected by `go.mod`, Elixir by `mix.exs`, Phoenix by `{:phoenix,` in `mix.exs` (a Phoenix repository is also Elixir) and static-site by a root `package.json`; `any` joins whenever another stack is detected, and a repository with no detected stack prints nothing.

Build prints rules to follow and recipes as one line `Recipe <name>: <steps>`; review prints breaches to look for (`Breach: <id>. <wording>` from `rules/phases.tsv`, otherwise `Breach: <rule>`) and no recipes; doctor prints the build lines, then the review lines of the same entries. Entries whose trigger words appear in the task file come first (the trigger column of `rules/phases.tsv` for curated rules, the keywords of the file's `INDEX.tsv` row otherwise), then the curated rules, then the rest, each group ordered by stack (go, phoenix, elixir, static-site, any), rules before recipes and canon order. Every answer ends with one line `Check: <id> (<n> real problems)` per coded check of the detected stacks, most real problems first, as counted in `rules/checks.tsv`. The canon is embedded in the binary, so the command needs no particular working directory.

Run `make check` before finishing a change.
