Feature: Canon drops the rules that decide nothing
  This feature runs the built kogen-canon rules command on fixture folders and
  reads the canon files that list the rules. The ids of the removed rules are
  not used again. The sizes and SHA-256 values of the Go folder are the answers
  of the command before the removal.

  Scenario: A Phoenix folder no longer gets the removed rules
    Given canon-drops-rules-that-decide-nothing: a folder with only the file "mix.exs" containing:
      """
      defmodule Shop.MixProject do
        use Mix.Project
        defp deps, do: [{:phoenix, "~> 1.8"}]
      end
      """
    When canon-drops-rules-that-decide-nothing: I run kogen-canon rules on the folder in the phases build, review and doctor
    Then canon-drops-rules-that-decide-nothing: no phase prints a line that starts with one of these ids and a full stop, with or without "Breach: " before it:
      """
      PS4 EO5 PV6 PM3 PM5 ES6 EI1 EE3 EO2 EO3 EO4 PD3 PD4 PM2 PL1 PL4 PL9 PL10 EE2 EI3 PV5
      """
    And canon-drops-rules-that-decide-nothing: the phases build and doctor still print each of these lines:
      """
      PD2. `Repo.update_all` does not set `updated_at`; when the table has that column, set it in the same update (`set: [updated_at: now]`).
      PD5. Related writes run in one `Ecto.Multi` or `prepare_changes/2`.
      PD6. Read-then-write races use `lock: "FOR UPDATE"` or `optimistic_lock/2`.
      EX1. Tests run in parallel by default; keep modules `async: true`.
      EX2. Remove node-wide state before grouping around it: pass values as arguments, use test-unique names, or start shared processes once in `test_helper.exs`; put only unavoidable shared state in an ExUnit `group:` shared by the modules that touch it, never a one-module group.
      EX5. Inside a test, do not put a short or default time limit on a wait that only reads process state or looks something up (for example `:sys.get_state(pid, :infinity)` instead of `:sys.get_state(pid)`); the ExUnit test timeout is the guard against a real hang — remove inner limits, never raise them (this does not change the bounded barrier waits of race tests in step 4 of `recipes/ecto/isolate-sandbox-owners.md`).
      EO6. Pass async tasks the values they need, not the socket, conn or whole struct.
      EO7. When code uses a module of an OTP application outside the default set (`:inets`, `:ssl`, `:crypto`, `:public_key`, `:xmerl`, `:os_mon`, `:runtime_tools` and the like), add that application to `extra_applications` in `mix.exs` in the same change (`:inets` for `:httpc`, and `:ssl` as well for HTTPS); this is a project manifest change the code needs at run time, not a new dependency, starting it by hand with `Application.ensure_all_started/1` does not replace the entry, and the failure text to recognise is `module :http_util is not available`.
      ES7. Literal text that may contain brackets, quotes or parentheses goes in a heredoc (`"""` or `~S"""`) or in a sigil whose delimiter does not occur in the text; an uppercase sigil such as `~S(...)` cannot hold its own closing delimiter and a backslash does not help (`MismatchedDelimiterError`, e.g. `~S(see (1))` fails). Long fixed texts (prompts, templates, messages) always go in a heredoc.
      AT12. A test proving unwanted text is absent must not search text containing a generated value (a random id or a signed token) with a case-insensitive or loose pattern; assert on the part of the text that is not generated or on exact expected values instead (for example, do not refute a short case-insensitive pattern against a row that holds a random id, because the id can match it by chance).
      PT3. `pg_advisory_xact_lock` acquires a transaction-level advisory lock that is released at transaction end. A session-level advisory lock such as `pg_advisory_lock` persists until explicitly unlocked or the session ends. `SET TRANSACTION ISOLATION LEVEL` applies only to the current transaction; it is not a lock. A SQL Sandbox owner can keep its transaction open longer than an operation, causing real contention. Exercise intended contention with independent transactions on separate connections. Preserve production lock semantics; do not globally switch off locks to make tests pass.
      """
    And canon-drops-rules-that-decide-nothing: the phases review and doctor still print each of these lines:
      """
      Breach: PD2. `Repo.update_all` does not set `updated_at`; when the table has that column, set it in the same update (`set: [updated_at: now]`).
      Breach: PD5. Related writes run in one `Ecto.Multi` or `prepare_changes/2`.
      Breach: PD6. Read-then-write races use `lock: "FOR UPDATE"` or `optimistic_lock/2`.
      Breach: EX1. `async: false` without a stated reason.
      Breach: EX2. node-wide state not removed or shared across one multi-module group while keeping tests async.
      Breach: EX5. Inside a test, do not put a short or default time limit on a wait that only reads process state or looks something up (for example `:sys.get_state(pid, :infinity)` instead of `:sys.get_state(pid)`); the ExUnit test timeout is the guard against a real hang — remove inner limits, never raise them (this does not change the bounded barrier waits of race tests in step 4 of `recipes/ecto/isolate-sandbox-owners.md`).
      Breach: EO6. Pass async tasks the values they need, not the socket, conn or whole struct.
      Breach: EO7. When code uses a module of an OTP application outside the default set (`:inets`, `:ssl`, `:crypto`, `:public_key`, `:xmerl`, `:os_mon`, `:runtime_tools` and the like), add that application to `extra_applications` in `mix.exs` in the same change (`:inets` for `:httpc`, and `:ssl` as well for HTTPS); this is a project manifest change the code needs at run time, not a new dependency, starting it by hand with `Application.ensure_all_started/1` does not replace the entry, and the failure text to recognise is `module :http_util is not available`.
      Breach: ES7. Literal text that may contain brackets, quotes or parentheses goes in a heredoc (`"""` or `~S"""`) or in a sigil whose delimiter does not occur in the text; an uppercase sigil such as `~S(...)` cannot hold its own closing delimiter and a backslash does not help (`MismatchedDelimiterError`, e.g. `~S(see (1))` fails). Long fixed texts (prompts, templates, messages) always go in a heredoc.
      Breach: AT12. A test proving unwanted text is absent must not search text containing a generated value (a random id or a signed token) with a case-insensitive or loose pattern; assert on the part of the text that is not generated or on exact expected values instead (for example, do not refute a short case-insensitive pattern against a row that holds a random id, because the id can match it by chance).
      Breach: PT3. `pg_advisory_xact_lock` acquires a transaction-level advisory lock that is released at transaction end. A session-level advisory lock such as `pg_advisory_lock` persists until explicitly unlocked or the session ends. `SET TRANSACTION ISOLATION LEVEL` applies only to the current transaction; it is not a lock. A SQL Sandbox owner can keep its transaction open longer than an operation, causing real contention. Exercise intended contention with independent transactions on separate connections. Preserve production lock semantics; do not globally switch off locks to make tests pass.
      """

  Scenario: A Go folder gets the same answer as before
    Given canon-drops-rules-that-decide-nothing: a folder with only the file "go.mod" containing:
      """
      module example.com/demo
      """
    When canon-drops-rules-that-decide-nothing: I run kogen-canon rules on the folder in the phases build, review and doctor
    Then canon-drops-rules-that-decide-nothing: the answers have these sizes and SHA-256 values:
      | phase | bytes | sha |
      | build | 11033 | 865eff8b49dccaad25e2960718be85cf17c833256f628ed8c14a3cd44ad3cc1e |
      | review | 5355 | 27a778a2b8e603f4219b0814b4c7cd442c659ea41eacb8d235a4cc0b5823a6ab |
      | doctor | 16785 | 8c0e745362243482751fd84f440df0126b0f17f7dae5dac5f46bb2c78d054f0b |

  Scenario: INDEX.tsv agrees with the rule files
    Then canon-drops-rules-that-decide-nothing: no row of INDEX.tsv names one of these rules:
      """
      PS4 EO5 PV6 PM3 PM5 ES6 EI1 EE3 EO2 EO3 EO4 PD3 PD4 PM2 PL1 PL4 PL9 PL10 EE2 EI3 PV5
      """
    And canon-drops-rules-that-decide-nothing: every row of INDEX.tsv of the kind "rules" states the size of its file
    And canon-drops-rules-that-decide-nothing: these rule files and their rows of INDEX.tsv keep these rules in this order and these globs and keywords:
      | file | rules | globs | keywords |
      | rules/elixir/style.md | ES1 ES3 ES7 | **/*.ex,**/*.exs | spec,impl,struct,with,case,sigil,heredoc,MismatchedDelimiterError |
      | rules/elixir/idioms.md | EI4 | **/*.ex,**/*.exs | tuple,defdelegate,Decimal,DateTime,params |
      | rules/elixir/errors.md | EE4 EE5 | **/*.ex,**/*.exs | rescue,raise,System.cmd,GenServer.call,timeout |
      | rules/elixir/otp.md | EO1 EO6 EO7 | lib/**/*.ex | GenServer,Task,Supervisor,Registry,init,inets,httpc,extra_applications |
      | rules/phoenix/sandbox.md | PS1 PS2 PS3 PS5 | test/**,config/test.exs,test/support/** | DataCase,ConnCase,sandbox,Repo,test database,clone |
      | rules/phoenix/ecto.md | PD2 PD5 PD6 PD8 PD9 PD10 | lib/**,priv/repo/** | Ecto,Repo,preload,query,Multi,update_all |
      | rules/phoenix/migrations.md | PM1 PM7 | priv/repo/migrations/** | migration,references,index,rename |
      | rules/phoenix/liveview.md | PL2 PL3 PL5 PL6 PL7 PL8 | lib/**/*_live*.ex,lib/**/*.heex,lib/**/*_web/** | LiveView,mount,assign,stream,phx- |
      | rules/phoenix/liveview-tests.md | PV1 PV2 PV3 PV4 PV7 | test/**/*_live_test.exs,test/**/live/** | LiveView,render_click,element,live( |

  Scenario: SOURCES.md has no row for a removed rule
    Then canon-drops-rules-that-decide-nothing: SOURCES.md has no row for any of these rules:
      """
      PS4 EO5 PV6 PM3 PM5 ES6 EI1 EE3 EO2 EO3 EO4 PD3 PD4 PM2 PL1 PL4 PL9 PL10 EE2 EI3 PV5
      """
    And canon-drops-rules-that-decide-nothing: SOURCES.md keeps one row for each of these rules:
      """
      ES3 ES7 EI4 EE4 EE5 EO1 EO6 EO7 PS1 PS2 PS3 PS5 PD2 PD5 PD6 PD8 PD9 PD10 PM1 PM7 PL2 PL3 PL5 PL6 PL7 PL8 PV1 PV2 PV3 PV4 PV7
      """

  Scenario: The README says when a rule is removed
    Then canon-drops-rules-that-decide-nothing: README.md says:
      """
      A rule is removed in the same change that adds a check deciding it, or when reading shows that breaking it causes no fault.
      """

  Scenario: The repository's own checks pass
    Then canon-drops-rules-that-decide-nothing: make check passes in the repository
