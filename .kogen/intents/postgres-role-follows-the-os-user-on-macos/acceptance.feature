Feature: PostgreSQL local role rules
  This feature verifies rules/postgresql/roles.md, PostgreSQL build and review routing in the built
  kogen-canon rules command, INDEX.tsv metadata and SOURCES.md rows.

  Scenario: Rule file defines PostgreSQL role rules with a new two-letter prefix
    Then postgres-role-follows-the-os-user-on-macos: "rules/postgresql/roles.md" exists with rule lines using a new two-letter id prefix
    And postgres-role-follows-the-os-user-on-macos: "rules/postgresql/roles.md" states the local cluster, PGUSER, setup without fallback and environment-fact rules

  Scenario: kogen-canon rules hands the PostgreSQL role rules to stack postgresql in build and review only
    Given postgres-role-follows-the-os-user-on-macos: PostgreSQL and Go fixture repositories
    When postgres-role-follows-the-os-user-on-macos: I run the built kogen-canon rules command for build and review
    Then postgres-role-follows-the-os-user-on-macos: the PostgreSQL fixture prints the role rules containing "PGUSER" in build and as "Breach:" lines in review
    And postgres-role-follows-the-os-user-on-macos: the Go fixture prints neither "PGUSER" nor any PostgreSQL role rule in build or review

  Scenario: INDEX.tsv and SOURCES.md are consistent
    Then postgres-role-follows-the-os-user-on-macos: INDEX.tsv has a row for "rules/postgresql/roles.md" with stack "postgresql", globs "config/**,test/**,*.env*", kind "rules" and exact file byte size
    And postgres-role-follows-the-os-user-on-macos: SOURCES.md has a table row for every rule id in "rules/postgresql/roles.md"
