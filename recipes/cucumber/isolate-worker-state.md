1. Give each worker a private home, database, report path and dynamically allocated port. Share only the immutable candidate.
2. Create fresh scenario state in each World or equivalent. Reset writable fixtures between scenarios, including after failures.
3. Stop only processes owned by that worker. Run scenarios together and in reverse order to expose leaks.
