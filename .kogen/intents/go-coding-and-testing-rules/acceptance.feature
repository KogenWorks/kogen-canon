Feature: Go rules for cleanup errors, file checks, listeners, inodes and test runs
  This feature runs the built kogen-canon rules command on fixture folders and
  file names, and reads the canon files that list the rules.

  Scenario: A Go folder gets the new rules and other stacks do not
    Given go-coding-and-testing-rules: a folder with only the file "go.mod" containing "module example.com/demo"
    When go-coding-and-testing-rules: I run kogen-canon rules on the folder in the phases build, review and doctor
    Then go-coding-and-testing-rules: the phases build and doctor print each of these lines:
      """
      GC8. Propagate cleanup errors with `errors.Join` instead of discarding state-restore or teardown errors.
      GC9. Verify regular-file mode with `os.Lstat` (`Mode().IsRegular()`) before reading paths where symlinks are forbidden.
      GC10. Bind a local listener (`net.Listen`) before printing or returning its address, and flush HTTP responses before exiting the process.
      GC11. Never identify files or directories across delete-and-create operations by inode alone, because filesystems such as ext4 reuse freed inodes immediately.
      GT10. Run one Go test by name during edits (the run flag with that test's name, together with `-count=1`), and pass `-count=1` (or keep fixtures inside the Go module) whenever a test reads files outside the module directory because `go test` caching ignores external paths.
      """
    And go-coding-and-testing-rules: the phases review and doctor print "Breach: " followed by each of these lines:
      """
      GC8. Propagate cleanup errors with `errors.Join` instead of discarding state-restore or teardown errors.
      GC9. Verify regular-file mode with `os.Lstat` (`Mode().IsRegular()`) before reading paths where symlinks are forbidden.
      GC10. Bind a local listener (`net.Listen`) before printing or returning its address, and flush HTTP responses before exiting the process.
      GC11. Never identify files or directories across delete-and-create operations by inode alone, because filesystems such as ext4 reuse freed inodes immediately.
      GT10. Run one Go test by name during edits (the run flag with that test's name, together with `-count=1`), and pass `-count=1` (or keep fixtures inside the Go module) whenever a test reads files outside the module directory because `go test` caching ignores external paths.
      """
    Given go-coding-and-testing-rules: a folder with only the file "mix.exs" containing "defmodule Demo.MixProject do end"
    When go-coding-and-testing-rules: I run kogen-canon rules on the folder in the phases build, review and doctor
    Then go-coding-and-testing-rules: no phase prints a line that starts with one of "GC8. GC9. GC10. GC11. GT10.", with or without "Breach: " before it
    Given go-coding-and-testing-rules: a folder with only the file "project.yml" containing "targets:"
    When go-coding-and-testing-rules: I run kogen-canon rules on the folder in the phases build, review and doctor
    Then go-coding-and-testing-rules: no phase prints a line that starts with one of "GC8. GC9. GC10. GC11. GT10.", with or without "Breach: " before it

  Scenario: A Go file name gets the rules of its kind
    When go-coding-and-testing-rules: I run kogen-canon rules on the file name "build/foo.go"
    Then go-coding-and-testing-rules: it prints the text of each of these rules:
      """
      GC8. Propagate cleanup errors with `errors.Join` instead of discarding state-restore or teardown errors.
      GC9. Verify regular-file mode with `os.Lstat` (`Mode().IsRegular()`) before reading paths where symlinks are forbidden.
      GC10. Bind a local listener (`net.Listen`) before printing or returning its address, and flush HTTP responses before exiting the process.
      GC11. Never identify files or directories across delete-and-create operations by inode alone, because filesystems such as ext4 reuse freed inodes immediately.
      """
    When go-coding-and-testing-rules: I run kogen-canon rules on the file name "build/foo_test.go"
    Then go-coding-and-testing-rules: it prints the text of each of these rules:
      """
      GT10. Run one Go test by name during edits (the run flag with that test's name, together with `-count=1`), and pass `-count=1` (or keep fixtures inside the Go module) whenever a test reads files outside the module directory because `go test` caching ignores external paths.
      """

  Scenario: The rule files keep their rules and gain exactly the new lines
    Then go-coding-and-testing-rules: the file "rules/go/code.md" holds exactly these lines:
      """
      - GC2. `context.Context` is the first parameter and is never stored in a struct.
      - GC6. Accept interfaces, return structs; declare the interface where it is used.
      - GC7. No `init()` side effects and no package-level mutable state.
      - GC8. Propagate cleanup errors with `errors.Join` instead of discarding state-restore or teardown errors.
      - GC9. Verify regular-file mode with `os.Lstat` (`Mode().IsRegular()`) before reading paths where symlinks are forbidden.
      - GC10. Bind a local listener (`net.Listen`) before printing or returning its address, and flush HTTP responses before exiting the process.
      - GC11. Never identify files or directories across delete-and-create operations by inode alone, because filesystems such as ext4 reuse freed inodes immediately.
      """
    And go-coding-and-testing-rules: the file "rules/go/tests.md" holds exactly these lines:
      """
      - GT1. Table-driven: a `[]struct{name string; ...}` and `t.Run(tc.name, ...)` per case. Check: `grep -c 't.Run(' *_test.go`
      - GT3. Files via `t.TempDir()`, cleanup via `t.Cleanup`, helpers start with `t.Helper()`.
      - GT4. Compare errors with `errors.Is`/`errors.As`, never message text.
      - GT6. Failure messages say `got` and `want`.
      - GT8. Stub at an interface the consumer declares; no mocking library.
      - GT9. The Go test cache keys on environment variables a test reads, and `os.TempDir()` reads `TMPDIR`, so a per-run `TMPDIR` turns every `go test` run into a cache miss; export one fixed `TMPDIR` and one fixed `GOCACHE` for repeated runs and compare timings only under the same values.
      - GT10. Run one Go test by name during edits (the run flag with that test's name, together with `-count=1`), and pass `-count=1` (or keep fixtures inside the Go module) whenever a test reads files outside the module directory because `go test` caching ignores external paths.
      """

  Scenario: INDEX.tsv and SOURCES.md record the new rules and the unit tests pass
    Then go-coding-and-testing-rules: INDEX.tsv states the byte size that "wc -c" gives for "rules/go/code.md"
    And go-coding-and-testing-rules: INDEX.tsv states the byte size that "wc -c" gives for "rules/go/tests.md"
    And go-coding-and-testing-rules: the INDEX.tsv rows have these values:
      | path | keywords | check_could_replace | model_follows_unprompted |
      | rules/go/code.md | error,context,panic,interface,init,errors.Join,Lstat,Listen,inode | GC2:revive context-as-argument;GC6:none;GC7:gochecknoinits,gochecknoglobals;GC8:none;GC9:none;GC10:none;GC11:none | GC2:yes;GC6:yes;GC7:yes;GC8:no;GC9:no;GC10:no;GC11:no |
      | rules/go/tests.md | go test,t.Run,table,t.Parallel,TempDir,-run,-count=1,cache | GT1:golangci thelper;GT3:golangci thelper,usetesting;GT4:errorlint;GT6:none;GT8:none;GT9:none;GT10:none | GT1:yes;GT3:yes;GT4:yes;GT6:unknown;GT8:unknown;GT9:no;GT10:no |
    And go-coding-and-testing-rules: SOURCES.md has exactly one row with a source for each of "GC8 GC9 GC10 GC11 GT10"
    And go-coding-and-testing-rules: the command "go test ./..." passes in the repository
