'use strict';
const { Given, When, Then, After } = require('@cucumber/cucumber');
const assert = require('node:assert/strict');
const fs = require('node:fs');
const os = require('node:os');
const path = require('node:path');
const { execFileSync, spawnSync } = require('node:child_process');
const prefix = 'canon-go-init-shadowed-import: ';

Given(prefix + 'a repository file {string} containing:', function (name, source) {
  this.initShadowDir ??= fs.mkdtempSync(path.join(os.tmpdir(), 'canon-init-shadow-'));
  fs.writeFileSync(path.join(this.initShadowDir, name), source + '\n');
});

When(prefix + 'I run the check command', { timeout: -1 }, function () {
  const binary = path.join(this.initShadowDir, 'kogen-canon');
  execFileSync('go', ['build', '-o', binary, '.']);
  const { error, status, stdout, stderr } = spawnSync(binary, ['check', this.initShadowDir], { encoding: 'utf8' });
  if (error) throw error;
  this.initShadowResult = { status, stdout, stderr };
});

Then(prefix + 'the check exits {int} and prints:', function (status, stdout) {
  assert.deepEqual(this.initShadowResult, { status, stdout: stdout + '\n', stderr: '' },
    `kogen-canon check: got ${JSON.stringify(this.initShadowResult)}; want status ${status}, stdout ${JSON.stringify(stdout + '\n')} and empty stderr`);
});

After(function () {
  if (this.initShadowDir) fs.rmSync(this.initShadowDir, { recursive: true, force: true });
});
