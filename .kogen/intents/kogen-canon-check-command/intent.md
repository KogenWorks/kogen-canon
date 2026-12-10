# Add the kogen-canon check command

Slug: kogen-canon-check-command
Model: not applicable — a stateless command that reads a directory tree and prints findings; no state transitions
Acceptance:
- .kogen/intents/kogen-canon-check-command/acceptance.feature
- features/steps/kogen-canon-check-command__check.js

`kogen-canon check <repo-dir>` runs the canon's checks against a repository and reports the problems the repository's own checks miss. It replaces nothing: the checks exist today only as prose in `checks/*.md`, and the command is the first thing that runs them. `main.go` currently only prints a usage line and exits 2; the command keeps that usage behavior for any other argument list.

The command detects the repository's stacks (Go when `<repo-dir>/go.mod` exists; Elixir when `<repo-dir>/mix.exs` exists), runs every check of those stacks, prints every finding in one run on stdout as `<check> <file>:<line> <one-line reason>`, then prints a count per check, and exits 1 when there is any finding and 0 otherwise.

Checks in this item:
- `go-test-fixed-sleep`: a `time.Sleep` call in a `_test.go` file that is not inside a loop which also checks a condition.
- `go-unconditional-skip`: a `t.Skip` call in a `_test.go` file that is not inside an `if`.
- `exunit-serial-without-reason`: an ExUnit test module with `async: false`, or with no `async:` option, whose path is not listed in `test/serial_reasons.txt`.
- `elixir-env-in-lib`: `System.get_env` or `Mix.env` under `lib/` outside a module whose name ends in `Config` or `Release`.

Each check has one line in `INDEX.tsv`, and its rule text in `checks/<stack>.md` names the check id.

