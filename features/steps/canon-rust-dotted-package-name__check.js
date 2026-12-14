'use strict';

const { After, AfterAll, Given, Then, When } = require('@cucumber/cucumber');
const assert = require('node:assert/strict');
const { spawnSync } = require('node:child_process');
const fs = require('node:fs');
const os = require('node:os');
const path = require('node:path');

const prefix = 'canon-rust-dotted-package-name: ';
let buildDirectory;
let binary;

function run(command, args) {
  const { error, status, stdout, stderr } = spawnSync(command, args, { encoding: 'utf8' });
  if (error) throw error;
  return { status, stdout, stderr };
}

function executable() {
  if (binary) return binary;
  buildDirectory = fs.mkdtempSync(path.join(os.tmpdir(), 'canon-dotted-build-'));
  const candidate = path.join(buildDirectory, 'kogen-canon');
  const result = run('go', ['build', '-o', candidate, '.']);
  assert.equal(result.status, 0, `go build: got ${JSON.stringify(result)}, want exit 0`);
  binary = candidate;
  return binary;
}

After(function () {
  if (this.repository) fs.rmSync(this.repository, { recursive: true, force: true });
});

AfterAll(function () {
  if (buildDirectory) fs.rmSync(buildDirectory, { recursive: true, force: true });
});

Given(prefix + 'a repository file {string} containing:', function (name, contents) {
  if (!this.repository) this.repository = fs.mkdtempSync(path.join(os.tmpdir(), 'canon-dotted-crate-'));
  fs.writeFileSync(path.join(this.repository, name), contents + '\n');
});

When(prefix + 'I run kogen-canon check on the repository', function () {
  this.result = run(executable(), ['check', this.repository]);
});

Then(prefix + 'check exits {int} with empty stderr and stdout:', function (status, contents) {
  const stdout = contents === '' ? '' : contents + '\n';
  assert.deepEqual(this.result, { status, stdout, stderr: '' }, 'kogen-canon check: got a different exit status or output than wanted');
});
