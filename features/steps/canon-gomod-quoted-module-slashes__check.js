'use strict';

const { Given, When, Then, After, AfterAll } = require('@cucumber/cucumber');
const assert = require('node:assert/strict');
const { execFileSync, spawnSync } = require('node:child_process');
const fs = require('node:fs');
const os = require('node:os');
const path = require('node:path');

const prefix = 'canon-gomod-quoted-module-slashes: ';
let buildDir;
let binary;

Given(prefix + 'a repository file {string} containing:', function (name, text) {
  this.repo ??= fs.mkdtempSync(path.join(os.tmpdir(), 'canon-gomod-fixture-'));
  fs.writeFileSync(path.join(this.repo, name), text + '\n');
});

When(prefix + 'I run the check command', { timeout: 120000 }, function () {
  if (!binary) {
    buildDir ??= fs.mkdtempSync(path.join(os.tmpdir(), 'canon-gomod-bin-'));
    const output = path.join(buildDir, 'kogen-canon');
    execFileSync('go', ['build', '-o', output, '.']);
    binary = output;
  }
  this.result = spawnSync(binary, ['check', this.repo], { encoding: 'utf8' });
});

Then(prefix + 'the command exits {int} and reports this provider output:', function (status, report) {
  const { status: actualStatus, stdout, stderr, error } = this.result;
  const providerOutput = stdout?.split('\n').filter(line => /^go-direct-provider-api[ :]/.test(line)).join('\n');
  const got = { status: actualStatus, providerOutput, stderr, error: error?.message };
  const want = { status, providerOutput: report, stderr: '', error: undefined };
  assert.deepEqual(got, want, `got ${JSON.stringify(got)}, want ${JSON.stringify(want)}`);
});

After(function () {
  if (this.repo) fs.rmSync(this.repo, { recursive: true, force: true });
});

AfterAll(function () {
  if (buildDir) fs.rmSync(buildDir, { recursive: true, force: true });
});
