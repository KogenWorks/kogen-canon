'use strict';
const assert = require('node:assert/strict');
const { normalize, check, expectResult } = require('./observe.cjs');

const mode = process.argv[2];
assert.ok(['good', 'bad'].includes(mode), `got ${mode}; want good or bad`);
const bad = mode === 'bad';
const normalized = normalize(`"""\n  ${bad ? '# value' : 'value'}\n  """ # outside\n# outside\nresult = :ok`);
const checked = check([':alpha', ':beta'].map(head => head + (bad ? '\nx = 1\ny = 2\nz = 3\nu = 4\nv = 5\nw = 6' : '\n# first\n# second\n# third\n# fourth\n# fifth\n# sixth')));
const counts = [
  'exunit-serial-without-reason: 0',
  'elixir-env-in-lib: 0',
  'per-test-db: 0',
  'swallowed-errors: 0',
  'home-config-defaults: 0',
  'handwritten-test-db: 0',
  'duplicate-code-block: 0',
].join('\n');

if (!bad) {
  expectResult(normalized, 0, '1 """\n2 value\n3 """\n5 result = :ok');
  expectResult(checked, 0, counts);
  console.log('Both observers accepted known-good results.');
} else {
  expectResult(normalized, 0, '1 """\n2 # value\n3 """\n5 result = :ok');
  expectResult(checked, 1, 'duplicate-code-block a.ex:2 same block as b.ex:2\n' + counts.replace('duplicate-code-block: 0', 'duplicate-code-block: 1'));
  assert.throws(() => expectResult(normalized, 0, '1 """\n2 value\n3 """\n5 result = :ok'), assert.AssertionError);
  assert.throws(() => expectResult(checked, 0, counts), assert.AssertionError);
  console.log('Both observers rejected known-bad results.');
  process.exitCode = 23;
}
