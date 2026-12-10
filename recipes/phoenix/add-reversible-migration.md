1. `mix phx.gen.schema <Context.Schema> <table> field:type` for a new table; `mix ecto.gen.migration <name>` for a change.
2. New column: nullable or with a default. Backfill in a second migration or a script, then add `null: false`.
3. `references(:t, on_delete: ...)` always stated.
4. `mix ecto.migrate && mix ecto.rollback && mix ecto.migrate`; all three succeed.
5. Update seeds and factories; run the context tests.
