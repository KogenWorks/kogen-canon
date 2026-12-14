'use strict';

const { Given, When, Then, After } = require('@cucumber/cucumber');
const assert = require('node:assert/strict');
const { spawnSync } = require('node:child_process');
const fs = require('node:fs');
const os = require('node:os');
const path = require('node:path');

const prefix = 'canon-elixir-heredoc-sigil-env: ';

Given(prefix + 'the library source is:', function (source) {
  this.heredocDir = fs.mkdtempSync(path.join(os.tmpdir(), 'canon-heredoc-env-'));
  this.heredocRepo = path.join(this.heredocDir, 'repo');
  const lib = path.join(this.heredocRepo, 'lib');
  fs.mkdirSync(lib, { recursive: true });
  fs.writeFileSync(path.join(this.heredocRepo, 'mix.exs'), 'defmodule Fixture.MixProject do\nend\n');
  fs.writeFileSync(path.join(lib, 'worker.ex'), source + '\n');
});

When(prefix + 'I run kogen-canon check', { timeout: 120000 }, function () {
  const binary = path.join(this.heredocDir, 'kogen-canon');
  const build = spawnSync('go', ['build', '-o', binary, '.'], { encoding: 'utf8' });
  if (build.error) throw build.error;
  assert.equal(build.status, 0, `go build: got ${build.status}, want 0\n${build.stdout}${build.stderr}`);
  this.heredocResult = spawnSync(binary, ['check', this.heredocRepo], { encoding: 'utf8' });
  if (this.heredocResult.error) throw this.heredocResult.error;
});

Then(prefix + 'the check exits {int} with exactly this environment output:', function (expectedStatus, expectedOutput) {
  const { status, signal, stdout, stderr } = this.heredocResult;
  const output = stdout.split('\n').filter(line => /^elixir-env-in-lib[ :]/.test(line)).join('\n');
  assert.deepEqual({ status, signal, stderr, output },
    { status: expectedStatus, signal: null, stderr: '', output: expectedOutput }, 'got different environment check output or status than wanted');
});

After(function () {
  if (this.heredocDir) fs.rmSync(this.heredocDir, { recursive: true, force: true });
});
