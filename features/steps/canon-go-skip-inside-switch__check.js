'use strict';
const { Given, When, Then } = require('@cucumber/cucumber');
const assert = require('node:assert/strict');
const fs = require('node:fs');
const os = require('node:os');
const path = require('node:path');
const { spawnSync } = require('node:child_process');
const prefix = 'canon-go-skip-inside-switch: ';

Given(prefix + 'a Go repository with this a_test.go:', function (source) {
  this.switchSkipSource = source;
});

When(prefix + 'I run the check command', { timeout: 120000 }, function () {
  const work = fs.mkdtempSync(path.join(os.tmpdir(), 'canon-switch-skip-'));
  try {
    const repo = path.join(work, 'repo');
    const binary = path.join(work, process.platform === 'win32' ? 'kogen-canon.exe' : 'kogen-canon');
    fs.mkdirSync(repo);
    fs.writeFileSync(path.join(repo, 'go.mod'), 'module sample\n');
    fs.writeFileSync(path.join(repo, 'a_test.go'), this.switchSkipSource + '\n');
    const build = spawnSync('go', ['build', '-o', binary, '.'], { encoding: 'utf8' });
    if (build.error) throw build.error;
    assert.equal(build.status, 0, `go build: got status ${build.status}, want 0\n${build.stdout}${build.stderr}`);
    this.switchSkipResult = spawnSync(binary, ['check', repo], { encoding: 'utf8' });
    if (this.switchSkipResult.error) throw this.switchSkipResult.error;
  } finally {
    fs.rmSync(work, { recursive: true, force: true });
  }
});

Then(prefix + 'the command exits {int} with this skip report:', function (status, report) {
  const result = this.switchSkipResult;
  const lines = result.stdout.split('\n').filter(line => /^go-unconditional-skip[ :]/.test(line));
  assert.deepEqual(
    { status: result.status, stderr: result.stderr, lines },
    { status, stderr: '', lines: report.split('\n') },
    `got skip check result, want the stated result\nstdout:\n${result.stdout}\nstderr:\n${result.stderr}`,
  );
});
