1. Sample the test database during the stall. Select pid, wait_event_type, wait_event and pg_blocking_pids(pid) from pg_stat_activity for the current database.
2. Correlate waiting and blocking transactions with fixture operations. A transactionid wait alone cannot distinguish duplicate inserts from competing updates.
3. On the fixture connection, compare granted relation locks in pg_locks before and after setup. Filter by pid = pg_backend_pid() and the table's regclass. A held lock alone does not prove another test waited.
4. If setup takes an exclusive table lock until rollback, seed only the required rows inside the test transaction when initialization is outside the behavior under test. Keep separate tests of initialization and concurrent writers.
5. Give independent fixtures distinct keys. Preserve intentional conflicts. Rerun with the same seed and report waits separately from wall time.
