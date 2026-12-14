'use strict';
const { Given, When, Then, After } = require('@cucumber/cucumber');
const assert = require('node:assert/strict');
const fs = require('node:fs');
const os = require('node:os');
const path = require('node:path');
const { spawnSync } = require('node:child_process');
const P = 'canon-go-getenv-environ-and-expandenv: ';
const T = { timeout: -1 };

Given(P + 'a repository file {string} containing:', function (name, source) {
  if (!this.workspace) {
    this.workspace = fs.mkdtempSync(path.join(os.tmpdir(), 'canon-env-'));
    this.repo = path.join(this.workspace, 'repo');
  }
  const file = path.join(this.repo, name);
  fs.mkdirSync(path.dirname(file), { recursive: true });
  fs.writeFileSync(file, source + '\n');
});

When(P + 'I run the check command', T, function () {
  const binary = path.join(this.workspace, 'kogen-canon');
  const options = { encoding: 'utf8' };
  const build = spawnSync('go', ['build', '-o', binary, '.'], options);
  if (build.error) throw build.error;
  if (build.status !== 0) {
    throw new Error(`go build: got exit ${build.status}, want 0\n${build.stdout}${build.stderr}`);
  }
  const check = spawnSync(binary, ['check', this.repo], options);
  if (check.error) throw check.error;
  this.result = { status: check.status, stdout: check.stdout, stderr: check.stderr };
});

Then(P + 'the check exits {int} and prints:', function (status, stdout) {
  assert.deepEqual(this.result, { status, stdout: stdout + '\n', stderr: '' },
    'kogen-canon check: got a different exit status or output than wanted');
});

After(function () {
  if (this.workspace) fs.rmSync(this.workspace, { recursive: true, force: true });
});
