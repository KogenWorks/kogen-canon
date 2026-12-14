'use strict';
const assert = require('node:assert/strict');
const { supportCodeLibraryBuilder } = require('@cucumber/cucumber');

supportCodeLibraryBuilder.reset(process.cwd(), () => {}, []);
const { normalize, check, assertResult } = require('../canon-dup-blocks-heredoc-close__check.js');

const mode = process.argv[2];
assert.ok(mode === 'good' || mode === 'bad', `got ${mode}; want good or bad`);
const bad = mode === 'bad';
const source = [
  'def a do',
  '  """',
  '  literal # kept',
  ...(bad ? [] : ['  # body']),
  '  """',
  'end # outside',
].join('\n');
const normalized = normalize(source);
const checked = check(source);
const counts = [
  'exunit-serial-without-reason: 0',
  'elixir-env-in-lib: 0',
  'per-test-db: 0',
  'swallowed-errors: 0',
  'home-config-defaults: 0',
  'handwritten-test-db: 0',
].join('\n');
const wantLines = '1 def a do\n2 """\n3 literal # kept\n4 # body\n5 """\n6 end';
const wantCheck = `duplicate-code-block a.ex:1 same block as b.ex:1\n${counts}\nduplicate-code-block: 1`;
if (bad) {
  assertResult(normalized, 0, '1 def a do\n2 """\n3 literal # kept\n4 """\n5 end');
  assertResult(checked, 0, `${counts}\nduplicate-code-block: 0`);
  assert.throws(() => assertResult(normalized, 0, wantLines), { code: 'ERR_ASSERTION', operator: 'deepStrictEqual' });
  assert.throws(() => assertResult(checked, 1, wantCheck), { code: 'ERR_ASSERTION', operator: 'deepStrictEqual' });
  console.log('Both observers rejected their known-bad output.');
  process.exitCode = 23;
} else {
  assertResult(normalized, 0, wantLines);
  assertResult(checked, 1, wantCheck);
  console.log('Both observers accepted their known-good output.');
}
