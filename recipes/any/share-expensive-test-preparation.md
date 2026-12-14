1. Build the candidate once per revision and configuration. Share only immutable artifacts.
2. Give each worker private writable state. Rebuild when inputs change. Keep a separate clean install test.
3. Compare cold and warm timings separately. Check the same artifact and test identities in every worker.
