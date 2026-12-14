const assert = require('node:assert/strict');

function assertResult(got, status, stdout) {
  const want = { status, signal: null, stdout, stderr: '' };
  assert.deepEqual(got, want, `kogen-canon check: got ${JSON.stringify(got)}, want ${JSON.stringify(want)}`);
}

module.exports = { assertResult };

if (require.main === module) {
  const counts = 'exunit-serial-without-reason: 0\nelixir-env-in-lib: 0\nper-test-db: 0\nswallowed-errors: 0\nhome-config-defaults: 0\nhandwritten-test-db: 0\n';
  const duplicate = `duplicate-code-block a.ex:2 same block as b.ex:2\n${counts}duplicate-code-block: 1\n`;
  const records = {
    good: { status: 1, signal: null, stdout: duplicate, stderr: '' },
    bad: { status: 0, signal: null, stdout: `${counts}duplicate-code-block: 0\n`, stderr: '' },
  };
  try {
    assertResult(records[process.argv[2]], 1, duplicate);
    console.log('Accepted the duplicate report.');
  } catch (error) {
    if (error.code !== 'ERR_ASSERTION') throw error;
    console.log('Rejected the duplicate report mismatch.');
    process.exitCode = 23;
  }
}
