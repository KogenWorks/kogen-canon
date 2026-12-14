'use strict';
const { Given, When, Then, After } = require('@cucumber/cucumber');
const assert = require('node:assert/strict');
const fs = require('node:fs');
const os = require('node:os');
const path = require('node:path');
const { spawnSync } = require('node:child_process');

const prefix = 'canon-elixir-env-non-nesting-sigil: ';

function assertCheck(result, status, output) {
  assert.deepEqual({
    status: result.status,
    stderr: result.stderr,
    lines: result.stdout.split('\n').filter(line => /^elixir-env-in-lib[ :]/.test(line)),
  }, { status, stderr: '', lines: output.split('\n') }, 'got checker result; want expected exit, empty stderr and exact environment output');
}

exports.assertCheck = assertCheck;

Given(prefix + 'the library source is:', function (source) {
  this.sigilDir = fs.mkdtempSync(path.join(os.tmpdir(), 'canon-env-non-nesting-'));
  this.sigilRepo = path.join(this.sigilDir, 'repo');
  fs.mkdirSync(path.join(this.sigilRepo, 'lib'), { recursive: true });
  fs.writeFileSync(path.join(this.sigilRepo, 'mix.exs'), 'defmodule Demo.MixProject do\nend\n');
  fs.writeFileSync(path.join(this.sigilRepo, 'lib', 'app.ex'), source + '\n');
});

When(prefix + 'I run the check on that repository', { timeout: -1 }, function () {
  const binary = path.join(this.sigilDir, 'kogen-canon');
  const build = spawnSync('go', ['build', '-o', binary, '.'], { encoding: 'utf8' });
  if (build.error) throw build.error;
  assert.equal(build.status, 0, `go build: got ${build.status}, want 0\n${build.stdout}${build.stderr}`);
  this.sigilResult = spawnSync(binary, ['check', this.sigilRepo], { encoding: 'utf8' });
  if (this.sigilResult.error) throw this.sigilResult.error;
});

Then(prefix + 'the checker exits {int} with this environment output:', function (status, output) {
  assertCheck(this.sigilResult, status, output);
});

After(function () {
  if (this.sigilDir) fs.rmSync(this.sigilDir, { recursive: true, force: true });
});
