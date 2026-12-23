# Leave Elixir checks to Credo

Slug: canon-leaves-elixir-checks-to-credo
Model: not applicable — the change removes stateless file checks and adds no state
Acceptance:
- .kogen/intents/canon-leaves-elixir-checks-to-credo/acceptance.feature
- features/steps/canon-leaves-elixir-checks-to-credo__check.js

`kogen-canon check` no longer reads Elixir or Rust source and no longer looks for repeated blocks in any language. Most findings of these checks were judged noise, and Credo already does the Elixir work on the syntax tree in each project's own checks, where a finding stops a Build.

Removed checks: `duplicate-code-block`, `exunit-serial-without-reason`, `swallowed-errors`, `elixir-env-in-lib`, `handwritten-test-db`, `per-test-db`, `home-config-defaults`, `go-test-fixed-sleep`, and the Rust half of `go-direct-provider-api`. No replacement reader is added.

Removed code: the files `elixir.go`, `elixir_extra.go`, `elixir_char_literal.go`, `handwritten_db.go` and `duplicate_blocks.go`; in `check.go` everything only the removed checks use (the Mix and Cargo manifests, serial reasons, test sources, the sleep branch and `containsIf`); in `direct_provider.go` the Cargo.toml name reader. Removed tests: `duplicate_blocks_test.go`, `elixir_char_literal_test.go`, `elixir_env_boundary_test.go`, `elixir_env_inline_test.go`, `elixir_env_scope_test.go`, `elixir_env_sigil_escape_test.go`, `elixir_extra_test.go`, `elixir_hash_literal_test.go`, `elixir_heredoc_env_test.go`, `elixir_quoted_env_test.go`, `elixir_swallowed_multiline_test.go`, `elixir_swallowed_sections_test.go`, `exunit_multiline_test.go`, `handwritten_db_interpolation_test.go`, `handwritten_db_module_test.go` and `handwritten_db_sigil_test.go`.

Canon files: the rows of the removed checks leave `rules/checks.tsv` and `INDEX.tsv`, and their lines leave `checks/elixir.md`, `checks/any.md` and `checks/go.md`. In the `INDEX.tsv` rows of `rules/any/reuse.md` and `rules/elixir/exunit.md`, AR1 and EX1 say `none`. Rule AR1 keeps its text and loses only the trailing reference ` Check: duplicate-code-block.`. `README.md` says: "Elixir checks belong in Credo" and "Canon keeps no reader for Elixir source".

Unchanged for Go: `go-unconditional-skip`, `go-getenv`, `go-init` and `go-direct-provider-api`, printed in that order by `kogen-canon check`. Finding the stacks of a repository, and the rules and recipes `kogen-canon rules` gives it, do not change apart from the reference in AR1. The skipping of `.git`, `.kogen/local`, `deps`, `_build` and `node_modules` does not change; it still looks for `mix.exs` and `package.json` by name only.

Go tests: in `rules_test.go`, `check_test.go` and `check_symlink_test.go` the expected check lists shrink to the four Go checks for a folder with `go.mod` and to none for any other stack, static sites included. TestRustDirectProvider, TestGoSleepImports, TestCheckSkipsSymlinkedSerialReasons and the other tests of removed checks in these files go. Tests of kept behaviour that use a fixed sleep, also in `scan_directories_test.go`, use an unconditional skip on a `*testing.T` parameter instead.

Earlier acceptance: 57 records test only removed checks and are retired file by file below. The records that stay lose the lines and fixtures of the removed checks; their complete new contents are part of this package, and Build applies them exactly. Their `intent.md` and `controls.json` stay as the record of what was approved then.

