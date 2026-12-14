'use strict';
const assert = require('node:assert/strict');
const fs = require('node:fs');
const os = require('node:os');
const path = require('node:path');
const { supportCodeLibraryBuilder } = require('@cucumber/cucumber');

supportCodeLibraryBuilder.reset(process.cwd(), () => {}, []);
const { normalize, check, assertNormalized, assertCheck } = require('../canon-dup-blocks-raw-elixir-sigils__check.js');

const mode = process.argv[2];
assert.ok(mode === 'good' || mode === 'bad', `got ${mode}; want good or bad`);
const bad = mode === 'bad';
const dir = fs.mkdtempSync(path.join(os.tmpdir(), 'canon-sigil-observer-'));
try {
  const literal = String.raw`x = ~s"a\"#b"`;
  const middle = bad ? 'kept = 2' : '# comment here';
  const normalized = normalize(dir, `${literal} # outside\n${middle}\ny = 1`);
  const repo = path.join(dir, 'repo');
  fs.mkdirSync(repo);
  const lines = Array.from({ length: 6 }, (_, i) => `v${i + 1} = ${i + 1}`);
  fs.writeFileSync(path.join(repo, 'mix.exs'), '\n');
  fs.writeFileSync(path.join(repo, 'a.ex'), 'x = ~S"path"\n' + lines.map(line => `${line} # a\n`).join(''));
  const second = bad ? [...lines.slice(0, -1), 'v6 = 7'] : lines;
  fs.writeFileSync(path.join(repo, 'b.ex'), second.map(line => `${line} # b\n`).join(''));
  const checked = check(dir);
  const wantCountLines = `exunit-serial-without-reason: 0
elixir-env-in-lib: 0
per-test-db: 0
swallowed-errors: 0
home-config-defaults: 0
handwritten-test-db: 0`;
  const wantOutput = `duplicate-code-block a.ex:2 same block as b.ex:1\n${wantCountLines}\nduplicate-code-block: 1`;
  const observeNormalized = () => assertNormalized(normalized, `1 ${literal}\n3 y = 1`);
  const observeCheck = () => assertCheck(checked, 1, wantOutput);
  if (bad) {
    assert.equal(normalized, `1 ${literal}\n2 kept = 2\n3 y = 1\n`);
    assert.deepEqual(checked, { status: 0, signal: null, stdout: `${wantCountLines}\nduplicate-code-block: 0\n`, stderr: '' });
    assert.throws(observeNormalized, { code: 'ERR_ASSERTION', operator: 'strictEqual' });
    assert.throws(observeCheck, { code: 'ERR_ASSERTION', operator: 'deepStrictEqual' });
    console.log('Both observers rejected their known-bad output.');
    process.exitCode = 23;
  } else {
    observeNormalized();
    observeCheck();
    console.log('Both observers accepted their known-good output.');
  }
} finally {
  fs.rmSync(dir, { recursive: true, force: true });
}
