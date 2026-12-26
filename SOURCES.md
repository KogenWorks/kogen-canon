Source tags: codegen = KogenWorks/codegen shared/rules and shared/recipes (archived, history 2025-06..2026-08; testing.md first added 2026-05-26); elixirdrops = elixirdrops.net index read 2026-12-09; cursor_rules = optimumBA/cursor_rules (archived); kogen_credo/optimum_credo = checks in those repos (KogenCredo last commit 2026-10-28); owner chat = ~/.claude conversation of 2026-12-09; observed = counted in KogenWorks/kogen-loop on 2026-12-09.

Weak: tagged "general practice" (no owner source). Owner chat history gave only five coding corrections, all from 2026-11 to 2026-12; nothing older matched.

| id | source |
|---|---|
| AC2 | codegen _core/fail-loud + no-defensive-code; core.md prefs |
| AC4 | core.md prefs ("stay in scope") |
| AC5 | cursor_rules elixir_error_handling; elixir_ci |
| AC7 | codegen developer.md ("grep fn usage before removing") |
| AC8 | api-meaning-change-updates-old-scenarios (when a change gives a header, field or status code a new meaning, grep and update broken acceptance scenarios and tests in the same change) |
| AC9 | `audit-20261223/checks-from-builds/report.md`, 13–15 Dec 2026: 82 repair commits fixed hand-written Elixir, Cargo and `go.mod` regex or tokenizer readers; `elixir-menu` Review, 23 Dec: a flat regex failed to skip `<pre>` and `<code>` when rewriting HTML (`scripts/tag_outbound_links.py:42`) |
| AC10 | `checks-from-builds/report.md`, 18–23 Dec 2026: Review caught 23 undelivered requirements (20 Dec `halcyon-ios` `Sources/TodayView.swift:79`; 22 Dec `halcyon-ios` `Sources/InboxView.swift:1318`) and 8 out-of-scope edits or loosened test assertions (21 Dec `studio` `features/steps/s-changes.js:84`) |
| AC11 | behaviour-change-updates-the-spec (when a change alters behaviour stated in a repository's `spec/` folder, update the affected prose, scenarios, and models under `spec/` in the same change; never weaken a `spec/` scenario or invariant to make a Build pass) |
| AC12 | testing lessons of 25 December 2026 (before queueing a change that speeds up a check, run the real check to green and complete an independent defect hunt on the candidate) |
| AC13 | testing lessons of 25 December 2026 (when a change modifies shared test support, fixtures or helpers, re-run the earlier acceptance scenarios and tests that depend on it) |
| AT1 | codegen testing.md (regression test) |
| AT2 | codegen testing.md (behavior not loading); LiveView tests |
| AT3 | codegen testing.md (tautological count) |
| AT7 | skills optimize-ci (known-bad control) |
| AT8 | elixirdrops Req.Test; optimum_credo HttpClientInTest |
| AT10 | zero-tests-run-is-not-a-pass (zero executed tests with exit code 0 is not a pass) |
| AT11 | unix-socket-path-limit-short-tmpdir (Unix domain socket path limit is 104 bytes on macOS and 108 on Linux; deep TMPDIR causes `{:error, :einval}`) |
| AT12 | absence-assert-avoids-generated-text (a test proving unwanted text is absent must not search text containing a generated value with a case-insensitive or loose pattern; assert on the non-generated part or exact expected values) |
| AT13 | `audit-20261223/tests-audit/report.md`, 23 Dec 2026: port-0 bind-close-reuse races in `studio` (`endpoint_config_test.exs:20`, `oauth_fixture.ex:97`, `fixture_readiness_test.exs:172`); `kogen-verification` Review, 24 Dec 2026: a 1.5 s test deadline failed under load because setup consumed it (`verify/scenario_time_test.go:244`) |
| AG2 | codegen _core.md (seeds) |
| AI2 | skills optimize-ci |
| AI3 | skills optimize-ci |
| AI4 | skills optimize-ci |
| ES3 | codegen developer.md; cursor_rules elixir_code_generation |
| ES7 | sigil-text-must-not-hold-its-own-closer (uppercase sigil delimiter collisions cause `MismatchedDelimiterError`; use heredocs `"""`/`~S"""` or a non-occurring delimiter) |
| EI4 | elixirdrops Integer.parse/Decimal/DateTime drops |
| EE4 | elixirdrops System.cmd exit status |
| EE5 | elixirdrops + codegen developer.md (GenServer.call exit shape) |
| EN3 | elixirdrops compile_env vs runtime.exs |
| EN4 | codegen _core.md fail-fast config |
| EO1 | elixirdrops terminate/2 |
| EO6 | elixirdrops socket out of tasks |
| EO7 | otp-apps-used-by-code-go-in-extra-applications (OTP applications outside the default set such as `:inets` and `:ssl` go in `extra_applications` in `mix.exs`; `Application.ensure_all_started/1` does not replace the entry; failure text `module :http_util is not available`) |
| EX2 | elixirdrops ExUnit groups; kogen_credo SharedResourceGroup and SingletonTestGroup; `audit-20261223/tests-audit/report.md`, 23 Dec 2026: 65 grouped `studio` modules (538 tests) serialized around avoidable global state and fixed fixture keys, including 9 one-module groups |
| EX3 | elixirdrops start_supervised! |
| EX4 | elixirdrops on_exit self() |
| EX5 | no-short-inner-timeout-in-test-waits (`:sys.get_state/1` 5 s default timeout under lock or scheduler contention; ExUnit test timeout guards hangs) |
| EX6 | test-run-leaves-nothing-behind (orphan PostgreSQL servers and leftover run folders after SIGKILL) |
| EX7 | test audit of 23 December 2026 |
| EX8 | test audit of 23 December 2026 |
| EY1 | elixirdrops capture_log specific; codegen testing.md |
| EY2 | elixirdrops Req.Test; codegen req-test recipe |
| EY3 | elixirdrops describe blocks; optimum_credo |
| EY4 | elixirdrops flaky/seeds |
| EY5 | codegen recipe elixir-parallel-test-module-split |
| EY6 | general ExUnit practice (weak, no owner source): `mix test` takes a `file:LINE` argument |
| EY7 | `halcyon-server` Review, 22 Dec 2026: `get_in(body, ["card", "email"]) == nil` passed with `"email"` absent (`test/halcyon_web/controllers/card_controller_test.exs:75`); `elixirdrops` Review, 23 Dec 2026: deduplicating `Search.get_user_search_history` instead of `Search.list_search_histories` hid double writes (`test/elixir_drops_web/live/drop_live/show_test.exs:110`) |
| PS1 | owner chat 2026-12-09 (DataCase/ConnCase sandbox); mix phx.new generated cases |
| PS2 | owner chat 2026-12-09 |
| PS3 | owner chat 2026-12-09 (studio clones a database per test) |
| PS5 | mix phx.new test_helper and config/test.exs; owner chat 2026-12-09 |
| PU1 | mix phx.new DataCase; elixirdrops sandbox modes |
| PU2 | codegen recipe task-supervisor-sandbox-allowance |
| PU3 | owner chat 2026-12-09 (slow password hashing); phx.gen.auth default |
| PU4 | elixirdrops doctests via DataCase |
| PU5 | elixirdrops parallel partitions |
| PD2 | Ecto 3.15.0 documentation of `Ecto.Repo.update_all`, https://hexdocs.pm/ecto/3.15.0/Ecto.Repo.html#c:update_all/3 |
| PD5 | elixirdrops Multi/prepare_changes |
| PD6 | elixirdrops lock/optimistic |
| PD8 | elixirdrops Repo.stream |
| PD9 | elixirdrops constraint suffix, schemaless changesets |
| PD10 | elixirdrops exclude/select_merge |
| PM1 | codegen generators.md |
| PM7 | codegen _core.md |
| PL2 | elixirdrops connected? |
| PL3 | elixirdrops assign_async vs start_async |
| PL5 | elixirdrops temporary_assigns |
| PL6 | elixirdrops on_mount |
| PL7 | elixirdrops LiveView.JS |
| PL8 | codegen developer.md (handlers must wire the action) |
| PV1 | codegen testing-liveview.md |
| PV2 | codegen testing-liveview.md (render-proof) |
| PV3 | cursor_rules phoenix.mdc; codegen |
| PV4 | codegen testing-liveview.md |
| PV7 | codegen testing-liveview.md (Wallaby) |
| PC2 | codegen _core.md scope auth; elixirdrops |
| PC3 | elixirdrops Phoenix.Token, Replicate signatures |
| PC4 | elixirdrops Oban drops |
| PC5 | codegen developer.md (Oban unit trap); elixirdrops |
| PC6 | codegen recipe oban-ecto-multi-atomic-enqueue |
| GT1 | observed kogen-loop (317 t.Run) |
| GT3 | observed kogen-loop (158 TempDir, 218 Helper, 49 Cleanup) |
| GT4 | observed kogen-loop (53 errors.Is) |
| GT6 | general Go practice (weak, no owner source) |
| GT8 | general Go practice (weak) |
| GT9 | Go test cache keys on env vars read by tests (`os.TempDir()` reads `TMPDIR`); per-run `TMPDIR` defeats caching |
| GT10 | 23 Dec 2026, `audit-20261223/test-selection/report.md`: `studio/cli` Go tests read `../../priv` outside the Go module; `go test` caches package results without tracking external paths, producing false cached passes. Also, the command that runs one named test without the cache appears only in the keyword-gated flaky recipe |
| GC2 | general Go practice (weak) |
| GC6 | general Go practice (weak) |
| GC7 | general Go practice (weak) |
| GC8 | `kogen-build` Review, 23 Dec 2026, `build/review_retry.go:82`: a cleanup error from `restoreRoundIndex` was discarded instead of joined with `errors.Join`. Ignored `os.RemoveAll` errors are also catchable by `errcheck`/`golangci-lint` once enabled in repo checks |
| GC9 | `kogen-shaping` Review, 23 Dec 2026, `shape/history.go:440`: `os.ReadFile` followed symlinks where only regular files were allowed, requiring `os.Lstat` and `Mode().IsRegular()` |
| GC10 | `kogen` Review, 23 Dec 2026, `cli/native.go:274,301`: a local login command printed its sign-in URL before `127.0.0.1:1455` was open and exited before flushing the HTTP redirect response to the browser |
| GC11 | `kogen-shaping` Review, 24 Dec 2026, `shape/external.go:499`: `isNew` identified directories by inode alone; on ext4 a newly created `scratch-copy` reused the inode of deleted `cache/`, causing `shape_untracked_remove_failed` |
| WB2 | codegen static/developer.md |
| WB4 | codegen static/developer.md (multi-page) |
| WB5 | codegen static/developer.md |
| WB6 | codegen static/developer.md (visual styling mandate) |
| WB7 | codegen static/developer.md (goal-driven verification) |
| WB8 | codegen static/js.md |
| WB9 | codegen static/js.md |
| AS1 | `audit-20261224/course-lane/site/package.json` and `.gitignore`, 24 Dec 2026: `public/` is tracked static assets, `dist/` and `.astro/` are ignored build output |
| AS2 | `stack-menu` Review, 20 Dec 2026: edited source data left a stale generated claim until rebuilt and checked together (`menu/migrations/expo-react-native.json:19`) |
| AS3 | `elixir-menu` Review, 23 Dec 2026: a flat HTML regex failed to skip `<pre>` and `<code>`, and `startswith(('LICENSE', 'NOTICE'))` matched more than the exact filenames (`scripts/tag_outbound_links.py:42,60`) |
| AS4 | `elixir-menu` Review, 23 Dec 2026: a hardcoded `/usr/bin/google-chrome` failed `CANNOT START` with Chrome at `/usr/local/bin/google-chrome` (`features/steps/elixir-menu-sponsors-page-20261121__site.js:1`) |
| AS5 | carries forward WB9 (codegen static/js.md), which Astro sites no longer receive |
| IX1 | XcodeGen project.yml template settings checked with Xcode 27.2 (UILaunchScreen generation) |
| IX2 | XcodeGen project.yml template settings checked with Xcode 27.2 (scene manifest, indirect input events, orientations) |
| IX3 | XcodeGen project.yml template settings checked with Xcode 27.2 (MARKETING_VERSION and CURRENT_PROJECT_VERSION) |
| IX4 | XcodeGen project.yml template settings checked with Xcode 27.2 (Assets.xcassets AccentColor, AppIcon and global accent color) |
| IX5 | XcodeGen project.yml template settings checked with Xcode 27.2 (app-target Swift approachable concurrency and MainActor isolation) |
| IX6 | XcodeGen project.yml template settings checked with Xcode 27.2 (ENABLE_USER_SCRIPT_SANDBOXING: YES) |
| IX7 | XcodeGen project.yml template settings checked with Xcode 27.2 (current iOS deploymentTarget) |
| IX8 | XcodeGen project.yml template settings checked with Xcode 27.2 (verify against built app Info.plist) |
| IX9 | App Transport Security local networking exception (`NSAppTransportSecurity` with `NSAllowsLocalNetworking: YES` in `info.properties` on the app target in `project.yml`, never `NSAllowsArbitraryLoads`) for iOS simulator tests calling a local HTTP stand-in server |
| ID1 | XCUITest acceptance driver reads screen from one snapshot (`snapshot()`) or by `accessibilityIdentifier` |
| ID2 | XCUITest acceptance driver never walks a live element query (e.g. `allElementsBoundByIndex`) while elements can disappear (`Failed to get matching snapshot`) |
| ID3 | XCUITest acceptance driver reports every value read in one pass at the end; app side gives each value a stable identifier |
| ID4 | XCUITest acceptance driver finds every control by `accessibilityIdentifier`, never by label or visible text (such as `app.buttons["Retry"]`); label is compared only as a value after finding by identifier; app side gives every control a stable identifier without visible text |
| IS1 | halcyon-ios, 22 Dec 2026: `.task(id: currentCard?.taskId)` missed reloads across sibling cards of one task (`InboxView.swift:909`) |
| IS2 | halcyon-ios, 21 Dec 2026: voice race needed `cancelListening()`/`cancelAll()` (`FindView.swift:288`); 20 Dec: missing `!isToggling` guards (`TaskDetailView.swift:63`) |
| IS3 | halcyon-ios, 20 Dec 2026: global `pendingTaskWrites.isEmpty` blocked other days (`TodayStore.swift:445`); 22 Dec: cache hid fresh server fields (`FindView.swift:183`) |
| IS4 | halcyon-ios, 23 Dec 2026: `FlowLayout` proposed `.unspecified` (`Components.swift:644`); 24 Dec: newline filled a 275 pt bubble (`Components.swift:1377`) and an 8-line strip clipped the newest words (`Components.swift:1313`) |
| IS5 | halcyon-ios, 20 Dec 2026: `NoticeBanner` overlapped `removeChoice` (`TaskDetailView.swift:100`) |
| IS6 | halcyon-screen-in-10-min-20261224: a picture wrapping a message greedily differed from the built screen because `Text` moved a single last word to the next line |
| IT1 | halcyon-ios, 20–24 Dec 2026: `README.md` omits `-only-testing:`; halcyon-screen-in-10-min-20261224: builders told to look at the screen only through one build-and-screenshot command finished their edits on three real phone screens in 90 to 170 seconds |
| IT2 | halcyon-ios, 20 Dec 2026: `TodayTaskStore()` read the simulator `areas.json` and broke `check test` (`HalcyonTests.swift:985`) |
| ID5 | halcyon-ios, 23 Dec 2026: `spawnSync` timed out driver polls after 10 s (`connect-screen`, `cd235e3`) |
| ID6 | halcyon-ios, 23 Dec 2026: `BeforeAll` burned 43 of 120 s (`c829406`); 23–24 Dec: Connect UI took 40–57% (`halcyon-speed`); 23 Dec: `Save Password?` broke drivers (`missed-repeat-question`) |
| ID7 | halcyon-screen-in-10-min-20261224: builders wrote their own driver instead of keeping stand-in server, launch and element helpers in one shared place |
| ID8 | halcyon-screen-in-10-min-20261224: builders picked a simulator by name instead of taking the simulator identifier from the environment |
| ID9 | halcyon-screen-in-10-min-20261224: iOS screen-change practice rule; the test run judges a unit test rather than reading its source |
| ID10 | halcyon-screen-in-10-min-20261224: in two runs a builder added an invisible filler element so a test could find the only entry of a list |
| IP1 | halcyon-ios, 23 Dec 2026: `.shadow` halos, 6–18 pt drift and wrong radii (`InboxView.swift:935,954,1166`) |
| IP2 | halcyon-ios, 22 Dec 2026: mismatched preview (`ScreenPreview.swift:343`); `sourceGlyph` and invented logos |
| IP3 | halcyon-screen-in-10-min-20261224: builders told to look at the screen only through one build-and-screenshot command finished their edits on three real phone screens in 90 to 170 seconds |
| IP4 | halcyon-screen-in-10-min-20261224: builders ran acceptance scenarios to look at a screen; builders told to look only through one build-and-screenshot command finished their edits on three real phone screens in 90 to 170 seconds |
| IP5 | halcyon-screen-in-10-min-20261224: iOS screen-change practice rule for comparing a capture with the picture from top to bottom |
| CS1 | Cucumber step files share one World and untagged hooks (including `After`) run after every scenario of every feature |
| CS2 | Cucumber step-file cross-step state belongs under a slug-scoped World key or module variables, never generic keys (`repos`, `state`, `fixtures`) |
| CS3 | Cucumber `After` hooks clean up only what their own file created and tolerate other shapes under the World instead of throwing `object is not iterable` |
| CS4 | Search other Cucumber step files for the same name before adding a World key |
| CS5 | `studio-release-record-v2`, Build `67f64e25`, 19 Dec 2026: a step opening an HTTP server and calling `spawnSync` deadlocked (23 min `build_blocked`); `connect-screen/report.md`, 23 Dec 2026: cross-step `spawnSync` killed an open iOS driver (`cd235e3`) |
| CS6 | `connect-screen/report.md`, 23 Dec 2026: `BeforeAll` build hooks burned 43 of 120 s on unrelated Intents (`c829406`) |
| CS7 | `elixir-menu` Review, 23 Dec 2026: hardcoded `/usr/bin/google-chrome` failed `CANNOT START` on a host with `/usr/local/bin/google-chrome` (`features/steps/elixir-menu-sponsors-page-20261121__site.js:1`) |
| PR1 | Local PostgreSQL cluster on macOS initialized by `initdb` has a superuser named after the OS user and may have no `postgres` role |
| PR2 | Test and dev PostgreSQL config reads the role from `PGUSER` instead of hardcoding `postgres` |
| PR3 | Setup either sets `PGUSER` to an existing role or runs `createuser -s postgres`; a missing role stops with its own error without fallback |
| PR4 | `role "postgres" does not exist` is an environment fact to fix in setup, not a code failure to retry |

Recipes: sandbox, processes-under-sandbox, partition: owner chat 2026-12-09 + mix phx.new + elixirdrops. migration, liveview-handler: codegen. parallelize, split, groups, flaky, req-test: elixirdrops + codegen recipes (elixir-parallel-test-module-split, flaky-test-fix, req-test-stub-external-http) + skills optimize-ci. Go recipes: observed kogen-loop + general practice. add-vite-page: codegen static/developer.md. fast-elixir-check: two measured speed-up steps of 24 December 2026. canonical-id-slug-urls: recurring URL canonicalization pattern across DB-backed web apps (26 December 2026).
ExUnit measurement: Mix.Tasks.Test (https://mix.hexdocs.pm/Mix.Tasks.Test.html), ExUnit.Case (https://hexdocs.pm/ex_unit/ExUnit.Case.html), and the request's Mix 1.20.4 probe.
Checks: names verified against file lists in optimum_credo and kogen_credo clones; golangci/staticcheck lists are general practice.
| PT1-PT8 | studio suite session 2026-12-09 (RESULT.md, LOG.md, CONVERT.md): PT1 223s to 146s; PT2 616s to 426s; PT3 https://www.postgresql.org/docs/current/explicit-locking.html#ADVISORY-LOCKS and https://www.postgresql.org/docs/current/sql-set-transaction.html; PT4 CONVERT.md rule 3; PT5 CONVERT.md rule 5; PT6 146s to 90s; PT7 wall time varied 50 to 105s for identical code; PT8 RESULT.md lessons |

Test performance recipes (any, Cucumber, Ecto, PostgreSQL) draw on Studio's
parallel installed checks (3b0bb25), concurrent schema tests (dbe479a9)
and Canon's existing ExUnit and Phoenix SQL Sandbox examples. Worker counts
are comparison points, not defaults. Database cloning is an isolation option,
not a measured speedup for other projects.

Studio, 14 December 2026. One application database passed 1,759 tests on
seeds 47123 and 447163. Concurrent product IDs collided across workspaces.
The coordination tests now check distinct PostgreSQL backends. The installed
fixture trial reproduced connection exhaustion with four daemon pools and
18 ordinary slots. Smaller pools preserved four workers and all 21 scenarios.
These results support isolation and capacity checks. No speedup is implied.

PostgreSQL fixture locks, Studio SharedDecisionsTest, 14 December 2026.
At seed 86541, pg_locks showed ExclusiveLock on identity_operators in
10 of 10 setups using operator carry-over and 0 of 10 using a fixture
insert. That single-module trial passed 1,769 tests. Extending direct inserts
to other fixtures exposed SQLSTATE 40P01 at lock_operator_session
during Room authorization. The setup-only measurement missed the
later lock upgrade. The direct-insert change was withdrawn.

Independent writer barrier: Studio coordination tests and the 14 December 2026
probe in ~/Areas/Kogen/research/studio-db-drop-20261214/evidence.md. Two
backends produced one winner; a one-connection pool timed out before release.
The barrier does not prove SQL overlap.

Studio trigger isolation, 14 December 2026: waits27/findings.md and Studio
commit b4cbc58974a6a00ce7871c0ba1ad7e1cb5e8ce50. A private schema isolated
test-created trigger locks from concurrent writers; three seeded suites passed.
