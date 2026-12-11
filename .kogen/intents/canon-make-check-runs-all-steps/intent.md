# Run every make check step and report all failures

Slug: canon-make-check-runs-all-steps
Model: not applicable — the check script runs four independent commands and keeps no state between runs
Acceptance:
- .kogen/intents/canon-make-check-runs-all-steps/acceptance.feature
- features/steps/canon-make-check-runs-all-steps__check.js

The owner order (`factory-orders-current`, Fill the queue step 3 and doctor item 7) is that `kogen-canon/Makefile` `check:` must run every step instead of stopping at the first failure. `make check` today runs `gofmt`, `go build`, `go vet` and `go test` as serial recipe lines, so it stops at the first failing step. After this change `make check` runs the new `scripts/check.sh`, which always runs all four steps, prints the output of every failing step plus a summary, and exits non-zero when any step failed. The four-line serial recipe in the `check:` target of the Makefile is replaced by one line that invokes the script, with no alternative route kept. `.kogen/project.yaml` is not edited.

The four steps, run in this order from the directory `make check` runs in, each as a shell command exactly as written: `test -z "$(gofmt -l .)"`, `go build ./...`, `go vet ./...`, `GOFLAGS=-trimpath go test ./...`.

Output of `scripts/check.sh`, each on its own line: for every step, `PASS <command>` when it exits 0, or `FAIL <command>` followed by that step's combined stdout and stderr when it exits non-zero; then a summary line, `check: all 4 steps passed` when none failed, otherwise `check: <n> of 4 steps failed` with `<n>` the number of failed steps. The script exits 0 when every step passed and 1 otherwise, so `make check` exits 0 or non-zero accordingly.

## Decisions
- Every step always runs, whatever an earlier step did: a failing step never prevents a later step from running. (evidence: Makefile) (source: request)
- The script is invoked from the Makefile as `sh scripts/check.sh`, so it needs no executable bit. (decision: D2, round 1) (evidence: Makefile) (assumption: invoking through `sh` rather than relying on the file mode is acceptable) (source: request)
- The line forms `PASS <command>`, `FAIL <command>` and the summary lines are chosen here because the request asks only for the output of every failing step plus a summary; passing steps print only their `PASS` line. (decision: D3, round 1) (assumption: these output wordings are acceptable) (source: request)
- The step list is fixed in the script, as a constant list of the four commands, with no setting, flag or environment variable to choose steps. (decision: D4, round 1) (evidence: .kogen/project.yaml) (source: request)
- No comments, docstrings, fallbacks or config knobs are added to the code, and the checks in `.kogen/project.yaml` pass; `.kogen/project.yaml` is not edited. (decision: D5, round 1) (evidence: .kogen/project.yaml) (source: request)
- No AGENTS.md or GEMINI.md file is added, and Kogen gets no hard limits on time, size or tries from this change. (decision: D6, round 1) (source: request)
- scripts/check.sh runs the four fixed steps always, prints PASS/FAIL lines with failing output and a summary, exits 1 if any failed; Makefile check: invokes `sh scripts/check.sh` (decision: D1, round 1) (constraint: no comments, docstrings, fallbacks or config knobs) (constraint: do not edit .kogen/project.yaml) (evidence: Makefile; .kogen/project.yaml) (assumption: Output wording (PASS/FAIL lines, summary line) is chosen here; a scratch run of the correct overlay in a copy passed all 37 steps and each of the 7 wrong overlays failed its named step.) (source: request)

## Source comparison
- Addressed: the owner order `factory-orders-current` (Fill the queue step 3 and doctor item 7) about `kogen-canon/Makefile` `check:` is the whole Intent: the Makefile `check:` target invokes `scripts/check.sh`, which runs every step.
- Addressed: acceptance outcome 1 (`make check` exits 0 when all four steps pass) is the first scenario in acceptance.feature, which also requires the four `PASS` lines and the all-passed summary so the unchanged serial recipe does not satisfy it.
- Addressed: acceptance outcome 2 (gofmt and go test both fail in a temporary copy; build and vet still run; both failures reported in one run; non-zero exit) is the second scenario, using an unformatted Go file and a failing Go test added to a temporary copy.
- Addressed: the checks in `.kogen/project.yaml` pass, because the script runs the same four commands and the first scenario shows them all passing; no separate scenario.
- Omitted: editing `.kogen/project.yaml` is out of scope and protected.

## Tests
- `make check` exits 0 and reports all four steps passed when they all pass: first scenario in acceptance.feature through `make check` in a temporary copy (scenario)
- When formatting and go test fail, build and vet still run, both failures are reported with their output and a summary, and the exit is non-zero: second scenario in acceptance.feature (scenario)
- The project's configured checks pass: the existing configured checks in .kogen/project.yaml (existing)
- none: the script runs a fixed list of four commands and processes no collection of records.

## Feasibility
- none