This change retires .kogen/intents/canon-check-handwritten-test-db/acceptance.feature.
This change retires .kogen/intents/canon-check-handwritten-test-db/controls.json.
This change retires .kogen/intents/canon-check-handwritten-test-db/intent.md.
This change retires features/steps/canon-check-handwritten-test-db__check.js.
This change retires .kogen/intents/canon-check-repeated-code/acceptance.feature.
This change retires .kogen/intents/canon-check-repeated-code/controls.json.
This change retires .kogen/intents/canon-check-repeated-code/intent.md.
This change retires features/steps/canon-check-repeated-code__check.js.
This change retires .kogen/intents/canon-checks-elixir-db-errors-config/acceptance.feature.
This change retires .kogen/intents/canon-checks-elixir-db-errors-config/controls.json.
This change retires .kogen/intents/canon-checks-elixir-db-errors-config/intent.md.
This change retires features/steps/canon-checks-elixir-db-errors-config__check.js.
This change retires .kogen/intents/canon-db-raw-sigil-escapes/acceptance.feature.
This change retires .kogen/intents/canon-db-raw-sigil-escapes/controls.json.
This change retires .kogen/intents/canon-db-raw-sigil-escapes/intent.md.
This change retires features/steps/canon-db-raw-sigil-escapes__check.js.
This change retires .kogen/intents/canon-detect-per-test-createdb-in-setup/acceptance.feature.
This change retires .kogen/intents/canon-detect-per-test-createdb-in-setup/controls.json.
This change retires .kogen/intents/canon-detect-per-test-createdb-in-setup/intent.md.
This change retires features/steps/canon-detect-per-test-createdb-in-setup__check.js.
This change retires .kogen/intents/canon-direct-provider-rust-components/acceptance.feature.
This change retires .kogen/intents/canon-direct-provider-rust-components/controls.json.
This change retires .kogen/intents/canon-direct-provider-rust-components/intent.md.
This change retires features/steps/canon-direct-provider-rust-components__check.js.
This change retires .kogen/intents/canon-dup-blocks-heredoc-close/acceptance.feature.
This change retires .kogen/intents/canon-dup-blocks-heredoc-close/controls.json.
This change retires .kogen/intents/canon-dup-blocks-heredoc-close/intent.md.
This change retires features/steps/canon-dup-blocks-heredoc-close__check.js.
This change retires features/steps/canon-dup-blocks-heredoc-close__driver/normalize.go.txt.
This change retires features/steps/canon-dup-blocks-heredoc-close__driver/observer.cjs.
This change retires .kogen/intents/canon-dup-blocks-raw-elixir-sigils/acceptance.feature.
This change retires .kogen/intents/canon-dup-blocks-raw-elixir-sigils/controls.json.
This change retires .kogen/intents/canon-dup-blocks-raw-elixir-sigils/intent.md.
This change retires features/steps/canon-dup-blocks-raw-elixir-sigils__check.js.
This change retires features/steps/canon-dup-blocks-raw-elixir-sigils__driver/normalize.go.txt.
This change retires features/steps/canon-dup-blocks-raw-elixir-sigils__driver/observer.cjs.
This change retires .kogen/intents/canon-dup-elixir-hash-char/acceptance.feature.
This change retires .kogen/intents/canon-dup-elixir-hash-char/controls.json.
This change retires .kogen/intents/canon-dup-elixir-hash-char/intent.md.
This change retires features/steps/canon-dup-elixir-hash-char__check.js.
This change retires features/steps/canon-dup-elixir-hash-char__driver/normalize.go.txt.
This change retires .kogen/intents/canon-dup-heredoc-opener-comment/acceptance.feature.
This change retires .kogen/intents/canon-dup-heredoc-opener-comment/controls.json.
This change retires .kogen/intents/canon-dup-heredoc-opener-comment/intent.md.
This change retires features/steps/canon-dup-heredoc-opener-comment__check.js.
This change retires features/steps/canon-dup-heredoc-opener-comment__driver/normalize.go.txt.
This change retires .kogen/intents/canon-dup-heredoc-sigil-mod/acceptance.feature.
This change retires .kogen/intents/canon-dup-heredoc-sigil-mod/controls.json.
This change retires .kogen/intents/canon-dup-heredoc-sigil-mod/intent.md.
This change retires features/steps/canon-dup-heredoc-sigil-mod__check.js.
This change retires features/steps/canon-dup-heredoc-sigil-mod__driver/normalize.go.txt.
This change retires features/steps/canon-dup-heredoc-sigil-mod__driver/observe.cjs.
This change retires features/steps/canon-dup-heredoc-sigil-mod__driver/observer.cjs.
This change retires .kogen/intents/canon-dup-raw-sigil-escapes/acceptance.feature.
This change retires .kogen/intents/canon-dup-raw-sigil-escapes/controls.json.
This change retires .kogen/intents/canon-dup-raw-sigil-escapes/intent.md.
This change retires features/steps/canon-dup-raw-sigil-escapes__check.js.
This change retires features/steps/canon-dup-raw-sigil-escapes__driver/control.cjs.
This change retires features/steps/canon-dup-raw-sigil-escapes__driver/normalize.go.txt.
This change retires features/steps/canon-dup-raw-sigil-escapes__driver/observe.cjs.
This change retires .kogen/intents/canon-dup-sigil-digits/acceptance.feature.
This change retires .kogen/intents/canon-dup-sigil-digits/controls.json.
This change retires .kogen/intents/canon-dup-sigil-digits/intent.md.
This change retires features/steps/canon-dup-sigil-digits__check.js.
This change retires features/steps/canon-dup-sigil-digits__driver/result.cjs.
This change retires .kogen/intents/canon-elixir-env-all-sigil-delimiters/acceptance.feature.
This change retires .kogen/intents/canon-elixir-env-all-sigil-delimiters/controls.json.
This change retires .kogen/intents/canon-elixir-env-all-sigil-delimiters/intent.md.
This change retires features/steps/canon-elixir-env-all-sigil-delimiters__check.js.
This change retires .kogen/intents/canon-elixir-env-in-string-interpolation/acceptance.feature.
This change retires .kogen/intents/canon-elixir-env-in-string-interpolation/controls.json.
This change retires .kogen/intents/canon-elixir-env-in-string-interpolation/intent.md.
This change retires features/steps/canon-elixir-env-in-string-interpolation__check.js.
This change retires features/steps/canon-elixir-env-in-string-interpolation__driver/result.cjs.
This change retires .kogen/intents/canon-elixir-env-non-nesting-sigil/acceptance.feature.
This change retires .kogen/intents/canon-elixir-env-non-nesting-sigil/controls.json.
This change retires .kogen/intents/canon-elixir-env-non-nesting-sigil/intent.md.
This change retires features/steps/canon-elixir-env-non-nesting-sigil__check.js.
This change retires .kogen/intents/canon-elixir-env-other-sigils/acceptance.feature.
This change retires .kogen/intents/canon-elixir-env-other-sigils/controls.json.
This change retires .kogen/intents/canon-elixir-env-other-sigils/intent.md.
This change retires features/steps/canon-elixir-env-other-sigils__check.js.
This change retires .kogen/intents/canon-elixir-env-raw-sigil-backslash/acceptance.feature.
This change retires .kogen/intents/canon-elixir-env-raw-sigil-backslash/controls.json.
This change retires .kogen/intents/canon-elixir-env-raw-sigil-backslash/intent.md.
This change retires features/steps/canon-elixir-env-raw-sigil-backslash__check.js.
This change retires .kogen/intents/canon-elixir-env-word-boundary/acceptance.feature.
This change retires .kogen/intents/canon-elixir-env-word-boundary/controls.json.
This change retires .kogen/intents/canon-elixir-env-word-boundary/intent.md.
This change retires features/steps/canon-elixir-env-word-boundary__check.js.
This change retires .kogen/intents/canon-elixir-fetch-env-in-lib/acceptance.feature.
This change retires .kogen/intents/canon-elixir-fetch-env-in-lib/controls.json.
This change retires .kogen/intents/canon-elixir-fetch-env-in-lib/intent.md.
This change retires features/steps/canon-elixir-fetch-env-in-lib__check.js.
This change retires .kogen/intents/canon-elixir-hash-char-literal/acceptance.feature.
This change retires .kogen/intents/canon-elixir-hash-char-literal/controls.json.
This change retires .kogen/intents/canon-elixir-hash-char-literal/intent.md.
This change retires features/steps/canon-elixir-hash-char-literal__check.js.
This change retires features/steps/canon-elixir-hash-char-literal__driver/observe.go.txt.
This change retires .kogen/intents/canon-elixir-heredoc-sigil-env/acceptance.feature.
This change retires .kogen/intents/canon-elixir-heredoc-sigil-env/controls.json.
This change retires .kogen/intents/canon-elixir-heredoc-sigil-env/intent.md.
This change retires features/steps/canon-elixir-heredoc-sigil-env__check.js.
This change retires .kogen/intents/canon-elixir-heredoc-sigil-line-start/acceptance.feature.
This change retires .kogen/intents/canon-elixir-heredoc-sigil-line-start/controls.json.
This change retires .kogen/intents/canon-elixir-heredoc-sigil-line-start/intent.md.
This change retires features/steps/canon-elixir-heredoc-sigil-line-start__check.js.
This change retires .kogen/intents/canon-elixir-ignore-documented-examples/acceptance.feature.
This change retires .kogen/intents/canon-elixir-ignore-documented-examples/controls.json.
This change retires .kogen/intents/canon-elixir-ignore-documented-examples/intent.md.
This change retires features/steps/canon-elixir-ignore-documented-examples__check.js.
This change retires .kogen/intents/canon-elixir-inline-defmodule-config/acceptance.feature.
This change retires .kogen/intents/canon-elixir-inline-defmodule-config/controls.json.
This change retires .kogen/intents/canon-elixir-inline-defmodule-config/intent.md.
This change retires features/steps/canon-elixir-inline-defmodule-config__check.js.
This change retires features/steps/canon-elixir-inline-defmodule-config__driver/result.cjs.
This change retires .kogen/intents/canon-elixir-raw-quote-sigils/acceptance.feature.
This change retires .kogen/intents/canon-elixir-raw-quote-sigils/controls.json.
This change retires .kogen/intents/canon-elixir-raw-quote-sigils/intent.md.
This change retires features/steps/canon-elixir-raw-quote-sigils__check.js.
This change retires .kogen/intents/canon-elixir-raw-sigil-close/acceptance.feature.
This change retires .kogen/intents/canon-elixir-raw-sigil-close/controls.json.
This change retires .kogen/intents/canon-elixir-raw-sigil-close/intent.md.
This change retires features/steps/canon-elixir-raw-sigil-close__check.js.
This change retires .kogen/intents/canon-elixir-swallowed-rescue-comment-else/acceptance.feature.
This change retires .kogen/intents/canon-elixir-swallowed-rescue-comment-else/controls.json.
This change retires .kogen/intents/canon-elixir-swallowed-rescue-comment-else/intent.md.
This change retires features/steps/canon-elixir-swallowed-rescue-comment-else__check.js.
This change retires .kogen/intents/canon-env-raw-sigil-escapes/acceptance.feature.
This change retires .kogen/intents/canon-env-raw-sigil-escapes/controls.json.
This change retires .kogen/intents/canon-env-raw-sigil-escapes/intent.md.
This change retires features/steps/canon-env-raw-sigil-escapes__check.js.
This change retires .kogen/intents/canon-exunit-bracketed-async-spaces/acceptance.feature.
This change retires .kogen/intents/canon-exunit-bracketed-async-spaces/controls.json.
This change retires .kogen/intents/canon-exunit-bracketed-async-spaces/intent.md.
This change retires features/steps/canon-exunit-bracketed-async-spaces__check.js.
This change retires .kogen/intents/canon-exunit-multiline-bracketed-async/acceptance.feature.
This change retires .kogen/intents/canon-exunit-multiline-bracketed-async/controls.json.
This change retires .kogen/intents/canon-exunit-multiline-bracketed-async/intent.md.
This change retires features/steps/canon-exunit-multiline-bracketed-async__check.js.
This change retires .kogen/intents/canon-exunit-nested-async-option/acceptance.feature.
This change retires .kogen/intents/canon-exunit-nested-async-option/controls.json.
This change retires .kogen/intents/canon-exunit-nested-async-option/intent.md.
This change retires features/steps/canon-exunit-nested-async-option__check.js.
This change retires .kogen/intents/canon-go-aliased-time-sleep/acceptance.feature.
This change retires .kogen/intents/canon-go-aliased-time-sleep/controls.json.
This change retires .kogen/intents/canon-go-aliased-time-sleep/intent.md.
This change retires features/steps/canon-go-aliased-time-sleep__check.js.
This change retires .kogen/intents/canon-handwritten-db-all-sigils/acceptance.feature.
This change retires .kogen/intents/canon-handwritten-db-all-sigils/controls.json.
This change retires .kogen/intents/canon-handwritten-db-all-sigils/intent.md.
This change retires features/steps/canon-handwritten-db-all-sigils__check.js.
This change retires .kogen/intents/canon-handwritten-db-elixir-interpolation/acceptance.feature.
This change retires .kogen/intents/canon-handwritten-db-elixir-interpolation/controls.json.
This change retires .kogen/intents/canon-handwritten-db-elixir-interpolation/intent.md.
This change retires features/steps/canon-handwritten-db-elixir-interpolation__check.js.
This change retires features/steps/canon-handwritten-db-elixir-interpolation__driver/result.cjs.
This change retires .kogen/intents/canon-handwritten-db-heredoc-sigils/acceptance.feature.
This change retires .kogen/intents/canon-handwritten-db-heredoc-sigils/controls.json.
This change retires .kogen/intents/canon-handwritten-db-heredoc-sigils/intent.md.
This change retires features/steps/canon-handwritten-db-heredoc-sigils__check.js.
This change retires features/steps/canon-handwritten-db-heredoc-sigils__driver/observer.cjs.
This change retires .kogen/intents/canon-handwritten-db-raw-elixir-sigils/acceptance.feature.
This change retires .kogen/intents/canon-handwritten-db-raw-elixir-sigils/controls.json.
This change retires .kogen/intents/canon-handwritten-db-raw-elixir-sigils/intent.md.
This change retires features/steps/canon-handwritten-db-raw-elixir-sigils__check.js.
This change retires .kogen/intents/canon-handwritten-db-uppercase-sigil-escape/acceptance.feature.
This change retires .kogen/intents/canon-handwritten-db-uppercase-sigil-escape/controls.json.
This change retires .kogen/intents/canon-handwritten-db-uppercase-sigil-escape/intent.md.
This change retires features/steps/canon-handwritten-db-uppercase-sigil-escape__check.js.
This change retires .kogen/intents/canon-handwritten-non-nested-sigil/acceptance.feature.
This change retires .kogen/intents/canon-handwritten-non-nested-sigil/controls.json.
This change retires .kogen/intents/canon-handwritten-non-nested-sigil/intent.md.
This change retires features/steps/canon-handwritten-non-nested-sigil__check.js.
This change retires .kogen/intents/canon-home-config-else-atom/acceptance.feature.
This change retires .kogen/intents/canon-home-config-else-atom/controls.json.
This change retires .kogen/intents/canon-home-config-else-atom/intent.md.
This change retires features/steps/canon-home-config-else-atom__check.js.
This change retires .kogen/intents/canon-index-duplicate-blocks/acceptance.feature.
This change retires .kogen/intents/canon-index-duplicate-blocks/controls.json.
This change retires .kogen/intents/canon-index-duplicate-blocks/intent.md.
This change retires features/steps/canon-index-duplicate-blocks__check.js.
This change retires .kogen/intents/canon-limit-datacase-exemptions-to-module/acceptance.feature.
This change retires .kogen/intents/canon-limit-datacase-exemptions-to-module/controls.json.
This change retires .kogen/intents/canon-limit-datacase-exemptions-to-module/intent.md.
This change retires features/steps/canon-limit-datacase-exemptions-to-module__check.js.
This change retires .kogen/intents/canon-quotes-and-heredocs/acceptance.feature.
This change retires .kogen/intents/canon-quotes-and-heredocs/controls.json.
This change retires .kogen/intents/canon-quotes-and-heredocs/intent.md.
This change retires features/steps/canon-quotes-and-heredocs__check.js.
This change retires .kogen/intents/canon-reuse-elixir-source-mask/acceptance.feature.
This change retires .kogen/intents/canon-reuse-elixir-source-mask/controls.json.
This change retires .kogen/intents/canon-reuse-elixir-source-mask/intent.md.
This change retires features/steps/canon-reuse-elixir-source-mask__check.js.
This change retires .kogen/intents/canon-rust-multiline-package-name/acceptance.feature.
This change retires .kogen/intents/canon-rust-multiline-package-name/controls.json.
This change retires .kogen/intents/canon-rust-multiline-package-name/intent.md.
This change retires features/steps/canon-rust-multiline-package-name__check.js.
This change retires .kogen/intents/canon-rust-multiline-toml-package-name/acceptance.feature.
This change retires .kogen/intents/canon-rust-multiline-toml-package-name/controls.json.
This change retires .kogen/intents/canon-rust-multiline-toml-package-name/intent.md.
This change retires features/steps/canon-rust-multiline-toml-package-name__check.js.
This change retires .kogen/intents/canon-rust-single-quoted-cargo-name/acceptance.feature.
This change retires .kogen/intents/canon-rust-single-quoted-cargo-name/controls.json.
This change retires .kogen/intents/canon-rust-single-quoted-cargo-name/intent.md.
This change retires features/steps/canon-rust-single-quoted-cargo-name__check.js.
This change retires .kogen/intents/canon-rust-toml-quoted-pkg-cont/acceptance.feature.
This change retires .kogen/intents/canon-rust-toml-quoted-pkg-cont/controls.json.
This change retires .kogen/intents/canon-rust-toml-quoted-pkg-cont/intent.md.
This change retires features/steps/canon-rust-toml-quoted-pkg-cont__check.js.
This change retires .kogen/intents/canon-swallowed-ignore-atom-end/acceptance.feature.
This change retires .kogen/intents/canon-swallowed-ignore-atom-end/controls.json.
This change retires .kogen/intents/canon-swallowed-ignore-atom-end/intent.md.
This change retires features/steps/canon-swallowed-ignore-atom-end__check.js.
This change retires .kogen/intents/canon-swallowed-multiline-strings/acceptance.feature.
This change retires .kogen/intents/canon-swallowed-multiline-strings/controls.json.
This change retires .kogen/intents/canon-swallowed-multiline-strings/intent.md.
This change retires features/steps/canon-swallowed-multiline-strings__check.js.
This change retires .kogen/intents/elixir-duplicates-after-sigils/acceptance.feature.
This change retires .kogen/intents/elixir-duplicates-after-sigils/controls.json.
This change retires .kogen/intents/elixir-duplicates-after-sigils/intent.md.
This change retires features/steps/elixir-duplicates-after-sigils__check.js.
This change retires .kogen/intents/ignore-heredoc-examples-in-swallowed-errors/acceptance.feature.
This change retires .kogen/intents/ignore-heredoc-examples-in-swallowed-errors/controls.json.
This change retires .kogen/intents/ignore-heredoc-examples-in-swallowed-errors/intent.md.
This change retires features/steps/ignore-heredoc-examples-in-swallowed-errors__check.js.
This change retires .kogen/intents/keep-checks-after-elixir-quote-characters/acceptance.feature.
This change retires .kogen/intents/keep-checks-after-elixir-quote-characters/controls.json.
This change retires .kogen/intents/keep-checks-after-elixir-quote-characters/intent.md.
This change retires features/steps/keep-checks-after-elixir-quote-characters__check.js.
This change retires .kogen/intents/keep-elixir-atoms-out-of-module-scope/acceptance.feature.
This change retires .kogen/intents/keep-elixir-atoms-out-of-module-scope/controls.json.
This change retires .kogen/intents/keep-elixir-atoms-out-of-module-scope/intent.md.
This change retires features/steps/keep-elixir-atoms-out-of-module-scope__check.js.
This change retires .kogen/intents/preserve-env-scope-around-elixir-sigils/acceptance.feature.
This change retires .kogen/intents/preserve-env-scope-around-elixir-sigils/controls.json.
This change retires .kogen/intents/preserve-env-scope-around-elixir-sigils/intent.md.
This change retires features/steps/preserve-env-scope-around-elixir-sigils__check.js.
This change retires .kogen/intents/recognize-bracketed-exunit-async-options/acceptance.feature.
This change retires .kogen/intents/recognize-bracketed-exunit-async-options/controls.json.
This change retires .kogen/intents/recognize-bracketed-exunit-async-options/intent.md.
This change retires features/steps/recognize-bracketed-exunit-async-options__check.js.
This change retires .kogen/intents/respect-elixir-blocks-in-database-checks/acceptance.feature.
This change retires .kogen/intents/respect-elixir-blocks-in-database-checks/controls.json.
This change retires .kogen/intents/respect-elixir-blocks-in-database-checks/intent.md.
This change retires features/steps/respect-elixir-blocks-in-database-checks__check.js.

