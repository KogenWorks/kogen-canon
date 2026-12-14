# Check Go package environment initializers

Slug: check-go-package-env-initializers
Model: not applicable — the change is a stateless source-scan rule of the check command
Acceptance:
- .kogen/intents/check-go-package-env-initializers/acceptance.feature
- features/steps/check-go-package-env-initializers__check.js

The `go-getenv` check classifies `os.Getenv` and `os.LookupEnv` calls inside function bodies only; package-level `var` values are skipped, so `import o "os"` with `var x = o.Getenv("TEST_FLAG")` and `import "os"` with `var x, ok = os.LookupEnv("BACKEND")` in `library/file.go` give no finding today. This Intent applies the same rule to package variable initializers, reusing the existing call classification with the operation flag false for package scope. Each matching call yields one `go-getenv` finding on its own source line, including calls through an aliased `os` import and calls in grouped `var ( ... )` declarations. An ordinary read such as `COLOR` at package scope stays clear. The existing harness, config and release handling, the function checks, the check IDs and the output format are unchanged. No other language gains a policy. Nothing is replaced or removed.

## Decisions
- Every `os.Getenv` or `os.LookupEnv` call inside a package-level `var` value (single, multi-name or grouped declaration, through any import alias of `os`) is classified by the existing go-getenv rule with operation false, so a test-only name (TEST_ prefix, _TEST suffix, _TEST_ inside) or a name containing BACKEND is reported and an ordinary name such as COLOR is not. (decision: D1, round 1) (evidence: go_checks.go; go_checks_test.go; checks/go.md) (source: request)
- Each matching call yields exactly one go-getenv finding on the line of that call; two matching calls on one line yield two findings, and no call is reported twice. (decision: D2, round 1) (evidence: go_checks.go; check.go) (source: request)
- Harness directories (testdata, test, tests, harness), config directories and release main packages keep their existing exemptions for package-scope calls exactly as for function calls: harness files are skipped entirely, and config and release-main files report only test-only names. (decision: D3, round 1) (evidence: go_checks.go; go_checks_test.go) (source: request)
- The package-scope scan and the function-body scan share one call classification; function checks, check IDs, finding reason text and counts output stay unchanged, and no setting, flag or other-language rule is added. (decision: D4, round 1) (evidence: go_checks.go; check.go; checks/go.md) (source: request)
- Permanent coverage is a Go test through checkRepository for the two failing inputs and the unchanged controls, plus CLI scenarios through the built command; every new Cucumber step and hook sets `{ timeout: -1 }` and no child command (go build, check) gets a timeout. (decision: D5, round 1) (evidence: go_checks_test.go; features/steps/detect-sibling-go-init-hook__check.js; .kogen/project.yaml) (source: request)

## Source comparison
- `import o "os"` with `var x = o.Getenv("TEST_FLAG")` reported (request failing input 1): addressed by scenario 1 and the Go test case "aliased test switch".
- `import "os"` with `var x, ok = os.LookupEnv("BACKEND")` reported (request failing input 2): addressed by scenario 2 and the Go test case "two-value backend lookup".
- Once per matching call on its actual line, grouped declarations: addressed by scenario 3 and the Go test case "grouped declarations".
- Ordinary COLOR read at package scope stays clear: addressed by scenario 4 and the Go test case "ordinary read".
- Harness, config and release handling preserved: addressed by scenario 5 and TestGoPackageEnvironmentExemptions; function checks preserved: scenario 6, the Go test case "function read in operation" and the existing TestGoEnvironmentAndInit.
- Keep check IDs and output; no new policy for other languages; no deadlines on new steps or subprocesses: nothing is added beyond the outcomes above; the step file sets `{ timeout: -1 }` and its commands carry no timeout.

## Tests
- A package variable initializer with a test-only or BACKEND environment read is reported once per call on its line (aliased os, two-value LookupEnv, grouped declarations): TestGoPackageEnvironment cases in go_checks_test.go (regression)
- An ordinary package-scope read is clear and function reads keep their classification: TestGoPackageEnvironment cases "ordinary read" and "function read in operation" (regression)
- Harness, config and release package variables stay exempt: TestGoPackageEnvironmentExemptions in go_checks_test.go (regression)
- Existing function checks, exclusions and init findings are unchanged: TestGoEnvironmentAndInit in go_checks_test.go (existing)
- The requested behavior holds through the real command: the six scenarios of acceptance.feature, run against the built kogen-canon binary (scenario)

## Feasibility
- none
