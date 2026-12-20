# Warn against polling ps -A in Go tests

Slug: go-code-must-not-poll-ps-on-a-timer
Model: not applicable — the change adds a recipe step and index metadata; there is no state machine or interacting state
Acceptance:
- .kogen/intents/go-code-must-not-poll-ps-on-a-timer/acceptance.feature
- features/steps/go-code-must-not-poll-ps-on-a-timer__rules.js

In `recipes/go/fix-slow-or-flaky-go-tests.md`, add step 7 after existing steps 1 to 6: when one package is much slower on one operating system, count calls to an external command such as `ps` in the code under test; code that runs `ps -A` on a ticker, in stop paths or in poll loops costs about 30 ms per call on macOS; track children by pid (the process group or `Wait`) or ask `ps -p <pid>` for one process; to prove the share, put a shim named `ps` on `PATH` for one run and compare the package time with and without it. Keep steps 1 to 6 of `recipes/go/fix-slow-or-flaky-go-tests.md` unchanged word for word. Update the `INDEX.tsv` row of `recipes/go/fix-slow-or-flaky-go-tests.md` to add keywords `ps -A` and `PATH` next to the existing keywords (`slow,flaky,race,Sleep,ps -A,PATH`) and update its byte count to equal the file size, while keeping stack `go`, globs `*_test.go`, and kind `recipes`. Keep all other rules, recipes, routing, and checks unchanged. Update the `INDEX.tsv` keywords assertion in earlier Intent `go-test-cache-needs-fixed-tmpdir` for `recipes/go/fix-slow-or-flaky-go-tests.md` to expect the added keywords while keeping every other assertion intact.

## Decisions
- Add step 7 after steps 1 to 6 in recipes/go/fix-slow-or-flaky-go-tests.md advising that when one package is much slower on one operating system, count calls to an external command such as ps in the code under test, noting ps -A on a ticker, in stop paths or in poll loops costs about 30 ms per call on macOS, tracking children by pid (the process group or Wait) or asking ps -p <pid> for one process, and proving the share by putting a shim named ps on PATH for one run and comparing package time with and without it. (decision: D1, round 1) (constraint: keep steps 1 to 6 word for word) (constraint: step 7 mentions ps -A, ps -p <pid> and PATH) (evidence: recipes/go/fix-slow-or-flaky-go-tests.md) (source: request)
- Update the INDEX.tsv row of recipes/go/fix-slow-or-flaky-go-tests.md to append keywords ps -A and PATH to the existing keywords (slow,flaky,race,Sleep,ps -A,PATH) and set its byte count to the exact file size while keeping stack go, globs *_test.go and kind recipes unchanged. (decision: D2, round 1) (constraint: INDEX.tsv byte count equals file size) (constraint: keep existing keywords slow,flaky,race,Sleep) (evidence: INDEX.tsv) (source: request)
- Deliver the updated fix-slow-or-flaky-go-tests recipe to stack go in the build phase when a task matches its keywords through the existing kogen-canon rules embedding and routing without changing Go code, routing, checks or other rules and recipes. (decision: D3, round 1) (constraint: no Go code, routing, check or other rule/recipe changes) (evidence: rules.go; rules_test.go; INDEX.tsv) (source: request)
- Update the INDEX.tsv keywords assertion for recipes/go/fix-slow-or-flaky-go-tests.md in earlier Intent go-test-cache-needs-fixed-tmpdir to expect slow,flaky,race,Sleep,ps -A,PATH while keeping every other assertion unchanged. (decision: D4, round 1) (constraint: keep every other assertion of earlier Intents unchanged) (evidence: .kogen/intents/go-test-cache-needs-fixed-tmpdir/acceptance.feature; features/steps/go-test-cache-needs-fixed-tmpdir__rules.js) (source: request)

## Source comparison
- Addressed: Acceptance 1 and 2 (`recipes/go/fix-slow-or-flaky-go-tests.md` step 7 with `ps -A`, `ps -p <pid>`, `PATH`, tracking children by pid or `ps -p <pid>` for one process, and proving the share with a shim on `PATH`); scenario "Step 7 of the Go slow-test recipe warns against polling ps -A and keeps steps 1 to 6".
- Addressed: Acceptance 3 and 5 (`INDEX.tsv` row for `recipes/go/fix-slow-or-flaky-go-tests.md` lists `ps -A` and `PATH` alongside `slow,flaky,race,Sleep` and exact byte size; steps 1 to 6 preserved word for word; `make check` via configured checks); scenarios 1 and 3 and existing Go checks.
- Addressed: Acceptance 4 (built `kogen-canon rules` on a `go.mod` fixture with a task file about a Go test package slow because code polls `ps -A` prints `Recipe fix-slow-or-flaky-go-tests` containing `ps -p <pid>` in phase `build`); scenario "kogen-canon rules delivers the updated Go slow-test recipe for a ps -A task".
- Addressed: earlier Intent `go-test-cache-needs-fixed-tmpdir` asserts the exact `INDEX.tsv` keywords string of `recipes/go/fix-slow-or-flaky-go-tests.md` and is updated to expect `slow,flaky,race,Sleep,ps -A,PATH`.
- Omitted by scope: December 2026 benchmark measurements (120 s, 63 s, 114 s, 58 s, 67 s, 1,415 processes, 9 ms, 76 subtests, 9 calls) are motivating context and not asserted.

## Tests
- Step 7 in `recipes/go/fix-slow-or-flaky-go-tests.md` covering `ps -A`, `ps -p <pid>`, `PATH`, tracking children by pid or `ps -p <pid>`, proving share with a `ps` shim on `PATH`, and keeping steps 1 to 6 word for word: scenario "Step 7 of the Go slow-test recipe warns against polling ps -A and keeps steps 1 to 6" (scenario)
- Built `kogen-canon rules` delivery of `Recipe fix-slow-or-flaky-go-tests` containing `ps -p <pid>` in phase `build` for a `go.mod` fixture with a `ps -A` slow Go test task: scenario "kogen-canon rules delivers the updated Go slow-test recipe for a ps -A task" (scenario)
- `INDEX.tsv` row of `recipes/go/fix-slow-or-flaky-go-tests.md` listing `ps -A`, `PATH` and existing keywords `slow,flaky,race,Sleep` with exact file byte count and unchanged stack/globs/kind: scenario "INDEX.tsv row of the Go slow-test recipe lists new keywords and exact byte count" (regression)
- Existing Go formatting, build, vet and test suite (`make check` / configured checks): `rules_test.go` and `recipe_routing_test.go` (existing)

## Feasibility
- none
