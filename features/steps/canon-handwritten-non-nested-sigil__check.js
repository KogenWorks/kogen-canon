'use strict';
const { Given, When, Then, After } = require('@cucumber/cucumber');
const assert = require('node:assert/strict');
const fs = require('node:fs');
const os = require('node:os');
const path = require('node:path');
const { spawnSync } = require('node:child_process');

const prefix = 'canon-handwritten-non-nested-sigil: ';

function assertCheck(result, status, output) {
  assert.deepEqual({
    status: result.status,
    stderr: result.stderr,
    lines: result.stdout.split('\n').filter(line => /^handwritten-test-db[ :]/.test(line)),
  }, { status, stderr: '', lines: output.split('\n') }, 'got check result; want expected status, empty stderr and handwritten database output');
}

exports.assertCheck = assertCheck;

Given(prefix + 'a repository file {string} containing:', function (name, source) {
  this.nonNestedSigilDir ??= fs.mkdtempSync(path.join(os.tmpdir(), 'canon-non-nested-sigil-'));
  const file = path.join(this.nonNestedSigilDir, 'repo', name);
  fs.mkdirSync(path.dirname(file), { recursive: true });
  fs.writeFileSync(file, source + '\n');
});

When(prefix + 'I run the check command', { timeout: -1 }, function () {
  const binary = path.join(this.nonNestedSigilDir, 'kogen-canon');
  const build = spawnSync('go', ['build', '-o', binary, '.'], { encoding: 'utf8' });
  if (build.error) throw build.error;
  assert.equal(build.status, 0, `go build: got ${build.status}; want 0\n${build.stdout}${build.stderr}`);
  this.nonNestedSigilResult = spawnSync(binary, ['check', path.join(this.nonNestedSigilDir, 'repo')], { encoding: 'utf8' });
  if (this.nonNestedSigilResult.error) throw this.nonNestedSigilResult.error;
});

Then(prefix + 'the check exits {int} with exactly these handwritten database output lines:', function (status, output) {
  assertCheck(this.nonNestedSigilResult, status, output);
});

After(function () {
  if (this.nonNestedSigilDir) fs.rmSync(this.nonNestedSigilDir, { recursive: true, force: true });
});
