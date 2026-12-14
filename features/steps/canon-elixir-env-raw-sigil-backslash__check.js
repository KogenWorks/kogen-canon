'use strict';

const { Given, When, Then, After } = require('@cucumber/cucumber');
const assert = require('node:assert/strict');
const { spawnSync } = require('node:child_process');
const fs = require('node:fs');
const os = require('node:os');
const path = require('node:path');

const prefix = 'canon-elixir-env-raw-sigil-backslash: ';

Given(prefix + 'the library source is:', function (source) {
  this.workspace = fs.mkdtempSync(path.join(os.tmpdir(), prefix.slice(0, -2) + '-'));
  this.fixture = path.join(this.workspace, 'repo');
  fs.mkdirSync(path.join(this.fixture, 'lib'), { recursive: true });
  fs.writeFileSync(path.join(this.fixture, 'mix.exs'), '');
  fs.writeFileSync(path.join(this.fixture, 'lib', 'app.ex'), source + '\n');
});

When(prefix + 'I run the repository check', { timeout: 120000 }, function () {
  const binary = path.join(this.workspace, 'kogen-canon');
  const build = spawnSync('go', ['build', '-o', binary, '.'], { encoding: 'utf8' });
  if (build.error) throw build.error;
  assert.equal(build.status, 0, `go build: got ${build.status}, want 0\n${build.stdout}${build.stderr}`);
  this.result = spawnSync(binary, ['check', this.fixture], { encoding: 'utf8' });
  if (this.result.error) throw this.result.error;
});

Then(prefix + 'the checker exits {int} with exactly this environment output:', function (status, expected) {
  const result = this.result;
  const lines = result.stdout.split('\n').filter(line => /^elixir-env-in-lib[ :]/.test(line));
  assert.deepEqual({ status: result.status, stderr: result.stderr, lines },
    { status, stderr: '', lines: expected.split('\n') }, 'got different CLI status or output than wanted');
});

After(function () {
  if (this.workspace) fs.rmSync(this.workspace, { recursive: true, force: true });
});
