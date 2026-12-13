# Resolve the variable an init assigns for go-init

Slug: resolve-go-init-hook-variable-type
Model: not applicable — the change is a stateless source-scan rule of the check command
Acceptance:
- .kogen/intents/resolve-go-init-hook-variable-type/acceptance.feature
- features/steps/resolve-go-init-hook-variable-type__check.js

The `go-init` check reports a library init function that assigns a package-level function variable (a global hook). Today it decides whether the assigned package variable is a hook from its declaration alone: it misses a variable whose declared type is a named function type, misses a variable initialised with a declared function, and wrongly treats every name of a multi-name `var` group as a hook when any value in the group is a function literal. This Intent makes the check identify the actual package variable the init assigns and judge only that variable:

- `type Hook func() {}`-style named function types (declared in the same file or a sibling file of the package) make `var onStart Hook` a hook, so `onStart = func() {}` in an init is reported.
- `func noop() {}` with `var onStart = noop` makes `onStart` a hook, so `onStart = noop` in an init is reported.
- In `var count, cb = 1, func() {}` each name is judged by its own value: assigning only `count = 2` stays clean and assigning `cb` is reported.

Local closures and local variables that shadow a package variable stay clean, hooks declared in sibling files of the same directory and package are still found, and existing exclusions and findings are unchanged. Nothing is replaced or removed and no new rule is added.

## Decisions
- An init that assigns a package-level variable whose declared type is a named function type (a defined or aliased type whose underlying type is a func type, declared in the same file or a non-test sibling file of the same package) yields exactly one go-init finding at the init function's line. (decision: D1, round 1) (evidence: go_checks.go; go_checks_test.go; checks/go.md) (source: request)
- A package variable initialised with a package-level function declared in the same file or a non-test sibling file of the same package (`var onStart = noop`) counts as a hook; a variable initialised with any other non-literal value (for example `var limit = size` where `size` is data) does not. (decision: D2, round 1) (evidence: go_checks.go; checks/go.md) (source: request)
- In a `var` declaration with several names and values, each name is judged only by the value at its own position, so assigning `count` in `var count, cb = 1, func() {}` is clean and assigning `cb` is reported; a declaration with a type is judged by that type. (decision: D3, round 1) (evidence: go_checks.go) (source: request)
- A local closure or a local variable that shadows a package variable of the same name is never a match, and a named type that is not a function type never makes its variables hooks. (decision: D4, round 1) (evidence: go_checks.go; go_checks_test.go) (source: request)
- Sibling-file coverage, which uses non-test .go files of the same directory and package, and the existing exclusions (main packages, harness/testdata directories) and single-file findings stay as they are. (decision: D5, round 1) (evidence: go_checks.go; go_checks_test.go; features/steps/detect-sibling-go-init-hook__check.js) (source: request)
- No new setting, flag, option, comment or fallback; the fix lives in the existing go-init logic of `go_checks.go`. (decision: D6, round 1) (evidence: go_checks.go; checks/go.md) (source: request)
- Permanent regression coverage is a repository-level Go test through checkRepository for the reported and clean cases, plus CLI scenarios through the built command whose step file sets `{ timeout: -1 }` on every step and hook and gives no child command a timeout. (decision: D7, round 1) (evidence: go_checks_test.go; features/steps/detect-sibling-go-init-hook__check.js; .kogen/project.yaml) (source: request)

## Source comparison
- Request: init assigning `onStart = func() {}` to `var onStart Hook` with `type Hook func()` must report go-init: addressed by scenarios 1 and 2 and the Go test case "named function type".
- Request: `func noop() {}` with `var onStart = noop` and init `onStart = noop` must report: addressed by scenarios 3 and 4 and the Go test case "function value".
- Request: in `var count, cb = 1, func() {}` assigning only `count = 2` stays clean and assigning `cb` reports: addressed by scenarios 5 and 6 and the Go test cases "first name of a group" and "second name of a group".
- Request: keep local closures and shadows clean, preserve sibling-file coverage and existing controls: addressed by scenarios 7, 8 and 9, the Go test cases "local closure", "shadowed hook", "named data type", "data value", and the existing TestGoInitSiblingHook and TestGoEnvironmentAndInit.
- Request: exercise the real repository checker and run all checks: the scenarios run the built `kogen-canon check` command, and the Go tests call checkRepository; the configured checks (format, compile, vet, go-test) apply unchanged.
- Not wanted (comments, fallbacks, options, new rules, unrelated policy changes): nothing beyond the outcomes above is added; checks/go.md already documents go-init as global hooks.

## Tests
- A variable of a named function type, a variable initialised with a declared function, and the function-valued name of a mixed group are reported once at the init line: TestGoInitHookVariable cases "named function type", "named function alias", "function value" and "second name of a group" in go_checks_test.go (regression)
- The data name of a mixed group, a named non-function type, a non-function value, a local closure and a shadowing local supply no match: TestGoInitHookVariable cases "first name of a group", "named data type", "data value", "local closure" and "shadowed hook" (regression)
- Sibling-file hooks, existing exclusions and single-file findings are unchanged: TestGoInitSiblingHook and TestGoEnvironmentAndInit in go_checks_test.go (existing)
- The requested behavior holds through the real command, including types and functions declared in sibling files: the nine scenarios of acceptance.feature, run against the built kogen-canon binary (scenario)

## Feasibility
- none
