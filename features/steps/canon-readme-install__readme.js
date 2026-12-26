const assert = require('node:assert/strict');
const { spawnSync } = require('node:child_process');
const { createHash } = require('node:crypto');
const { readFileSync } = require('node:fs');
const { When, Then } = require('@cucumber/cucumber');

const sha256 = (bytes) => createHash('sha256').update(bytes).digest('hex');

When('canon-readme-install: this command runs at the repository root', function (command) {
  this.result = spawnSync('sh', ['-c', command], { encoding: 'utf8' });
});

Then('canon-readme-install: the command exits {int}', function (status) {
  assert.equal(this.result.status, status, `got exit ${this.result.status}, want ${status}: ${this.result.stderr}`);
});

// Finds the one added block, wherever it is, whose removal leaves the earlier bytes.
Then('canon-readme-install: README.md is its earlier {int} bytes, with SHA-256 {string}, plus one added {string} section', function (length, digest, heading) {
  const now = readFileSync('README.md');
  const size = now.length - length;
  for (let at = 0; size > 0 && at <= length; at++) {
    if (sha256(Buffer.concat([now.subarray(0, at), now.subarray(at + size)])) !== digest) continue;
    const added = now.subarray(at, at + size).toString('utf8').trim();
    if (added.startsWith(`${heading}\n`)) {
      this.added = `${added}\n`;
      return;
    }
  }
  assert.fail(`README.md is not its earlier text plus one added "${heading}" section`);
});

Then('canon-readme-install: the added section is at most {int} bytes', function (limit) {
  const size = Buffer.byteLength(this.added);
  assert.ok(size <= limit, `got ${size} bytes, want at most ${limit}`);
});

Then('canon-readme-install: the added section contains {string}', function (text) {
  assert.ok(this.added.includes(text), `the added section does not contain "${text}"`);
});
