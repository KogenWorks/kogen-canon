'use strict';

const assert = require('node:assert/strict');
const { spawnSync } = require('node:child_process');
const { mkdirSync, mkdtempSync, rmSync, writeFileSync } = require('node:fs');
const { tmpdir } = require('node:os');
const { dirname, join } = require('node:path');
const { After, Given, Then, When } = require('@cucumber/cucumber');

const prefix = 'canon-go-expandenv-detects-backend-vars: ';

Given(prefix + 'a repository file {string} containing:', function (path, content) {
  this.directory ??= mkdtempSync(join(tmpdir(), 'canon-expandenv-'));
  const target = join(this.directory, 'repo', path);
  mkdirSync(dirname(target), { recursive: true });
  writeFileSync(target, content + '\n');
});

When(prefix + 'I run the check command', function () {
  const binary = join(this.directory, 'kogen-canon');
  const build = spawnSync('go', ['build', '-o', binary, '.'], { encoding: 'utf8' });
  if (build.error) throw build.error;
  assert.equal(build.status, 0, `go build failed: ${build.stderr}`);
  const check = spawnSync(binary, ['check', join(this.directory, 'repo')], { encoding: 'utf8' });
  if (check.error) throw check.error;
  this.observed = { status: check.status, stdout: check.stdout, stderr: check.stderr };
});

Then(prefix + 'the check exits {int} and prints:', function (status, output) {
  assert.deepEqual(this.observed, { status, stdout: output + '\n', stderr: '' },
    'kogen-canon check: got a different exit status or output than wanted');
});

After(function () {
  if (this.directory) rmSync(this.directory, { recursive: true, force: true });
});
