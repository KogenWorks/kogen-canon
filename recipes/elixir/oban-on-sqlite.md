1. Use the Lite engine with `ecto_sqlite3`: `config :my_app, Oban, engine: Oban.Engines.Lite, repo: MyApp.Repo, queues: [default: 10]`.
2. Create the tables in a migration: `def up, do: Oban.Migration.up()` and `def down, do: Oban.Migration.down()`.
3. Add `jason` as a dependency in `mix.exs`; it is not pulled in by Oban on SQLite.
4. Set `busy_timeout: 5000` on the repo config to avoid `database is locked` errors.
5. Verified: scheduling, queue limits, cancel, restart survival, retry then discard, unique.
6. Not verified: Oban Web, one file shared with application tables under load, and the default notifier (the verification run used `Oban.Notifiers.PG`).
7. In tests using `Oban.Testing`, pass `perform_job/3` explicit options engine: Oban.Engines.Lite and notifier: Oban.Notifiers.PG; `use Oban.Testing, repo: MyApp.Repo` alone defaults to `Oban.Engines.Basic` and `Oban.Notifiers.Postgres` and raises `expected :notifier`.
