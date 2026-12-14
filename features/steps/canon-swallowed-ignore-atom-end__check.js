'use strict';

const { Given, When, Then } = require('@cucumber/cucumber');
const assert = require('node:assert/strict');
const fs = require('node:fs');
const os = require('node:os');
const path = require('node:path');
const { execFileSync, spawnSync } = require('node:child_process');

const prefix = 'canon-swallowed-ignore-atom-end: ';

Given(prefix + 'a Mix repository with this Elixir source:', function (source) {
  this.rescueSource = source;
});

When(prefix + 'I run kogen-canon check on the repository', { timeout: -1 }, function () {
  const directory = fs.mkdtempSync(path.join(os.tmpdir(), 'canon-swallowed-'));
  try {
    const repo = path.join(directory, 'repo');
    const binary = path.join(directory, 'kogen-canon');
    fs.mkdirSync(path.join(repo, 'lib'), { recursive: true });
    fs.writeFileSync(path.join(repo, 'mix.exs'), '');
    fs.writeFileSync(path.join(repo, 'lib', 'rescue.ex'), this.rescueSource + '\n');
    execFileSync('go', ['build', '-o', binary, '.']);
    this.rescueResult = spawnSync(binary, ['check', repo], { encoding: 'utf8' });
    if (this.rescueResult.error) throw this.rescueResult.error;
  } finally {
    fs.rmSync(directory, { recursive: true, force: true });
  }
});

Then(prefix + 'the check exits {int} with exactly these swallowed-errors lines:', function (status, lines) {
  const { status: actualStatus, stdout, stderr } = this.rescueResult;
  const report = stdout.split('\n').filter(line => /^swallowed-errors[ :]/.test(line));
  assert.deepEqual({ status: actualStatus, stderr, report }, { status, stderr: '', report: lines.split('\n') },
    `got exit ${actualStatus}, stderr ${JSON.stringify(stderr)}, and swallowed-errors report ${JSON.stringify(report)}; want exit ${status}, no stderr, and report ${JSON.stringify(lines)}`);
});
