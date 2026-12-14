# Detect go-init through versioned imports

Slug: detect-go-init-versioned-imports
Model: not applicable — the change is a stateless source-scan rule of the check command
Acceptance:
- .kogen/intents/detect-go-init-versioned-imports/acceptance.feature
- features/steps/detect-go-init-versioned-imports__check.js

The `go-init` check (GC7, no init side effects) builds a map from the name a file uses for an import to the import path. For an unaliased import it uses the last path element, so `import "example.com/metrics/v2"` is named `v2` and `func init() { metrics.Register() }` in a non-main library returns no finding, while unsuffixed and explicitly aliased imports are found. This Intent makes the unaliased name of an import whose last element is a canonical major version suffix (`v2` to `v9`, `v10` and above) the path element before the suffix, so `metrics` is recognised for `example.com/metrics/v2` and `example.com/metrics/v10`. An explicit name, including blank and dot, always replaces inference. `v1`, `v02` and trailing numbers inside an element (for example `queue3`) are not suffixes and keep the last path element as their name. The existing go-init finding is reported once on the init declaration. Exclusions (main packages, harness and testdata directories, the excluded standard packages) and all other output are unchanged. Nothing is removed or replaced. No module resolution or network access is involved.

## Decisions
- The unaliased name of an import path whose last element is a canonical major version suffix is the element before the suffix, using the same convention as the Kogen component check in direct_provider.go (`v2`-`v9`, or `v` followed by a number of two or more digits not starting with zero); that convention is shared by one helper instead of being repeated. (evidence: go_checks.go; direct_provider.go) (source: request)
- An explicit import name, including blank (`_`) and dot (`.`), replaces inference: for `import m "example.com/metrics/v2"` only `m` names the import, so a local variable called `metrics` calling `Register` is not an import call. (evidence: go_checks.go) (source: request)
- `v1`, `v02` and other trailing numbers are not major version suffixes: such an import keeps the last path element as its name (`example.com/metrics/v1` stays `v1`, `example.com/queue3` stays `queue3`). (evidence: go_checks.go; direct_provider.go) (source: request)
- The existing go-init finding is reported once on the init declaration, however many versioned-import calls the init contains. (evidence: go_checks.go) (source: request)
- Existing exclusions and output are preserved: main packages, harness and testdata directories, the standard packages already excluded, the finding text and the check output format do not change. (evidence: go_checks.go; go_checks_test.go) (source: request)
- No setting, flag, option or fallback is added, and no dependency or module resolution happens; the name is inferred from the import path text only. (evidence: go_checks.go) (source: request)
- Coverage is a focused Go test through checkRepository for direct unaliased `/v2` and `/v10` calls, an explicitly aliased call, blank and dot names, `v1`/`v02`/trailing-number paths, and unaffected local calls including a local `metrics` variable when the package uses a different explicit alias, plus CLI scenarios that check the actual output of the built command. New Cucumber steps and hooks set `{ timeout: -1 }` and no subprocess gets a timeout, so no new deadline exists. (evidence: go_checks_test.go; features/steps/detect-sibling-go-init-hook__check.js; .kogen/project.yaml) (source: request)
- The inference also applies to the other import-name uses of the same map (net/http parameters, os.Getenv); with the standard-library paths that this changes (for example math/rand/v2) the behavior was already path-prefix based and no exclusion list is widened. (evidence: go_checks.go) (assumption: the user accepts that the shared import-name map is corrected for all of its uses, not only for init) (source: request)
- Infer the unaliased import name from the path element before a canonical major version suffix, sharing one helper with the existing convention in direct_provider.go; explicit names including blank and dot override; v1, v02 and trailing numbers are not suffixes; finding reported once per init (decision: D1, round 1) (evidence: go_checks.go; direct_provider.go; go_checks_test.go) (assumption: Scratch run in a copy (not authoritative): the correct overlay passed all 9 scenarios, the unfixed tree failed 4, and each of 7 wrong overlays failed its named scenario. Behavior for an import path such as example.com/v2 (suffix directly after the host) was not specified and is not tested.) (source: request)

## Source comparison
- Problem: unaliased `example.com/metrics/v2` and `/v10` init calls give no go-init finding: addressed by scenarios 1 and 2 and the Go test cases for `/v2` and `/v10`.
- Wanted: infer the name by the canonical major version suffix convention of direct_provider.go: addressed by the shared helper decision and by the v1, v02 and trailing-number scenarios (6 and 7).
- Wanted: explicit names including blank and dot override inference: scenarios 4, 5 (different explicit alias plus a local `metrics` variable) and 6 (blank and dot).
- Wanted: report the existing finding on the init declaration once: scenario 3 (two calls, one finding).
- Wanted: preserve exclusions and existing output; unsuffixed and explicitly aliased calls keep being detected: scenarios 4 and 9, and TestGoEnvironmentAndInit unchanged.
- Wanted: focused Go tests for direct, explicitly aliased and unaffected local calls: the Go test below; verify actual Canon output for the missed cases: the CLI scenarios run the built binary.
- Wanted: no network, no module resolution, no deadlines on new steps or subprocesses: decisions above and the timeout-free step file.

## Tests
- An unaliased `/v2` or `/v10` import is named by the element before the suffix and its init call is reported once at the init line: TestGoInitVersionedImports cases in go_checks_test.go via checkRepository (regression)
- Explicitly aliased calls are reported, a local `metrics` variable beside a different explicit alias is not, blank and dot names override inference: TestGoInitVersionedImports cases (regression)
- `v1`, `v02` and trailing-number paths keep the last element as their name and do not infer: TestGoInitVersionedImports cases (regression)
- Existing exclusions, same-file and sibling hooks and single-file findings are unchanged: TestGoEnvironmentAndInit and TestGoInitSiblingHook in go_checks_test.go (existing)
- The missed cases and their counterexamples through the real command: the nine scenarios of acceptance.feature run against the built kogen-canon binary (scenario)

## Feasibility
- none
