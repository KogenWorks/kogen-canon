'use strict';
const { Given, When, Then, AfterAll } = require('@cucumber/cucumber');
const { spawnSync } = require('node:child_process');
const fs = require('node:fs');
const os = require('node:os');
const path = require('node:path');
const observe = require('./canon-elixir-env-in-string-interpolation__driver/result.cjs');

const prefix = 'canon-elixir-env-in-string-interpolation: ';
let root;
let binary;
AfterAll(function () {
  if (root) fs.rmSync(root, { recursive: true, force: true });
});
Given(prefix + 'a Mix repository with this source in lib\\/worker.ex:', function (source) {
  if (!root) root = fs.mkdtempSync(path.join(os.tmpdir(), 'canon-interpolation-'));
  this.repo = fs.mkdtempSync(path.join(root, 'repo-'));
  fs.writeFileSync(path.join(this.repo, 'mix.exs'), '');
  fs.mkdirSync(path.join(this.repo, 'lib'));
  fs.writeFileSync(path.join(this.repo, 'lib', 'worker.ex'), source + '\n');
});
When(prefix + 'I run the check command', function () {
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
Then(prefix + 'the command exits with {int} and reports exactly these environment check lines:', function (status, lines) {
  observe(this.result, status, lines);
});
