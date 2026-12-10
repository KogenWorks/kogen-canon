# kogen-canon

Rules, recipes and checks per stack. Each check finds a problem a repository's own checks miss; rules are prose only where no check can catch the problem. Kogen hands each phase only the entries its routing names, and Verify and kogen-doctor run the checks.

- `rules/`, `recipes/`, `checks/`: the canon per stack (`any`, `elixir`, `phoenix`, `go`, `static-site`).
- `rules/phases.tsv`: curated Go and Elixir rule ids, task triggers and breach wordings for `kogen-canon rules`.
- `INDEX.tsv`: every entry with its stack, phase and kind. Elixir rule-file byte counts are measured with `wc -c rules/elixir/style.md rules/elixir/exunit.md`.
- `SOURCES.md`: where each entry came from.

Print general rules with `kogen-canon rules <repo-dir> --phase <build|review|doctor> [--task <file>]`. Options may appear in any position. Build prints rules to follow, review prints breaches to look for, and doctor prints both blocks. An optional task file moves rules with matching trigger words first within each stack; it does not filter rules. Go is detected by `go.mod`, Elixir by `mix.exs`, and repositories with both print Go first. The canon is embedded in the binary, so the command needs no particular working directory.

Run `make check` before finishing a change.
