'use strict';

const { Given, When, Then, After } = require('@cucumber/cucumber');
const assert = require('node:assert/strict');
const fs = require('node:fs');
const os = require('node:os');
const path = require('node:path');
const { spawnSync } = require('node:child_process');

const prefix = 'canon-elixir-env-other-sigils: ';

Given(prefix + 'the Elixir library source is:', function (source) {
  this.otherSigilDir = fs.mkdtempSync(path.join(os.tmpdir(), 'canon-other-sigils-'));
  this.otherSigilRepo = path.join(this.otherSigilDir, 'repo');
  const lib = path.join(this.otherSigilRepo, 'lib');
  fs.mkdirSync(lib, { recursive: true });
  fs.writeFileSync(path.join(this.otherSigilRepo, 'mix.exs'), 'defmodule App.MixProject do\nend\n');
  fs.writeFileSync(path.join(lib, 'app.ex'), source + '\n');
});

When(prefix + 'I run kogen-canon check', { timeout: 120000 }, function () {
  const binary = path.join(this.otherSigilDir, 'kogen-canon');
  const built = spawnSync('go', ['build', '-o', binary, '.'], { encoding: 'utf8' });
  if (built.error) throw built.error;
  assert.equal(built.status, 0, `go build: got ${built.status}, want 0\n${built.stdout}${built.stderr}`);
  this.otherSigilResult = spawnSync(binary, ['check', this.otherSigilRepo], { encoding: 'utf8' });
  if (this.otherSigilResult.error) throw this.otherSigilResult.error;
});

Then(prefix + 'the check exits {int} with exactly this environment output:', function (status, output) {
  const { status: actualStatus, stdout, stderr } = this.otherSigilResult;
  const lines = stdout.split('\n').filter(line => /^elixir-env-in-lib[ :]/.test(line));
  assert.deepEqual({ status: actualStatus, stderr, lines },
    { status, stderr: '', lines: output.split('\n') }, 'got different CLI output or status than wanted');
});

After(function () {
  if (this.otherSigilDir) fs.rmSync(this.otherSigilDir, { recursive: true, force: true });
});
