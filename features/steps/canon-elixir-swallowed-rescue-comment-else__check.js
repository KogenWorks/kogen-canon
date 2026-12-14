'use strict';

const { Given, When, Then, After } = require('@cucumber/cucumber');
const assert = require('node:assert/strict');
const fs = require('node:fs');
const os = require('node:os');
const path = require('node:path');
const { execFileSync, spawnSync } = require('node:child_process');

const P = 'canon-elixir-swallowed-rescue-comment-else: ';
const T = { timeout: -1 };

Given(P + String.raw`a Mix repository with lib\/b.ex containing:`, T, function (source) {
  this.directory = fs.mkdtempSync(path.join(os.tmpdir(), 'canon-rescue-'));
  this.repo = path.join(this.directory, 'repo');
  fs.mkdirSync(path.join(this.repo, 'lib'), { recursive: true });
  fs.writeFileSync(path.join(this.repo, 'mix.exs'), '');
  fs.writeFileSync(path.join(this.repo, 'lib', 'b.ex'), source + '\n');
});

When(P + 'I run kogen-canon check on the repository', T, function () {
  const binary = path.join(this.directory, 'kogen-canon');
  execFileSync('go', ['build', '-o', binary, '.']);
  this.result = spawnSync(binary, ['check', this.repo], { encoding: 'utf8' });
  if (this.result.error) throw this.result.error;
});

Then(P + 'the check exits {int} with exactly these swallowed-errors lines:', T, function (status, lines) {
  const { status: actualStatus, stderr, stdout } = this.result;
  const report = stdout.split('\n').filter(line => /^swallowed-errors[ :]/.test(line));
  assert.deepEqual({ status: actualStatus, stderr, report }, { status, stderr: '', report: lines.split('\n') },
    `got exit ${actualStatus}, stdout ${JSON.stringify(stdout)}, stderr ${JSON.stringify(stderr)}; want exit ${status}, no stderr, and report ${JSON.stringify(lines)}`);
});

After(T, function () {
  if (this.directory) fs.rmSync(this.directory, { recursive: true, force: true });
});
