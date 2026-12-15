'use strict';

const { Given, When, Then, After } = require('@cucumber/cucumber');
const assert = require('node:assert/strict');
const fs = require('node:fs');
const os = require('node:os');
const path = require('node:path');
const { execFileSync, spawnSync } = require('node:child_process');
const prefix = 'canon-go-init-errors-new-is-not-a-side-effect: ';

Given(prefix + 'a repository file {string} containing:', function (name, source) {
  if (!this.canonErrorInitDir) {
    this.canonErrorInitDir = fs.mkdtempSync(path.join(os.tmpdir(), 'canon-error-init-'));
    fs.mkdirSync(path.join(this.canonErrorInitDir, 'repo'));
  }
  fs.writeFileSync(path.join(this.canonErrorInitDir, 'repo', name), source + '\n');
});

When(prefix + 'I run the check command', { timeout: -1 }, function () {
  const binary = path.join(this.canonErrorInitDir, 'kogen-canon');
  execFileSync('go', ['build', '-o', binary, '.']);
  const { error, status, signal, stdout, stderr } = spawnSync(binary, ['check', path.join(this.canonErrorInitDir, 'repo')], { encoding: 'utf8' });
  if (error) throw error;
  this.canonErrorInitResult = { status, signal, stdout, stderr };
});

Then(prefix + 'the check exits {int} and prints:', function (status, stdout) {
  const got = this.canonErrorInitResult;
  const want = { status, signal: null, stdout: stdout + '\n', stderr: '' };
  assert.deepEqual(got, want, `kogen-canon check: got ${JSON.stringify(got)}, want ${JSON.stringify(want)}`);
});

After(function () {
  if (this.canonErrorInitDir) fs.rmSync(this.canonErrorInitDir, { recursive: true });
});
