'use strict';
const { Given, When, Then, After } = require('@cucumber/cucumber');
const assert = require('node:assert/strict');
const fs = require('node:fs');
const os = require('node:os');
const path = require('node:path');
const { execFileSync, spawnSync } = require('node:child_process');
const prefix = 'canon-go-init-nested-imported-global-mutation: ';

Given(prefix + 'a repository file {string} containing:', function (name, source) {
  this.nestedInitDir ??= fs.mkdtempSync(path.join(os.tmpdir(), 'canon-nested-init-'));
  const file = path.join(this.nestedInitDir, name);
  fs.mkdirSync(path.dirname(file), { recursive: true });
  fs.writeFileSync(file, source + '\n');
});

When(prefix + 'I run the check command', { timeout: -1 }, function () {
  const binary = path.join(this.nestedInitDir, 'kogen-canon');
  execFileSync('go', ['build', '-o', binary, '.']);
  const { error, status, signal, stdout, stderr } = spawnSync(binary, ['check', this.nestedInitDir], { encoding: 'utf8' });
  if (error) throw error;
  this.nestedInitResult = { status, signal, stdout, stderr };
});

Then(prefix + 'the check exits {int} and prints:', function (status, stdout) {
  const got = this.nestedInitResult;
  const want = { status, signal: null, stdout: stdout + '\n', stderr: '' };
  assert.deepEqual(got, want, `kogen-canon check: got ${JSON.stringify(got)}, want ${JSON.stringify(want)}`);
});

After(function () {
  if (this.nestedInitDir) fs.rmSync(this.nestedInitDir, { recursive: true, force: true });
});
