# Detect indirect global hook initializers

Slug: detect-indirect-global-hook-initializers
Model: not applicable — the change is a stateless source-scan rule of the check command
Acceptance:
- .kogen/intents/detect-indirect-global-hook-initializers/acceptance.feature
- features/steps/detect-indirect-global-hook-initializers__check.js

The `go-init` check reports a library init function that installs a package-level function variable (a global hook). Today it recognises a hook initialised with a function literal or directly with a declared function (`var hook = noop`), but misses a hook initialised through another variable or an explicit conversion. With `func noop() {}`, `var first = noop`, `var second = first` and an init that assigns `hook`, it reports `var hook = noop` but misses `var hook = first`, `var hook = second` and `var hook = (func())(noop)`.

This Intent makes go-init report an init that assigns such a hook once, at the init location, including when the package-local declarations are split across sibling files of the same package. The direct positive case is preserved. Variables are followed to the correct binding and value inside grouped declarations; cycles and unknown names stop without a finding. Scalar chains, local shadows, test files, main packages and isolated harnesses stay clean, and existing exclusions are unchanged. Nothing is replaced or removed, and no new rule or dependency is added.

## Decisions
- An init that assigns a package function variable initialised with another package variable that is a hook, with a chain of such variables, or with an explicit conversion to a function type (`(func())(noop)`, or a named function type such as `Handler(noop)`) yields exactly one go-init finding at the init function's line, however many hooks the init assigns. (evidence: go_checks.go; go_checks_test.go) (source: request)
- A variable reference or conversion type is resolved against the package-wide declarations: the init file plus non-test sibling files of the same directory and package. Inside a grouped declaration each variable is judged only by the value at its own name position, so `var count, first = 1, noop` makes `first` a hook and `count` not. A variable already visited while following a chain ends the search without a finding, and a name that resolves to nothing is not a hook. (evidence: go_checks.go; go_checks_test.go) (source: request)
- Scalar chains (`var limit = size` where `size` is data), local shadows of a package variable, test files, main packages and harness or testdata directories stay clean, and the existing sibling-file and single-file findings are unchanged. (evidence: go_checks.go; go_checks_test.go) (source: request)
- No new setting, flag, option, comment, fallback or external dependency; the fix lives in the existing go-init logic of `go_checks.go`. Acceptance runs the built `kogen-canon check` command on real temporary Go files with steps that set `{ timeout: -1 }` and no child command timeout, so new asynchronous work has no inherited deadline. (evidence: go_checks.go; features/steps/resolve-go-init-hook-variable-type__check.js; scripts/check.sh) (source: request)
- A library init that assigns a package function variable initialised through another package variable, through an explicit conversion to a function type, or through a chain of such variables yields exactly one go-init finding at the init function's line. (decision: D1, round 1) (constraint: report the init location once) (constraint: preserve the direct var hook = noop positive case) (evidence: go_checks.go; go_checks_test.go) (assumption: none) (source: request)
- Variable references and conversions resolve against the package-wide object map (same file plus non-test sibling files of the same package); each variable is judged by its own name position in a grouped declaration; a visited-variable set stops cycles and unresolved names are not hooks. (decision: D2, round 1) (constraint: scalar chains, local shadows, test files, main packages, harness directories stay clean) (evidence: go_checks.go; go_checks_test.go) (assumption: none) (source: request)
- No new rule, option, comment, fallback or dependency; the change lives in the existing go-init logic of go_checks.go and its go test; acceptance steps use {timeout: -1} and give child commands no timeout. (decision: D3, round 1) (constraint: no inherited deadlines for new asynchronous acceptance work) (evidence: go_checks.go; features/steps/resolve-go-init-hook-variable-type__check.js; scripts/check.sh) (assumption: none) (source: request)
- No new rule, option, comment, fallback or external dependency; the change lives in the existing go-init logic of go_checks.go and its go test; acceptance steps use {timeout: -1} and give child commands no timeout. (decision: D4, round 1) (constraint: no inherited deadlines for new asynchronous acceptance work) (evidence: go_checks.go; features/steps/resolve-go-init-hook-variable-type__check.js; scripts/check.sh) (assumption: none) (source: request)

## Source comparison
- Request: `var hook = first`, `var hook = second` and `var hook = (func())(noop)` with an init assigning `hook` must be reported once at the init location; the direct `var hook = noop` stays reported: addressed by scenarios 1 to 5 (including a named function type conversion) and the Go test cases "variable value", "variable chain" and "function conversion".
- Request: package-local declarations split across sibling files: addressed by scenario 6.
- Request: correct binding and value in grouped declarations, safe stop on cycles and unknowns: addressed by scenarios 7 to 9.
- Request: scalar chains, local shadows, test files, main packages and isolated harnesses stay clean, existing exclusions preserved: addressed by scenarios 9 to 11 and the existing TestGoInitSiblingHook and TestGoEnvironmentAndInit.
- Request: exercise the repository checker on real temporary Go files, no new rule or dependency, run make check: scenarios run the built command on temporary files; the Go test calls checkRepository; `make check` runs the four configured steps unchanged.
- Request Decisions from the Room (repeated code, modules before library, no AGENTS.md/GEMINI.md, no hard limits): no new surface, file or limit is added by this change, so they impose no further obligation.
- Not wanted (comments, fallbacks, options, anything beyond the outcomes): nothing beyond the outcomes above is added.

## Tests
- A hook initialised through another variable, a chain of variables or an explicit function conversion is reported once at the init line: new cases "variable value", "variable chain", "function conversion" and "grouped binding" in TestGoInitHookVariable in go_checks_test.go (regression)
- A scalar chain, a cycle, an unknown name and a shadowing local supply no match: new cases "scalar chain", "variable cycle", "unknown value" and "shadowed chain" in TestGoInitHookVariable (regression)
- Sibling-file hooks, exclusions and single-file findings are unchanged: TestGoInitSiblingHook and TestGoEnvironmentAndInit in go_checks_test.go (existing)
- The requested behavior holds through the real command on real temporary Go files, including declarations split across sibling files: the eleven scenarios of acceptance.feature, run against the built kogen-canon binary (scenario)

## Feasibility
- none
