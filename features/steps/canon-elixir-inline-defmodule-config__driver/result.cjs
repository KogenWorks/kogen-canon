'use strict';
const assert = require('node:assert/strict');

module.exports = function observe(result, status, output) {
  if (result.error) throw result.error;
  const got = {
    status: result.status,
    stderr: result.stderr,
    lines: result.stdout.split('\n').filter(line => /^elixir-env-in-lib[ :]/.test(line)),
  };
  const want = { status, stderr: '', lines: output.split('\n') };
  assert.deepEqual(got, want, `got ${JSON.stringify(got)}; want ${JSON.stringify(want)}`);
};
