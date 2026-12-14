'use strict';
const { Given, When, Then, After, AfterAll } = require('@cucumber/cucumber');
const assert = require('node:assert/strict');
const { spawnSync } = require('node:child_process');
const fs = require('node:fs');
const os = require('node:os');
const path = require('node:path');

const P = 'canon-direct-provider-module-block: ';
let buildDir;
let binary;

function builtBinary() {
  if (!binary) {
    buildDir = fs.mkdtempSync(path.join(os.tmpdir(), 'canon-build-'));
    const output = path.join(buildDir, 'kogen-canon');
    const result = spawnSync('go', ['build', '-o', output, '.'], { encoding: 'utf8' });
    if (result.error) throw result.error;
    assert.equal(result.status, 0, `go build: got exit ${result.status}, want 0\n${result.stdout}${result.stderr}`);
    binary = output;
  }
  return binary;
}

Given(P + 'the repository has this go.mod:', function (manifest) {
  this.repo = fs.mkdtempSync(path.join(os.tmpdir(), 'canon-module-'));
  fs.writeFileSync(path.join(this.repo, 'go.mod'), manifest + '\n');
});

Given(P + 'the repository has this client.go:', function (source) {
  fs.writeFileSync(path.join(this.repo, 'client.go'), source + '\n');
});

When(P + 'I run kogen-canon check on the repository', function () {
  this.result = spawnSync(builtBinary(), ['check', this.repo], { encoding: 'utf8' });
  if (this.result.error) throw this.result.error;
});

Then(P + 'the exit code is {int} and the provider output is exactly:', function (status, output) {
  const providerLines = this.result.stdout.split('\n').filter(line => /^go-direct-provider-api(?: |:|$)/.test(line));
  assert.deepEqual(
    { status: this.result.status, providerLines, stderr: this.result.stderr },
    { status, providerLines: output.split('\n'), stderr: '' },
    `kogen-canon check: got exit ${this.result.status}\n${this.result.stdout}${this.result.stderr}\nwant exit ${status} and provider output:\n${output}`,
  );
});

After(function () {
  if (this.repo) fs.rmSync(this.repo, { recursive: true, force: true });
});

AfterAll(function () {
  if (buildDir) fs.rmSync(buildDir, { recursive: true, force: true });
});
