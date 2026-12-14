'use strict';

const { Given, When, Then, After } = require('@cucumber/cucumber');
const { spawnSync } = require('node:child_process');
const assert = require('node:assert/strict');
const fs = require('node:fs');
const os = require('node:os');
const path = require('node:path');
const assertProviderResult = require('./canon-direct-provider-utf8-bom__driver/result.cjs');

const P = 'canon-direct-provider-utf8-bom: ';

Given(P + 'the manifest {string} starts with a UTF-8 BOM followed by:', function (name, text) {
  this.bomWorkDir = fs.mkdtempSync(path.join(os.tmpdir(), 'canon-bom-'));
  this.bomRepo = path.join(this.bomWorkDir, 'repo');
  fs.mkdirSync(this.bomRepo);
  fs.writeFileSync(path.join(this.bomRepo, name), '\uFEFF' + text + '\n', 'utf8');
});

Given(P + 'the source file {string} contains:', function (name, text) {
  fs.writeFileSync(path.join(this.bomRepo, name), text + '\n', 'utf8');
});

When(P + 'I run kogen-canon check on the repository', function () {
  const binary = path.join(this.bomWorkDir, 'kogen-canon');
  const build = spawnSync('go', ['build', '-o', binary, '.'], { encoding: 'utf8' });
  if (build.error) throw build.error;
  assert.equal(build.status, 0, `go build: got exit ${build.status}, want 0\n${build.stdout}${build.stderr}`);
  this.bomResult = spawnSync(binary, ['check', this.bomRepo], { encoding: 'utf8' });
  if (this.bomResult.error) throw this.bomResult.error;
});

Then(P + 'check exits {int} with this provider output:', function (status, output) {
  assertProviderResult(this.bomResult, status, output);
});

After(function () {
  if (this.bomWorkDir) fs.rmSync(this.bomWorkDir, { recursive: true, force: true });
});
