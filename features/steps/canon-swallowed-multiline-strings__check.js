'use strict';

const { Given, When, Then, After } = require('@cucumber/cucumber');
const assert = require('node:assert/strict');
const fs = require('node:fs');
const os = require('node:os');
const path = require('node:path');
const { execFileSync, spawnSync } = require('node:child_process');

const prefix = 'canon-swallowed-multiline-strings: ';
const timing = { timeout: -1 };
const sourcePath = 'lib/app.ex';

Given(prefix + String.raw`a Mix repository with this source in lib\/app.ex:`, timing, function (source) {
  this.swallowedStringsTemp = fs.mkdtempSync(path.join(os.tmpdir(), 'canon-swallowed-strings-'));
  this.swallowedStringsRepo = path.join(this.swallowedStringsTemp, 'repo');
  fs.mkdirSync(path.join(this.swallowedStringsRepo, path.dirname(sourcePath)), { recursive: true });
  fs.writeFileSync(path.join(this.swallowedStringsRepo, 'mix.exs'), '');
  fs.writeFileSync(path.join(this.swallowedStringsRepo, sourcePath), source + '\n');
});

When(prefix + 'I run kogen-canon check on the repository', timing, function () {
  const binary = path.join(this.swallowedStringsTemp, 'kogen-canon');
  execFileSync('go', ['build', '-o', binary, '.']);
  this.swallowedStringsResult = spawnSync(binary, ['check', this.swallowedStringsRepo], { encoding: 'utf8' });
  if (this.swallowedStringsResult.error) throw this.swallowedStringsResult.error;
});

Then(prefix + 'the check exits {int} with exactly these swallowed-errors lines:', timing, function (status, lines) {
  const { status: actualStatus, stderr, stdout } = this.swallowedStringsResult;
  const report = stdout.split('\n').filter(line => /^swallowed-errors[ :]/.test(line));
  assert.deepEqual({ status: actualStatus, stderr, report }, { status, stderr: '', report: lines.split('\n') },
    `got exit ${actualStatus}, stdout ${JSON.stringify(stdout)}, stderr ${JSON.stringify(stderr)}; want exit ${status}, no stderr, and swallowed-errors report ${JSON.stringify(lines)}`);
});

After(timing, function () {
  if (this.swallowedStringsTemp) fs.rmSync(this.swallowedStringsTemp, { recursive: true, force: true });
});
