'use strict';

const { Given, When, Then } = require('@cucumber/cucumber');
const assert = require('node:assert/strict');
const { execFileSync, spawnSync } = require('node:child_process');
const fs = require('node:fs');
const os = require('node:os');
const path = require('node:path');

const prefix = 'canon-home-config-else-atom: ';

Given(prefix + 'a Mix repository with this runtime config:', function (source) {
  this.runtimeConfig = source;
});

When(prefix + 'I run kogen-canon check on the repository', { timeout: -1 }, function () {
  const work = fs.mkdtempSync(path.join(os.tmpdir(), prefix.split(':')[0] + '-'));
  try {
    const repo = path.join(work, 'repo');
    const binary = path.join(work, 'kogen-canon');
    fs.mkdirSync(path.join(repo, 'config'), { recursive: true });
    fs.writeFileSync(path.join(repo, 'mix.exs'), '');
    fs.writeFileSync(path.join(repo, 'config', 'runtime.exs'), this.runtimeConfig + '\n');
    execFileSync('go', ['build', '-o', binary, '.']);
    this.checkResult = spawnSync(binary, ['check', repo], { encoding: 'utf8' });
    if (this.checkResult.error) throw this.checkResult.error;
  } finally {
    fs.rmSync(work, { recursive: true, force: true });
  }
});

Then(prefix + 'the check exits {int} with exactly these home-config-defaults lines:', function (status, lines) {
  const { status: actualStatus, stdout, stderr } = this.checkResult;
  const report = stdout.split('\n').filter(line => /^home-config-defaults[ :]/.test(line));
  const got = { status: actualStatus, stderr, report };
  const want = { status, stderr: '', report: lines.split('\n') };
  assert.deepEqual(got, want, `kogen-canon check: got ${JSON.stringify(got)}; want ${JSON.stringify(want)}`);
});
