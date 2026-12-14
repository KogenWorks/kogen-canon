'use strict';

const assert = require('node:assert/strict');

module.exports = function assertProviderResult(result, status, output) {
  const provider = result.stdout.split('\n').filter(line => /^go-direct-provider-api(?:[ :]|$)/.test(line)).join('\n');
  const got = { status: result.status, provider, stderr: result.stderr };
  const want = { status, provider: output, stderr: '' };
  assert.deepEqual(got, want, `kogen-canon check: got ${JSON.stringify(got)}; want ${JSON.stringify(want)}`);
};
