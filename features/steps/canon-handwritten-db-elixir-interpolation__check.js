'use strict';
const { Given, When, Then, AfterAll } = require('@cucumber/cucumber');
const { spawnSync } = require('node:child_process');
const fs = require('node:fs');
const os = require('node:os');
const path = require('node:path');
const observe = require('./canon-handwritten-db-elixir-interpolation__driver/result.cjs');

const prefix = 'canon-handwritten-db-elixir-interpolation: ';
let root;
let binary;
AfterAll(function () {
  if (root) fs.rmSync(root, { recursive: true, force: true });
});
Given(prefix + 'a Mix repository defining DataCase', function () {
  if (!root) root = fs.mkdtempSync(path.join(os.tmpdir(), 'canon-handwritten-interpolation-'));
  this.repo = fs.mkdtempSync(path.join(root, 'repo-'));
  fs.writeFileSync(path.join(this.repo, 'mix.exs'), 'defmodule App.MixProject do\n  use Mix.Project\nend\n');
  fs.mkdirSync(path.join(this.repo, 'test', 'support'), { recursive: true });
  fs.writeFileSync(path.join(this.repo, 'test', 'support', 'data_case.ex'), 'defmodule DataCase do\n  use ExUnit.CaseTemplate\nend\n');
});
Given(prefix + 'test source:', function (source) {
  fs.writeFileSync(path.join(this.repo, 'test', 'demo_test.exs'), source + '\n');
});
When(prefix + 'I run the check command', { timeout: 120000 }, function () {
  if (!binary) {
    const output = path.join(root, 'kogen-canon');
    const build = spawnSync('go', ['build', '-o', output, '.'], { encoding: 'utf8' });
    if (build.error) throw build.error;
    if (build.status !== 0) throw new Error(`go build: got exit ${build.status}, want 0\n${build.stdout}${build.stderr}`);
    binary = output;
  }
  this.result = spawnSync(binary, ['check', this.repo], { encoding: 'utf8' });
  if (this.result.error) throw this.result.error;
});
Then(prefix + 'the command exits with {int} and reports exactly these handwritten database check lines:', function (status, lines) {
  observe(this.result, status, lines);
});
