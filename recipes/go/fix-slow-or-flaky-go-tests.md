1. `go test -race -count=1 ./... -run X`; for flakes `-count=200 -run X`.
2. Slowest: `go test -json ./... | jq -r 'select(.Elapsed>1)|[.Package,.Test,.Elapsed]|@tsv'`.
3. Replace `time.Sleep` with a channel, `context` or deadline poll.
4. Add `t.Parallel()` after removing shared package variables; use `t.TempDir()` for files.
5. `t.Setenv` forbids `t.Parallel()`; pass the value in as a parameter instead.
6. First check that repeated runs share one fixed `TMPDIR` and `GOCACHE` before timing or speeding up a Go suite, because a per-run `TMPDIR` defeats the `go test` cache (see `GT9` and `AI4`).
7. When one package is much slower on one operating system, count calls to an external command such as `ps` in the code under test; code that runs `ps -A` on a ticker, in stop paths or in poll loops costs about 30 ms per call on macOS; track children by pid (the process group or `Wait`) or ask `ps -p <pid>` for one process; to prove the share, put a shim named `ps` on `PATH` for one run and compare the package time with and without it.
