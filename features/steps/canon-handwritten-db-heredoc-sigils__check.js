'use strict';
const { Given, When, Then, After } = require('@cucumber/cucumber');
const assert = require('node:assert/strict');
const fs = require('node:fs');
const os = require('node:os');
const path = require('node:path');
const { spawnSync } = require('node:child_process');

const P = 'canon-handwritten-db-heredoc-sigils: ';

function check(dir) {
  const binary = path.join(dir, 'kogen-canon');
  const built = spawnSync('go', ['build', '-o', binary, '.'], { encoding: 'utf8' });
  if (built.error) throw built.error;
  assert.equal(built.status, 0, `go build failed: ${built.stdout}${built.stderr}`);
  const result = spawnSync(binary, ['check', path.join(dir, 'repo')], { encoding: 'utf8' });
  if (result.error) throw result.error;
  return result;
}

function writeFixture(dir, name, text) {
  const file = path.join(dir, 'repo', name);
  fs.mkdirSync(path.dirname(file), { recursive: true });
  fs.writeFileSync(file, text + '\n');
}

function assertCheck(result, status, output) {
  assert.deepEqual({
    status: result.status,
    stderr: result.stderr,
    lines: result.stdout.split('\n').filter(line => /^handwritten-test-db[ :]/.test(line)),
  }, { status, stderr: '', lines: output.split('\n') });
}

Given(P + 'a repository file {string} containing:', function (name, text) {
  if (!this.heredocDir) this.heredocDir = fs.mkdtempSync(path.join(os.tmpdir(), 'canon-heredoc-db-'));
  writeFixture(this.heredocDir, name, text);
});

When(P + 'I run the check command', { timeout: 120000 }, function () {
  this.heredocCheck = check(this.heredocDir);
});

Then(P + 'the check exits {int} with exactly these handwritten database output lines:', function (status, output) {
  assertCheck(this.heredocCheck, status, output);
});

After(function () {
  if (this.heredocDir) fs.rmSync(this.heredocDir, { recursive: true, force: true });
});

module.exports = { assertCheck, check, writeFixture };
