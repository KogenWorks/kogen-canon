'use strict';

const { normalize, check, expectResult } = require('./observe.cjs');

const mode = process.argv[2];
if (mode !== 'good' && mode !== 'bad') throw new Error(`got mode ${mode}; want good or bad`);
const good = mode === 'good';
const signal = good ? '~S"value # inside"' : '~S"value"';
const result = normalize(`x = ${signal} # outside\n# skip\ny = 1`);
const rows = [
  { file: 'a.ex', group: 'sample', assignment: 'x = ~S(value # inside)' },
  { file: 'b.ex', group: 'sample', assignment: `x = ~S(value # ${good ? 'distinct' : 'inside'})` },
];
const counts = 'exunit-serial-without-reason: 0\nelixir-env-in-lib: 0\nper-test-db: 0\nswallowed-errors: 0\nhome-config-defaults: 0\nhandwritten-test-db: 0\nduplicate-code-block: 0\n';
const errors = [];
for (const observe of [
  () => expectResult('normalizedLines', result, 0, '1 x = ~S"value # inside"\n3 y = 1\n'),
  () => expectResult('kogen-canon check', check(rows), 0, counts),
]) {
  try {
    observe();
    if (!good) errors.push('got acceptance; want a rejected known-bad result');
  } catch (error) {
    if (good || error.code !== 'ERR_ASSERTION') errors.push(error);
  }
}
if (errors.length) throw new AggregateError(errors, 'Observer control did not match its expected result');
console.log(good ? 'Both observers accepted known-good output.' : 'Both observers rejected known-bad output.');
process.exitCode = good ? 0 : 23;
