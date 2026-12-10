# kogen-canon

Rules, recipes and checks per stack. Each check finds a problem a repository's own checks miss; rules are prose only where no check can catch the problem. Kogen hands each phase only the entries its routing names, and Verify and kogen-doctor run the checks.

- `rules/`, `recipes/`, `checks/`: the canon per stack (`any`, `elixir`, `phoenix`, `go`, `static-site`).
- `INDEX.tsv`: every entry with its stack, phase and kind.
- `SOURCES.md`: where each entry came from.

Run `make check` before finishing a change.
