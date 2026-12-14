'use strict';
const { Given, When, Then } = require('@cucumber/cucumber');
const assert = require('node:assert/strict');
const fs = require('node:fs');
const os = require('node:os');
const path = require('node:path');
const { spawnSync } = require('node:child_process');
const prefix = 'canon-go-skip-in-select: ';

Given(prefix + 'a Go module with this demo_test.go:', function (source) {
  this.skipSource = source;
});

When(prefix + 'I run the check command', { timeout: 120000 }, function () {
  const work = fs.mkdtempSync(path.join(os.tmpdir(), 'canon-select-skip-'));
  try {
    const repo = path.join(work, 'repo');
    const binary = path.join(work, process.platform === 'win32' ? 'kogen-canon.exe' : 'kogen-canon');
    fs.mkdirSync(repo);
    fs.writeFileSync(path.join(repo, 'go.mod'), 'module demo\n');
    fs.writeFileSync(path.join(repo, 'demo_test.go'), this.skipSource + '\n');
    const build = spawnSync('go', ['build', '-o', binary, '.'], { encoding: 'utf8' });
    if (build.error) throw build.error;
    assert.equal(build.status, 0, `go build: got status ${build.status}, want 0\n${build.stdout}${build.stderr}`);
    this.skipResult = spawnSync(binary, ['check', repo], { encoding: 'utf8' });
    if (this.skipResult.error) throw this.skipResult.error;
  } finally {
    fs.rmSync(work, { recursive: true, force: true });
  }
});

Then(prefix + 'the command exits {int} with this report:', function (status, report) {
  const got = this.skipResult;
  const want = { status, stdout: report + '\n', stderr: '' };
  assert.deepEqual(
    { status: got.status, stdout: got.stdout, stderr: got.stderr },
    want,
    `got CLI exit ${got.status}, stdout and stderr, want exit ${status}, the stated report and empty stderr\nstdout:\n${got.stdout}stderr:\n${got.stderr}`,
  );
});
