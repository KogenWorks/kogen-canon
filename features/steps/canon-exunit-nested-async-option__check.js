'use strict';
const { Given, When, Then } = require('@cucumber/cucumber');
const assert = require('node:assert/strict');
const { execFileSync, spawnSync } = require('node:child_process');
const fs = require('node:fs');
const os = require('node:os');
const path = require('node:path');

const prefix = 'canon-exunit-nested-async-option: ';

Given(prefix + 'the test file contains:', function (source) {
  this.source = source;
});

When(prefix + 'I run the check command', function () {
  const dir = fs.mkdtempSync(path.join(os.tmpdir(), 'canon-exunit-'));
  try {
    const repo = path.join(dir, 'repo');
    fs.mkdirSync(path.join(repo, 'test'), { recursive: true });
    fs.writeFileSync(path.join(repo, 'mix.exs'), '');
    fs.writeFileSync(path.join(repo, 'test', 'my_test.exs'), this.source + '\n');
    const bin = path.join(dir, 'kogen-canon');
    execFileSync('go', ['build', '-o', bin, '.']);
    const { error, signal, status, stdout, stderr } = spawnSync(bin, ['check', repo], { encoding: 'utf8' });
    if (error) throw error;
    this.result = { signal, status, stdout, stderr };
  } finally {
    fs.rmSync(dir, { recursive: true, force: true });
  }
});

function expectCheck(result, status, findings) {
  const stdout = [
    ...findings,
    `exunit-serial-without-reason: ${findings.length}`,
    'elixir-env-in-lib: 0',
    'per-test-db: 0',
    'swallowed-errors: 0',
    'home-config-defaults: 0',
    'handwritten-test-db: 0',
    'duplicate-code-block: 0',
    '',
  ].join('\n');
  assert.deepEqual(result, { signal: null, status, stdout, stderr: '' }, 'kogen-canon check: got a different result than wanted');
}

Then(prefix + 'the check exits {int} and reports {string}', function (status, finding) {
  expectCheck(this.result, status, [finding]);
});

Then(prefix + 'the check exits {int} without findings', function (status) {
  expectCheck(this.result, status, []);
});
