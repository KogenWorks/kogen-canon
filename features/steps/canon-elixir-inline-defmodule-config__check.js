'use strict';
const { Given, When, Then, After } = require('@cucumber/cucumber');
const assert = require('node:assert/strict');
const fs = require('node:fs');
const os = require('node:os');
const path = require('node:path');
const { spawnSync } = require('node:child_process');
const observe = require('./canon-elixir-inline-defmodule-config__driver/result.cjs');

const prefix = 'canon-elixir-inline-defmodule-config: ';

Given(prefix + 'the Elixir file {string} contains:', function (file, source) {
  this.inlineModuleDir = fs.mkdtempSync(path.join(os.tmpdir(), 'canon-inline-module-'));
  this.inlineModuleRepo = path.join(this.inlineModuleDir, 'repo');
  fs.mkdirSync(path.join(this.inlineModuleRepo, 'lib'), { recursive: true });
  fs.writeFileSync(path.join(this.inlineModuleRepo, 'mix.exs'), '');
  fs.writeFileSync(path.join(this.inlineModuleRepo, file), source + '\n');
});

When(prefix + 'I check the repository', function () {
  const binary = path.join(this.inlineModuleDir, 'kogen-canon');
  const build = spawnSync('go', ['build', '-o', binary, '.'], { encoding: 'utf8' });
  if (build.error) throw build.error;
  assert.equal(build.status, 0, `go build: got ${build.status}, want 0\n${build.stdout}${build.stderr}`);
  this.inlineModuleResult = spawnSync(binary, ['check', this.inlineModuleRepo], { encoding: 'utf8' });
});

Then(prefix + 'the checker exits {int} with this environment output:', function (status, output) {
  observe(this.inlineModuleResult, status, output);
});

After(function () {
  if (this.inlineModuleDir) fs.rmSync(this.inlineModuleDir, { recursive: true, force: true });
});
