1. `go test -race -count=1 ./... -run X`; for flakes `-count=200 -run X`.
2. Slowest: `go test -json ./... | jq -r 'select(.Elapsed>1)|[.Package,.Test,.Elapsed]|@tsv'`.
3. Replace `time.Sleep` with a channel, `context` or deadline poll.
4. Add `t.Parallel()` after removing shared package variables; use `t.TempDir()` for files.
5. `t.Setenv` forbids `t.Parallel()`; pass the value in as a parameter instead.
6. First check that repeated runs share one fixed `TMPDIR` and `GOCACHE` before timing or speeding up a Go suite, because a per-run `TMPDIR` defeats the `go test` cache (see `GT9` and `AI4`).
