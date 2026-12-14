'use strict';
const { Given, When, Then } = require('@cucumber/cucumber');
const assert = require('node:assert/strict');
const { spawnSync } = require('node:child_process');
const fs = require('node:fs');
const os = require('node:os');
const path = require('node:path');
const assertProviderResult = require('./canon-gomod-compact-quoted-module__driver/result.cjs');

const prefix = 'canon-gomod-compact-quoted-module: ';

Given(prefix + 'client.go contains:', function (source) {
  this.source = source;
});

Given(prefix + 'go.mod contains:', function (manifest) {
  this.manifest = manifest;
});

When(prefix + 'I run kogen-canon check on the repository', function () {
  const temp = fs.mkdtempSync(path.join(os.tmpdir(), 'canon-compact-quoted-'));
  try {
    const binary = path.join(temp, 'kogen-canon');
    const build = spawnSync('go', ['build', '-o', binary, '.'], { encoding: 'utf8' });
    if (build.error) throw build.error;
    assert.equal(build.status, 0, `go build: got exit ${build.status}, want 0\n${build.stdout}${build.stderr}`);
    const repo = path.join(temp, 'repo');
    fs.mkdirSync(repo);
    fs.writeFileSync(path.join(repo, 'go.mod'), this.manifest + '\n');
    fs.writeFileSync(path.join(repo, 'client.go'), this.source + '\n');
    this.result = spawnSync(binary, ['check', repo], { encoding: 'utf8' });
    if (this.result.error) throw this.result.error;
  } finally {
    fs.rmSync(temp, { recursive: true, force: true });
  }
});

Then(prefix + 'exit {int} with exactly this provider output:', function (status, output) {
  assertProviderResult(this.result, status, output);
});