## One-time proofs
- no Elixir reader in Go code: `test -z "$(find . \( -name .git -o -name .kogen \) -prune -o -name '*.go' ! -name '*_test.go' -exec grep -l defmodule {} +)"`
- reader files are gone: `for f in elixir.go elixir_extra.go elixir_char_literal.go handwritten_db.go duplicate_blocks.go; do test ! -e "$f" || exit 1; done`
- leftovers in shared Go files are gone: `! grep -nEi 'cargo|rust|\.rs"|mix\.exs|Sleep|containsIf|duplicateBlocks' check.go direct_provider.go`
- names of removed checks are gone: `! grep -nE 'exunit-serial-without-reason|elixir-env-in-lib|per-test-db|swallowed-errors|home-config-defaults|handwritten-test-db|duplicate-code-block|go-test-fixed-sleep' README.md INDEX.tsv rules/checks.tsv rules/any/reuse.md checks/any.md checks/elixir.md checks/go.md check.go`

## Decisions
- `kogen-canon check` no longer reads Elixir or Rust source and no longer looks for repeated blocks in any language; no replacement reader is added (evidence: check.go; direct_provider.go) (source: request)
- A repository without `go.mod` gets no output and exit 0 from `kogen-canon check`; one with `go.mod` gets exactly the four Go count lines in today's order (evidence: check.go; main.go) (source: request)
- Four Go checks stay unchanged for Go: go-unconditional-skip, go-getenv, go-init and go-direct-provider-api keep their findings, texts and recorded problem counts (evidence: go_checks.go; rules/checks.tsv) (source: request)
- Finding the stacks of a repository, and the rules and recipes it gets, do not change, apart from the reference in AR1; `rules.go` and `scan_directories.go` need no edit (evidence: rules.go; scan_directories.go) (source: request)
- Byte counts in `INDEX.tsv` stay exact: each row gives the size of its file, or of its line with the newline for a coded check. Three counts are already stale and are corrected in the same edit: `checks/phoenix.md`, `checks/go.md#go-getenv` and `checks/go.md#go-init` (evidence: INDEX.tsv; checks/go.md) (assumption: correcting the three stale counts is wanted because the request says the counts are exact) (source: request)
- The README states that Elixir checks belong in Credo and that Canon keeps no reader for Elixir source, next to its description of the canon files (evidence: README.md) (source: request)
- The record correct-sandbox-advisory-lock-guidance pins a digest of the rule texts that includes AR1, so only its digest changes, to the value with AR1 ending at "before extracting a library." (evidence: features/steps/correct-sandbox-advisory-lock-guidance__steps.js; rules/any/reuse.md) (source: request)
- In the records canon-rules-find-nested-go-modules, canon-rules-find-nested-mix-apps and canon-rules-show-applicable-coded-checks, folders without Go use one new step saying that no phase advertises a check and the check command prints nothing; the step for Go folders keeps its demand for at least one counted check (evidence: features/steps/canon-rules-find-nested-mix-apps__rules.js; features/steps/canon-rules-find-nested-go-modules__rules.js; features/steps/canon-rules-show-applicable-coded-checks__check.js) (source: request)
- Kept scenarios that showed a folder is read or skipped through a fixed sleep, an Elixir finding or repeated code show it through an unconditional skip in a Go test, with a `go.mod` in the fixture where one is needed (evidence: .kogen/intents/canon-skip-vendored-mix-build-copies/acceptance.feature; .kogen/intents/skip-private-kogen-run-copies/acceptance.feature) (source: request)
- The size limit of 1500 bytes in the record rules-command-uses-all-rules is unrelated to this change and stays as written (evidence: .kogen/intents/rules-command-uses-all-rules/acceptance.feature) (assumption: that limit already fails on the unchanged tree and its repair is not part of this request) (source: request)

