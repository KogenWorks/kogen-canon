1. Confirm SQLSTATE 40P01. Capture both transactions, their statements and granted and requested locks from pg_locks before the cycle resolves.
2. Reproduce with two connections and explicit barriers. Acquire resources in a consistent order.
3. For disposable transactional DDL, establish a savepoint before setup, assert the result, then roll back to and release that savepoint. Verify independent writers still overlap.
