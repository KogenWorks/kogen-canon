1. Use a private database only when a rollback cannot model the behavior under test. Keep migration tests on their original upgrade path.
2. Migrate an empty test template once per schema and configuration. Close all connections to it before cloning a unique database per isolated worker.
3. Reset mutable state between tests. Close worker connections before dropping their clones. Rebuild the template when migrations change.
