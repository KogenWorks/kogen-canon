'use strict';
const { Given, When, Then, After } = require('@cucumber/cucumber');
const assert = require('node:assert/strict');
const fs = require('node:fs');
const os = require('node:os');
const path = require('node:path');
const { execFileSync, spawnSync } = require('node:child_process');
const prefix = 'canon-go-init-ignore-methods: ';

Given(prefix + 'a repository file {string} containing:', function (name, source) {
  this.initMethodsRoot ??= fs.mkdtempSync(path.join(os.tmpdir(), 'canon-init-methods-'));
  fs.writeFileSync(path.join(this.initMethodsRoot, name), source + '\n');
});

When(prefix + 'I run the check command', { timeout: 120000 }, function () {
  const binary = path.join(this.initMethodsRoot, 'kogen-canon');
  execFileSync('go', ['build', '-o', binary, '.']);
  const { error, status, stdout, stderr } = spawnSync(binary, ['check', this.initMethodsRoot], { encoding: 'utf8' });
  if (error) throw error;
  this.initMethodsResult = { status, stdout, stderr };
});

Then(prefix + 'the check exits {int} and prints:', function (status, stdout) {
  const want = { status, stdout: stdout + '\n', stderr: '' };
  assert.deepEqual(this.initMethodsResult, want,
    `kogen-canon check: got ${JSON.stringify(this.initMethodsResult)}; want ${JSON.stringify(want)}`);
});

After(function () {
  if (this.initMethodsRoot) fs.rmSync(this.initMethodsRoot, { recursive: true, force: true });
});