## Source comparison
- Need 1 and 2: addressed by the removed checks and code above, the scenarios for the Elixir, Go and Rust folders and the one-time proofs.
- Need 3: addressed by the scenario on the canon files and the last one-time proof.
- Need 4: addressed by the README scenario.
- Need 5: addressed by the exact Go outputs, the `--phase build` scenarios and the kept earlier records.
- Earlier scenarios made false: all 57 named records are retired; the kept ones are replaced with narrower contents. One record outside the request's list, correct-sandbox-advisory-lock-guidance, changes its digest because AR1 changes.
- Acceptance 1 to 5: one scenario each, with item 4 split into an Elixir and a Go scenario. Acceptance 6 is a one-time proof. Acceptance 7 is covered by the configured checks.

## Tests
- An Elixir folder gets no findings and no count lines: extend TestCommandOutput in check_test.go and the scenario "An Elixir folder has no findings" (scenario)
- A Go folder gets the four Go checks and nothing for repeated code or a fixed sleep: update TestGoChecks, TestCommandOutput and TestNestedManifestOwnership in check_test.go (integration)
- An unconditional skip is still reported: the scenario "An unconditional skip in the same Go folder is the only finding" (scenario)
- The rules answer lists the four Go checks for Go and none for any other stack: update TestRulesCheckOrder in rules_test.go (integration)
- A Rust folder gets no output: add a case to TestCommandOutput in check_test.go (integration)
- A linked repository gives the same answer as its directory: update TestCheckSymlinkRepository in check_symlink_test.go to an unconditional skip (integration)
- Installed Node dependencies stay skipped: update TestNodeModulesRequiresRegularPackageFile in scan_directories_test.go to an unconditional skip (integration)
- INDEX.tsv, rules/checks.tsv and AR1 describe the remaining checks with exact byte counts: the scenario "The canon files describe exactly the remaining checks" (scenario)
- The README sends Elixir checks to Credo: the scenario "The README sends Elixir checks to Credo" (scenario)
- The repository's own checks pass: the configured checks format, compile, vet and go-test (existing)

## Feasibility
- none
