'use strict';
const assert = require('node:assert/strict');

module.exports = function observe(result, status, lines) {
  const got = {
    status: result.status,
    stderr: result.stderr,
    lines: result.stdout.split('\n').filter(line => /^handwritten-test-db[ :]/.test(line)).join('\n'),
  };
  const want = { status, stderr: '', lines };
  assert.deepStrictEqual(got, want, `got ${JSON.stringify(got)}, want ${JSON.stringify(want)}\nstdout:\n${result.stdout}`);
};
