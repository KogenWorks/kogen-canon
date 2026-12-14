'use strict';

const { After, AfterAll, Given, Then, When } = require('@cucumber/cucumber');
const assert = require('node:assert/strict');
const { spawnSync } = require('node:child_process');
const fs = require('node:fs');
const os = require('node:os');
const path = require('node:path');

const prefix = 'canon-rust-multiline-toml-package-name: ';
let buildDirectory;
let binary;

function run(command, args) {
  const result = spawnSync(command, args, { encoding: 'utf8' });
  if (result.error) throw result.error;
  return { status: result.status, stdout: result.stdout, stderr: result.stderr };
}

function executable() {
  if (binary) return binary;
  buildDirectory = fs.mkdtempSync(path.join(os.tmpdir(), 'canon-build-'));
  const candidate = path.join(buildDirectory, 'kogen-canon');
  const result = run('go', ['build', '-o', candidate, '.']);
  assert.equal(result.status, 0, `go build: got ${JSON.stringify(result)}, want exit 0`);
  binary = candidate;
  return binary;
}

function assertCheck(result, status, stdout) {
  assert.deepEqual(result, { status, stdout, stderr: '' }, 'kogen-canon check: got a different exit status or output than wanted');
}

After(function () {
  if (this.repository) fs.rmSync(this.repository, { recursive: true, force: true });
});

AfterAll(function () {
  if (buildDirectory) fs.rmSync(buildDirectory, { recursive: true, force: true });
});

Given(prefix + 'a repository file {string} containing:', function (name, contents) {
  if (!this.repository) this.repository = fs.mkdtempSync(path.join(os.tmpdir(), 'canon-crate-'));
  const file = path.join(this.repository, name);
  fs.mkdirSync(path.dirname(file), { recursive: true });
  fs.writeFileSync(file, contents + '\n');
});

When(prefix + 'I run kogen-canon check on the repository', function () {
  this.result = run(executable(), ['check', this.repository]);
});

Then(prefix + 'check exits {int} with empty stderr and this stdout:', function (status, contents) {
  assertCheck(this.result, status, contents + '\n');
});

Then(prefix + 'check exits {int} with empty stderr and stdout', function (status) {
  assertCheck(this.result, status, '');
});
