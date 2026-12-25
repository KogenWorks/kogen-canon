# Check Command Contract

Caller-visible contract for `kogen-canon check <repo-dir>`.

## CHK-1: Arguments and Invalid Go Modules

- `kogen-canon check <repo-dir>` requires exactly two arguments: `check` and `<repo-dir>`. Missing, extra, or unrecognized arguments exit 2, write a single usage line to standard error, and write nothing to standard output.
- A non-existent repository path or an invalid `go.mod` exits 2, writes an error to standard error, and writes nothing to standard output.

## CHK-2: Module Ownership, Symlinked Roots, and Skipped Directories

- Only Go files owned by a `go.mod` in their directory or an ancestor directory within the repository root are checked. Go files outside any `go.mod` are ignored, and a nested `go.mod` owns its own subtree independently of an outer `go.mod`.
- Running `kogen-canon check` against a symlinked repository root produces the same findings, relative paths, summary counts, and exit status as running against the resolved directory.
- Directories skipped during scanning — `.git`, `<root>/.kogen/local`, `deps` and `_build` alongside a non-directory `mix.exs`, and `node_modules` alongside a regular `package.json` — are not traversed even when located inside a `go.mod`-owned tree. Directories named `deps`, `_build`, or `node_modules` without their marker file are traversed normally.

## CHK-3: go-unconditional-skip

- In `*_test.go` files owned by a Go module, unconditional calls to `Skip`, `Skipf`, or `SkipNow` on any `*testing.T`, `*testing.B`, `*testing.F`, or `testing.TB` parameter are reported under `go-unconditional-skip`.
- Skip calls guarded by an `if` statement, a `switch` case body, or a `select` communication clause are conditional and not reported.

## CHK-4: go-getenv

- In production `.go` files owned by a Go module (excluding `testdata`, `test`, `tests`, and `harness` directories), calls to `os.Getenv`, `os.LookupEnv`, `os.ExpandEnv`, and `os.Environ` are reported under `go-getenv` when used inside operation functions (names containing `handle`, `serve`, or `backend`, or parameters of type `net/http.Request` or `net/http.ResponseWriter`), for test-only switches (`TEST_*`, `*_TEST`, `*_TEST_*`), or for `*BACKEND*` switches (including package-level variable initializers).
- Reads in `config`/`configuration` directories or packages (for `ExpandEnv`/`Environ`), non-test-only reads in `release` `main` packages (except `ExpandEnv` backend expansion), and calls on shadowed `os` identifiers are not reported.

## CHK-5: go-init

- In non-`main` production `.go` files owned by a Go module (excluding test and harness directories), a package `init()` function is reported under `go-init` if it calls an imported package other than `math`, `strings`, `strconv`, `bytes`, `regexp`, or `errors.New`, mutates an imported package global (including nested selector fields), or assigns a package-level function-typed hook variable declared in the same file or a sibling file of the same package.
- Pure `init()` functions, `package main` `init()`, and methods named `init()` are not reported.

## CHK-6: go-direct-provider-api

- In production `.go` files owned by a Kogen component module (module path base name `kogen` or `kogen-*`, including versioned paths such as `/v2`, but excluding `kogen-executor`), references to direct model provider API hosts or provider API key environment variable names are reported under `go-direct-provider-api`.
- Non-Kogen modules and `kogen-executor` are not reported under `go-direct-provider-api`.

## CHK-7: Output Format, Ordering, and Exit Codes

- Findings are printed as `<check> <relpath>:<line> <reason>`.
- When at least one `go.mod` is present, summary counts are printed after all findings as `<check>: <n>` in fixed order: `go-unconditional-skip`, `go-getenv`, `go-init`, `go-direct-provider-api`. When no `go.mod` is present, standard output is empty.
- Exit status is 0 when there are no findings, 1 when there is at least one finding, and 2 on usage, I/O, or parse errors.
