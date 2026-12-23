Feature: PD2 states what Repo.update_all does with updated_at
  This feature checks the rule as the built kogen-canon command prints it, and its source and size records.

  Scenario: The rules command prints the corrected PD2 in build and review
    Given canon-update-all-rule-states-the-truth: a fixture project whose mix.exs has these dependencies:
      """
      [{:phoenix, "~> 1.8"}, {:ecto_sql, "~> 3.13"}]
      """
    When canon-update-all-rule-states-the-truth: I run kogen-canon rules on it for the phases "build" and "review"
    Then canon-update-all-rule-states-the-truth: phase "build" prints one line starting with "PD2." that says:
      """
      Repo.update_all does not set updated_at
      the table has that column
      in the same update
      set: [updated_at: now]
      """
    And canon-update-all-rule-states-the-truth: phase "review" prints one line starting with "Breach: PD2." that says:
      """
      Repo.update_all does not set updated_at
      the table has that column
      in the same update
      set: [updated_at: now]
      """
    And canon-update-all-rule-states-the-truth: both phases still print these rules after it, word for word and in this order:
      """
      PD3. `:utc_datetime` drops microseconds; use `:utc_datetime_usec` when they matter.
      PD4. `Ecto.Enum` for fixed-value fields.
      PD5. Related writes run in one `Ecto.Multi` or `prepare_changes/2`.
      PD6. Read-then-write races use `lock: "FOR UPDATE"` or `optimistic_lock/2`.
      PD8. Process large result sets with `Repo.stream/2` inside a transaction.
      PD9. Match constraint names by suffix in `foreign_key_constraint/3`; validate forms with schemaless changesets and `apply_action/2`.
      PD10. Query helpers extend a base query with `exclude/2` or `select_merge/3`; do not copy it.
      """

  Scenario: The source and the index agree with the corrected rule
    Then canon-update-all-rule-states-the-truth: the SOURCES.md row of "PD2" contains "Ecto.Repo.update_all"
    And canon-update-all-rule-states-the-truth: the INDEX.tsv row of "rules/phoenix/ecto.md" records the size of the file in bytes
