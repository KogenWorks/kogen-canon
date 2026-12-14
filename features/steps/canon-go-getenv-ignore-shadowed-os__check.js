'use strict';
const { Given, When, Then, After } = require('@cucumber/cucumber');
const assert = require('node:assert/strict');
const fs = require('node:fs');
const os = require('node:os');
const path = require('node:path');
const { execFileSync, spawnSync } = require('node:child_process');
const prefix = 'canon-go-getenv-ignore-shadowed-os: ';

Given(prefix + 'a repository file {string} containing:', function (name, source) {
  this.repo ??= fs.mkdtempSync(path.join(os.tmpdir(), 'canon-shadow-'));
  const file = path.join(this.repo, name);
  fs.mkdirSync(path.dirname(file), { recursive: true });
  fs.writeFileSync(file, source + '\n');
});

When(prefix + 'I run the check command', { timeout: -1 }, function () {
  const binary = path.join(this.repo, 'kogen-canon');
  execFileSync('go', ['build', '-o', binary, '.']);
  const result = spawnSync(binary, ['check', this.repo], { encoding: 'utf8' });
  if (result.error) throw result.error;
  this.result = { status: result.status, stdout: result.stdout, stderr: result.stderr };
});

Then(prefix + 'the check exits {int} and prints:', function (status, stdout) {
  assert.deepEqual(this.result, { status, stdout: stdout + '\n', stderr: '' },
    'kogen-canon check: got a different exit status or output than wanted');
});

After(function () {
  if (this.repo) fs.rmSync(this.repo, { recursive: true, force: true });
});
