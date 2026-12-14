'use strict';
const { Given, When, Then, After } = require('@cucumber/cucumber');
const assert = require('node:assert/strict');
const fs = require('node:fs');
const os = require('node:os');
const path = require('node:path');
const { spawnSync } = require('node:child_process');

const prefix = 'canon-elixir-env-all-sigil-delimiters: ';

function assertCheck(result, status, expected) {
  const lines = result.stdout.split('\n').filter(line => /^elixir-env-in-lib[ :]/.test(line));
  assert.deepEqual({ status: result.status, stderr: result.stderr, lines },
    { status, stderr: '', lines: expected.split('\n') }, 'got different CLI output or status than wanted');
}

exports.assertCheck = assertCheck;

Given(prefix + 'an Elixir repository', function () {
  this.sigilDir = fs.mkdtempSync(path.join(os.tmpdir(), 'canon-env-sigils-'));
  this.sigilRepo = path.join(this.sigilDir, 'repo');
  fs.mkdirSync(path.join(this.sigilRepo, 'lib'), { recursive: true });
  fs.writeFileSync(path.join(this.sigilRepo, 'mix.exs'), 'defmodule App.MixProject do\nend\n');
});

Given(prefix + 'lib\\/app.ex contains:', function (source) {
  fs.writeFileSync(path.join(this.sigilRepo, 'lib', 'app.ex'), source + '\n');
});

When(prefix + 'I run kogen-canon check', { timeout: -1 }, function () {
  const binary = path.join(this.sigilDir, 'kogen-canon');
  const built = spawnSync('go', ['build', '-o', binary, '.'], { encoding: 'utf8' });
  if (built.error) throw built.error;
  assert.equal(built.status, 0, `go build: got ${built.status}, want 0\n${built.stdout}${built.stderr}`);
  this.sigilResult = spawnSync(binary, ['check', this.sigilRepo], { encoding: 'utf8' });
  if (this.sigilResult.error) throw this.sigilResult.error;
});

Then(prefix + 'the check exits {int} with exactly this environment output:', function (status, output) {
  assertCheck(this.sigilResult, status, output);
});

After(function () {
  if (this.sigilDir) fs.rmSync(this.sigilDir, { recursive: true, force: true });
});
