# Add AT11 for short TMPDIR socket path limit

Slug: unix-socket-path-limit-short-tmpdir
Model: not applicable — the change adds an any-stack test rule and updates index and source metadata; there is no state machine or interacting state
Acceptance:
- .kogen/intents/unix-socket-path-limit-short-tmpdir/acceptance.feature
- features/steps/unix-socket-path-limit-short-tmpdir__rules.js

In `rules/any/tests.md`, add rule `AT11` (the next unused AT id after existing `AT10`, placed after `AT9`) stating that a Unix domain socket path is limited to `104` bytes on macOS and `108` on Linux, that a deep `TMPDIR` makes tests that create sockets (daemons, PostgreSQL socket directories, runtime tests) fail with `{:error, :einval}`, and to keep `TMPDIR` short, for example a symlink to a short path. Deliver `AT11` to every detected stack in the build and review phases through stack `any` (including fixtures with `go.mod` and `mix.exs`, printing the rule line in build and a `Breach:` line in review with no recipes). Keep `AT1`, `AT2`, `AT3`, `AT7`, `AT8`, `AT9` and `AT10` word for word, and leave all other rules, recipes, routing and checks unchanged. Update the byte count of `rules/any/tests.md` in `INDEX.tsv` to equal its file size and add an `AT11` row to `SOURCES.md` following the existing tables.

## Decisions
- Add rule AT11 (the next unused AT id after existing AT10, placed after AT9) to rules/any/tests.md stating that a Unix domain socket path is limited to 104 bytes on macOS and 108 on Linux, that a deep TMPDIR makes tests creating sockets (daemons, PostgreSQL socket directories, runtime tests) fail with {:error, :einval}, and to keep TMPDIR short such as via a symlink to a short path. (decision: D1, round 1) (constraint: keep AT1, AT2, AT3, AT7, AT8, AT9 and AT10 word for word) (constraint: place AT11 after AT9 in rules/any/tests.md) (evidence: rules/any/tests.md; rules/phases.tsv) (source: request)
- Deliver AT11 to every detected stack in build and review phases through stack any using the existing kogen-canon rules embedding and routing without modifying Go code, routing, checks, or other rules and recipes. (decision: D2, round 1) (constraint: no Go code, routing, check or other rule/recipe changes) (evidence: rules.go; rules_test.go; INDEX.tsv) (source: request)
- Update the byte count column of rules/any/tests.md in INDEX.tsv to match its new file size while keeping stack, globs, keywords and kind unchanged, and add an AT11 row to SOURCES.md following the existing table. (decision: D3, round 1) (constraint: INDEX.tsv byte count equals the file size) (constraint: existing SOURCES.md rows stay) (evidence: INDEX.tsv; SOURCES.md) (source: request)

## Source comparison
- Addressed: Acceptance 1 and 2 (`rules/any/tests.md` defines `AT11`, the next unused AT id placed after `AT9`, containing `{:error, :einval}`, `104`, `108`, and stating to keep `TMPDIR` short because of the Unix domain socket path limit, including daemons, PostgreSQL socket directories, runtime tests, and a symlink to a short path); scenario "AT11 in rules/any/tests.md warns about socket path limits and short TMPDIR".
- Addressed: Acceptance 3 (built `kogen-canon rules` on a `go.mod` fixture and on a `mix.exs` fixture prints `AT11` in phase `build` and `Breach: AT11.` in phase `review` with no recipes in review); scenario "kogen-canon rules delivers AT11 to Go and Elixir projects in build and review".
- Addressed: Acceptance 4 (`AT1`, `AT2`, `AT3`, `AT7`, `AT8`, `AT9` and `AT10` preserved word for word, `INDEX.tsv` byte count equals the file size, `SOURCES.md` row for `AT11`, and `make check` via configured checks); scenarios 1 and 3 and existing Go checks.
- Omitted by scope: the lab run's 12 Elixir Runtime test failure count and ~100-byte lab `TMPDIR` length are motivating problem context and are not asserted as required literals in the rule text.

## Tests
- Rule AT11 in `rules/any/tests.md` placed after AT9 naming `{:error, :einval}`, `104`, `108`, socket path limits, keeping `TMPDIR` short, and preserving all seven existing lines (`AT1` through `AT10`) word for word: scenario "AT11 in rules/any/tests.md warns about socket path limits and short TMPDIR" (scenario)
- Delivery of AT11 in build and as `Breach: AT11.` in review on both a `go.mod` fixture and a `mix.exs` fixture via the built `kogen-canon` binary: scenario "kogen-canon rules delivers AT11 to Go and Elixir projects in build and review" (scenario)
- Exact `INDEX.tsv` byte count with unchanged routing columns and `SOURCES.md` row for AT11 preserving existing AT rows: scenario "INDEX.tsv byte count and SOURCES.md row match the updated file" (regression)
- Existing Go formatting, build, vet and test suite (`make check` / configured checks): `rules_test.go` (existing)

## Feasibility
- none