## Decisions
- The command is `kogen-canon check <repo-dir>`; any other argument list keeps printing `usage: kogen-canon check <repo-dir>` on stderr and exiting 2. (evidence: main.go) (source: request)
- Stacks are detected per request: Go when a `go.mod` exists in `<repo-dir>`, Elixir when a `mix.exs` exists in `<repo-dir>`; only the checks of detected stacks run, so a Go test file without a `go.mod`, or an Elixir `lib/` file without a `mix.exs`, produces no finding. (constraint: a repository with both files runs all four checks) (evidence: checks/go.md; checks/elixir.md) (source: request)
- The command prints every finding in one run: it never stops at the first finding or the first check with findings. Each finding is one stdout line `<check> <file>:<line> <one-line reason>` with `<file>` relative to `<repo-dir>`, slash-separated, `<line>` 1-based; the reason is nonblank text on the same line. (constraint: exit 1 when there is any finding, 0 otherwise) (assumption: the user confirms repo-relative slash-separated paths in finding lines) (source: request)
- After all finding lines, one count line per check that ran, in the form `<check>: <count>`, including checks with count 0; a repository with no detected stack prints no count lines. The request fixes only "a count per check"; this form is chosen. (assumption: the user confirms the `<check>: <count>` form and that zero counts are printed for checks that ran) (source: request)
- `go-test-fixed-sleep` is evaluated on the Go AST of every `_test.go` file under `<repo-dir>` (skipping `.git`): a `time.Sleep(...)` call is excused when an enclosing `for`/`range` loop checks a condition, meaning its body contains an `if` statement, or it is a `for cond {}` loop (a condition and no init or post clause); otherwise it is reported at the line of the call. (assumption: the user confirms this reading of "a loop which also checks a condition"; counter-only loops such as `for i := 0; i < 3; i++ { time.Sleep(...) }` are reported) (source: request)
- `go-unconditional-skip` reports a `t.Skip(...)` call in a `_test.go` file when no enclosing statement is an `if`; the finding line is the line of the call. `t.Skipf` and `t.SkipNow` are not part of this check. (evidence: checks/any.md) (source: request)
- `exunit-serial-without-reason` examines `*_test.exs` files under `test/`. A test module is a `use <Name>` line where `<Name>` ends in `Case` (`ExUnit.Case`, `MyApp.DataCase`); its options may continue on following lines after a trailing comma. It is reported at the line of that `use` when `async:` is absent or not `true`, unless the file's repo-relative slash path is listed in `test/serial_reasons.txt`: one path per line, the first whitespace-separated field of each line, lines starting with `#` ignored. A missing `serial_reasons.txt` lists nothing. (assumption: the user confirms the `serial_reasons.txt` line format and that `*Case` modules count as ExUnit test modules) (source: request)
- `elixir-env-in-lib` examines `*.ex` files under `lib/`: every line containing `System.get_env` or `Mix.env` is reported at that line unless the innermost enclosing `defmodule` has a name ending in `Config` or `Release`. (evidence: checks/elixir.md) (source: request)
- Each check gets one `INDEX.tsv` line whose path column is `checks/<stack>.md#<check-id>`, with the stack, globs, keywords containing the id, the byte length of its rule line, kind `check`, and `-` in the last two columns; each rule line is appended to `checks/go.md` or `checks/elixir.md` and names the id in backticks. The existing file-level `checks/go.md` and `checks/elixir.md` lines stay, with their byte counts updated to the new file sizes. (evidence: INDEX.tsv; checks/go.md; checks/elixir.md; README.md) (assumption: the user confirms the `checks/<stack>.md#<id>` path form for per-check INDEX lines) (source: request)
- Implementation uses only the Go standard library (`go/parser`, `go/ast`) in package `main`; no setting, flag or environment variable is added. (evidence: go.mod; .kogen/project.yaml) (source: request)
- Command `kogen-canon check <repo-dir>`; other argument lists keep the existing usage line and exit 2 (decision: D1, round 1) (constraint: exit 1 when any finding, else 0) (evidence: main.go) (source: request)
- Stack detection by go.mod / mix.exs in the repo dir; only detected stacks' checks run (decision: D2, round 1) (constraint: both files present runs all four checks) (evidence: checks/go.md; checks/elixir.md) (source: request)
- Every finding printed in one run as `<check> <file>:<line> <reason>`, repo-relative slash paths, then count lines (decision: D3, round 1) (constraint: never stop at first finding) (assumption: Repo-relative slash-separated paths in finding lines are a choice the request does not state.) (source: request)
- Count lines `<check>: <count>` for each check that ran, including zero (decision: D4, round 1) (assumption: The count line form and zero-count printing are not stated by the request; user must confirm.) (source: request)
- go-test-fixed-sleep excuses a sleep inside a loop with an if in its body or a `for cond {}` loop (decision: D5, round 1) (assumption: The reading of 'loop which also checks a condition' is a choice; counter-only loops are reported.) (source: request)
- go-unconditional-skip reports t.Skip calls with no enclosing if; Skipf/SkipNow excluded (decision: D6, round 1) (evidence: checks/any.md) (source: request)
- exunit-serial-without-reason: *Case modules, async absent or not true, unless path listed in test/serial_reasons.txt (first field per line, # comments) (decision: D7, round 1) (assumption: serial_reasons.txt line format and *Case module scope not stated by the request.) (source: request)
- elixir-env-in-lib: lines with System.get_env or Mix.env in lib/**/*.ex unless innermost defmodule name ends in Config or Release (decision: D8, round 1) (evidence: checks/elixir.md) (source: request)
- INDEX.tsv per-check lines use path `checks/<stack>.md#<id>`, kind check; existing file-level lines keep with updated bytes (decision: D9, round 1) (evidence: INDEX.tsv; checks/go.md; checks/elixir.md; README.md) (assumption: Per-check INDEX line path form is a choice; user must confirm.) (source: request)
- Go standard library only, no setting/flag/env (decision: D10, round 1) (evidence: go.mod; .kogen/project.yaml) (source: request)

## Source comparison
- Build 1 (command, stack detection, finding format, count per check, exit codes): addressed by D1-D4 and scenarios "Go findings", "Elixir findings", "Clean repository", "Every finding in one run".
- Build 2 (four checks): addressed by D5-D8 and the same scenarios' exact finding tables.
- Build 3 (`INDEX.tsv` line and `checks/<stack>.md` id per check): addressed by D9 and the catalog step of "Every finding in one run".
- Acceptance 5 ("the checks in `.kogen/project.yaml` pass"): addressed by scenario "Existing checks", which runs the four configured checks (format, compile, vet, go-test).
- The request's "how to narrow" lab section is not available in this repository; D5-D8 are the narrowing choices made here and are marked as assumptions where they are not stated by the request.
- The `<check>: <count>` form, `serial_reasons.txt` line format and `INDEX.tsv` path form are not stated by the request; they are listed in Decisions as assumptions.

## Tests
- Go checks report a fixed sleep and an unconditional skip and excuse a polling-loop sleep and a skip inside an `if`: Go unit tests of the check functions on small fixture directories (unit)
- Elixir checks report an unlisted serial module and `System.get_env` outside Config/Release modules, and excuse listed modules and Config modules: Go unit tests on small fixture directories (unit)
- Go findings: scenario "Go findings" runs the built binary on a Go fixture (scenario)
- Elixir findings, and stack detection: scenario "Elixir findings" runs the built binary on an Elixir fixture that also holds a Go test file without `go.mod` (scenario)
- Clean repository exits 0 with no findings: scenario "Clean repository" (scenario)
- Every finding in one run, counts after findings, INDEX and rule-text coverage: scenario "Every finding in one run" (scenario)
- Existing configured checks keep passing: scenario "Existing checks" runs the checks of `.kogen/project.yaml` (existing)

## Feasibility
- none
