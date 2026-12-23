# Refuse an unreadable folder in rules

Slug: canon-rules-refuses-an-unreadable-folder
Model: not applicable — a stateless command that reads a folder and prints an answer or one error line
Acceptance:
- .kogen/intents/canon-rules-refuses-an-unreadable-folder/acceptance.feature
- features/steps/canon-rules-refuses-an-unreadable-folder__rules.js

Agents get their rules from `kogen-canon rules <folder>`. For a wrong path the command prints nothing and exits 0, so the caller cannot tell a wrong path from a project without rules. The check command answers the same mistake correctly. Observed on main:

```
kogen-canon rules /nonexistent/x --phase build   ->  no output, exit 0
kogen-canon check /nonexistent/x                 ->  lstat /nonexistent: no such file or directory, exit 2
```

The cause is in `rules.go`: `detectStacks` skips detection when the folder cannot be resolved, and drops the errors met while walking the folder and while reading `mix.exs`, `go.mod`, `package.json` or `project.yml`. After this change `rules` with `--phase` refuses with exit 2 whenever it could not read what decides the answer. The silent answer is replaced; no option brings it back.

`kogen-canon check`, the usage line, the task file error, the order and wording of the rules, and the folders the search skips stay as they are. The canon files (`rules/`, `recipes/`, `INDEX.tsv`) are not edited.

## Decisions
- A folder that does not exist, is not a folder, or cannot be read ends the command with exit 2, nothing on standard output, and one line on standard error that names the path as it was given and the cause (decision: D1, round 1) (evidence: rules.go; main.go) (source: request)
- The same holds when a file that decides which rules apply, or a folder below the given one that the search does not skip, exists but cannot be read; the line names that file or folder as the given path joined with its place below it, also when the given path is a symbolic link, and the first one met ends the command (decision: D2, round 1) (evidence: rules.go; scan_directories.go) (source: request)
- The cause is the error text of the operating system: no such file or directory, not a directory, or permission denied (decision: D3, round 1) (evidence: check.go; main.go) (source: request)
- The files that decide which rules apply are the regular files the README lists as evidence: go.mod, mix.exs, package.json at any depth, project.yml, project.pbxproj, and cucumber-tools.sh and check-cucumber.js in a scripts folder; project.pbxproj is included although only its presence is used today (decision: D4, round 1) (evidence: rules.go; README.md) (assumption: the user confirms that an unreadable project.pbxproj is refused like the other evidence files) (source: request)
- Symbolic links below the folder stay ignored as today, except a package.json link at the root, which is followed as today and refused when its target exists but cannot be read (decision: D5, round 1) (evidence: rules.go) (source: request)
- A readable folder with none of the known project files keeps its present output and exit 0, and a file that can be read but whose content is not valid keeps its present result (decision: D6, round 1) (evidence: rules.go; rules_test.go) (source: request)
- File names given without --phase are still not read (decision: D7, round 1) (evidence: rules.go; README.md) (source: request)
- The README says in one paragraph that the command exits 2, and names every reason: wrong usage or phase, and a task file, folder or evidence file that cannot be read (decision: D8, round 1) (evidence: README.md) (source: request)
- Tests that remove read permission are skipped with a stated reason when the user can still open the file or folder (decision: D9, round 1) (evidence: rules_test.go) (source: request)
- This replaces the earlier decisions that a walk error is not reported and that exit 2 is only for usage, phase and an unreadable task file (decision: D10, round 1) (evidence: .kogen/intents/canon-rules-find-nested-go-modules/intent.md; .kogen/intents/canon-rules-find-nested-mix-apps/intent.md; .kogen/intents/kogen-canon-rules-command/intent.md; .kogen/intents/rules-command-uses-all-rules/intent.md) (source: request)

## Source comparison
- Addressed: Need 1 by D1 and D3, Need 2 by D2, D4 and D5, Need 3 and 4 by D6, Need 5 by D7 and D8.
- Addressed: acceptance items 1 to 5 of the request, in this order, by the scenarios on a missing path, on a regular file, on missing read permission, on kept answers, and on the repository's own checks. The kept answers were recorded from the command at commit 6f1bfe4, before the change.
- Superseded: D5 of canon-rules-find-nested-go-modules and of canon-rules-find-nested-mix-apps, D9 of kogen-canon-rules-command, and the matching decision of rules-command-uses-all-rules. No scenario or test of these asserts the silent answer, so their files stay as the record of what was approved then.
- Conflicting: none. The example of the check command names only `/nonexistent`; `rules` must name the whole path as it was given.

## Tests
- A missing path and a regular file are refused in every phase: new Go test in `rules_test.go`, and the first two scenario outlines (regression)
- An unreadable given folder, evidence file or subfolder is refused and named, directly and through a link: new Go test in `rules_test.go`, and the permission scenarios (regression)
- An unreadable folder that the search skips changes nothing: new Go test in `rules_test.go`, and its scenario (scenario)
- Readable and empty folders and a package.json with invalid content keep their answers: the kept-answer scenarios with the recorded output (scenario)
- Stack detection called directly by `TestRulesPhases`: update the call if the signature of `detectStacks` changes (unit)
- File names without `--phase` are not read: `TestRulesFiles` in `rules_test.go`, whose names mostly do not exist (existing)
- The README states when the command exits 2: its scenario (scenario)

## Feasibility
- none
