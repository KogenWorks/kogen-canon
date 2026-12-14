'use strict';
const { Given, When, Then, After } = require('@cucumber/cucumber');
const assert = require('node:assert/strict');
const fs = require('node:fs');
const os = require('node:os');
const path = require('node:path');
const { spawnSync } = require('node:child_process');

const prefix = 'canon-elixir-raw-sigil-close: ';

Given(prefix + 'the library source is:', function (source) {
  this.rawSigilDir = fs.mkdtempSync(path.join(os.tmpdir(), 'canon-raw-sigil-close-'));
  this.rawSigilRepo = path.join(this.rawSigilDir, 'repo');
  fs.mkdirSync(path.join(this.rawSigilRepo, 'lib'), { recursive: true });
  fs.writeFileSync(path.join(this.rawSigilRepo, 'mix.exs'), '');
  fs.writeFileSync(path.join(this.rawSigilRepo, 'lib', 'worker.ex'), source + '\n');
});

When(prefix + 'I run the repository check', { timeout: -1 }, function () {
  const binary = path.join(this.rawSigilDir, 'kogen-canon');
  const build = spawnSync('go', ['build', '-o', binary, '.'], { encoding: 'utf8' });
  if (build.error) throw build.error;
  assert.equal(build.status, 0, `go build: got ${build.status}, want 0\n${build.stdout}${build.stderr}`);
  this.rawSigilResult = spawnSync(binary, ['check', this.rawSigilRepo], { encoding: 'utf8' });
  if (this.rawSigilResult.error) throw this.rawSigilResult.error;
});

Then(prefix + 'the checker exits {int} with exactly this environment output:', function (status, expected) {
  const result = this.rawSigilResult;
  const lines = result.stdout.split('\n').filter(line => /^elixir-env-in-lib[ :]/.test(line));
  assert.deepEqual({ status: result.status, stderr: result.stderr, lines },
    { status, stderr: '', lines: expected.split('\n') }, 'got different CLI status or output than wanted');
});

After(function () {
  if (this.rawSigilDir) fs.rmSync(this.rawSigilDir, { recursive: true, force: true });
});
