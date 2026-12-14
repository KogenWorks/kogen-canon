'use strict';
const assert = require('node:assert/strict');
const fs = require('node:fs');
const os = require('node:os');
const path = require('node:path');
const { supportCodeLibraryBuilder } = require('@cucumber/cucumber');

supportCodeLibraryBuilder.reset(process.cwd(), () => {}, []);
const { assertCheck, check, writeFixture } = require('../canon-handwritten-db-heredoc-sigils__check.js');

const mode = process.argv[2];
assert.ok(mode === 'good' || mode === 'bad', `got ${mode}; want good or bad`);
const dir = fs.mkdtempSync(path.join(os.tmpdir(), 'canon-heredoc-observer-'));
try {
  writeFixture(dir, 'mix.exs', 'defmodule MyApp.MixProject do\n  use Mix.Project\nend');
  writeFixture(dir, 'test/support/data_case.ex', 'defmodule MyApp.DataCase do\nend');
  const test = [
    'defmodule DemoTest do',
    '  use ExUnit.Case, async: true',
    '  test "example" do',
    '    _ = ~S"""',
    '    ordinary text',
    '    MyApp.Repo.start_link()',
    '    """',
  ];
  const tail = ['  end', 'end'];
  writeFixture(dir, 'test/demo_test.exs', [...test, ...tail].join('\n'));
  const clean = check(dir);
  assertCheck(clean, 0, 'handwritten-test-db: 0');
  writeFixture(dir, 'test/demo_test.exs', [...test, ...(mode === 'bad' ? [''] : []), '    MyApp.Repo.start_link()', ...tail].join('\n'));
  const live = check(dir);
  const output = 'handwritten-test-db test/demo_test.exs:8 test manages its own database connection\nhandwritten-test-db: 1';
  if (mode === 'good') {
    assertCheck(live, 1, output);
    console.log('Observer accepted clean output and the exact live finding.');
  } else {
    assertCheck(live, 1, output.replace(':8 ', ':9 '));
    assert.throws(() => assertCheck(live, 1, output), { code: 'ERR_ASSERTION', operator: 'deepStrictEqual' });
    console.log('Observer rejected a live finding on the wrong line.');
    process.exitCode = 23;
  }
} finally {
  fs.rmSync(dir, { recursive: true, force: true });
}
