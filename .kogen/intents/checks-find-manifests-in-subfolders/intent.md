# Find manifests in subfolders for checks

Slug: checks-find-manifests-in-subfolders
Model: not applicable — the check command scans a repository tree and keeps no state between runs
Acceptance:
- .kogen/intents/checks-find-manifests-in-subfolders/acceptance.feature
- features/steps/checks-find-manifests-in-subfolders__check.js

`kogen-canon check <repo-dir>` today detects a stack only from `go.mod` or `mix.exs` at the repository root, so Go code in a subfolder such as `cli/` is skipped. After this change the command finds `go.mod` and `mix.exs` in the repository root and in any subfolder, and runs each stack's coded checks on the folder that holds its manifest. The command's usage, finding line form `<check> <file>:<line> <reason>`, per-check count lines and exit statuses are unchanged. `rules` stack detection and the checks themselves are unchanged; only where `check` looks for manifests and which files each stack's checks cover change. The root-only manifest detection in `checkRepository` (check.go) is replaced, with no alternative route kept.

## Decisions
- The manifest search has no depth cut-off: a `go.mod` or `mix.exs` is found in a folder at any depth, because the owner's decision is "No hard limits on time, size or tries anywhere in Kogen; only soft targets." (decision: D1, round 1) (evidence: check.go) (source: request)
- The stack's checks run on the files under the folder that holds its manifest and on no other files: Go checks cover `.go` files under a `go.mod` folder, and Elixir checks cover `lib/`, `test/` and `config/runtime.exs` of a `mix.exs` folder, each path taken relative to that folder, and the folder's own `test/serial_reasons.txt` lists its serial test modules by that folder-relative path. A Go manifest does not make Elixir checks run, and the reverse. (decision: D2, round 1) (evidence: check.go; check_test.go) (source: request)
- A folder holding both manifests, such as the repository root, runs both stacks' checks, exactly as a root with both manifests does today; a manifest at the root behaves as before. (decision: D3, round 1) (evidence: check.go; check_test.go) (source: request)
- A file under nested manifest folders of the same stack belongs to the nearest enclosing manifest folder, so each file is checked once and never twice. The per-test-db helper lookup is likewise scoped to one mix.exs folder's test files. (decision: D4, round 1) (assumption: the nearest manifest folder owns a file when manifests of one stack nest, as with Go modules and Elixir umbrella apps) (source: request)
- Reported file paths are relative to the repository directory given to the command, for example `cli/wait_test.go`, not relative to the manifest folder. (decision: D5, round 1) (assumption: repository-relative paths are what readers of the findings want) (source: request)
- The count lines list each check of every stack found anywhere in the repository once, as today, with each count totalling that check's findings across all manifest folders; a stack with no manifest anywhere prints no count lines. The `.git` folder stays skipped as today and no other folder is excluded. (decision: D6, round 1) (evidence: main.go; check.go) (source: request)
- No comments, docstrings, fallbacks or config knobs are added to the code, and the checks in .kogen/project.yaml pass. (decision: D7, round 1) (evidence: .kogen/project.yaml; Makefile) (source: request)

## Source comparison
- Addressed: acceptance outcome 1 (go.mod only in `cli/` runs Go checks on files under `cli/`) is the first scenario in acceptance.feature, which also shows a Go file outside `cli/` is not checked.
- Addressed: acceptance outcome 2 (go.mod in one subfolder, mix.exs in another) is the third scenario: Go checks on the first, Elixir checks on the second, and neither stack's checks on the other's files.
- Addressed: acceptance outcome 3 (manifest at the root behaves as before) is the fourth scenario, covering root `go.mod`, `mix.exs`, `test/serial_reasons.txt` and a nested Go file.
- Addressed: the owner decision (no depth cut-off) is the second scenario with a manifest five folders deep, and decision D1.
- Addressed: the checks in .kogen/project.yaml pass (final scenario `Existing checks`); the no comments, docstrings, fallbacks or config knobs rule is decision D7.
- Omitted: the `rules` command's stack detection and `package.json` (static-site) have no coded check and are not part of this request.

## Tests
- Manifests at any depth, including `cli/` and a deeply nested folder, run their stack's checks on the files under that folder with repository-relative paths: scenarios in acceptance.feature through the built `kogen-canon check` binary (scenario)
- A go.mod folder and a mix.exs folder side by side run only their own stack's checks, with each mix.exs folder's own serial reasons file: scenario in acceptance.feature (scenario)
- Nested manifests of one stack: each file is checked once by its nearest manifest folder, and test database helpers stay within their mix.exs folder: a new test in check_test.go (unit)
- Manifest at the root behaves as before: the root-manifest scenario in acceptance.feature and the existing TestGoChecks and Elixir tests in check_test.go (existing)
- The project's configured checks pass: the existing configured checks in .kogen/project.yaml (existing)
- none: the command reads every repository file by nature, so its work grows with the number of files, and the request asks for no bound on it.

## Feasibility
- none
