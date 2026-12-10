1. List modules calling `Application.put_env`, `System.put_env`, named ETS, `File.cd!` or fixed paths.
2. Give them one ExUnit `group:` so they run one after another while other modules stay async.
3. Restore state with `on_exit` that captures values first (`self()` is not the test pid there).
4. Prefer passing the value as an argument over changing global config.
