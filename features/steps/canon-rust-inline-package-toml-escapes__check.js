'use strict';

const { After, AfterAll, Given, Then, When } = require('@cucumber/cucumber');
const assert = require('node:assert/strict');
const { spawnSync } = require('node:child_process');
const fs = require('node:fs');
const os = require('node:os');
const path = require('node:path');

const prefix = 'canon-rust-inline-package-toml-escapes: ';
let buildDirectory;
let binary;

function run(command, args) {
  const { error, signal, status, stdout, stderr } = spawnSync(command, args, { encoding: 'utf8' });
  if (error) throw error;
  assert.equal(signal, null, `${command}: got signal ${signal}, want normal exit`);
  return { status, stdout, stderr };
}

function executable() {
  if (binary) return binary;
  buildDirectory = fs.mkdtempSync(path.join(os.tmpdir(), 'canon-build-'));
  const candidate = path.join(buildDirectory, 'kogen-canon');
  const got = run('go', ['build', '-o', candidate, '.']);
  assert.equal(got.status, 0, `go build: got ${JSON.stringify(got)}, want exit 0`);
  binary = candidate;
  return binary;
}

function assertCheck(got, status, stdout) {
  const want = { status, stdout, stderr: '' };
  assert.deepEqual(got, want, `kogen-canon check: got ${JSON.stringify(got)}, want ${JSON.stringify(want)}`);
}

After(function () {
  if (this.inlineEscapeCrate) fs.rmSync(this.inlineEscapeCrate, { recursive: true, force: true });
});

AfterAll(function () {
  if (buildDirectory) fs.rmSync(buildDirectory, { recursive: true, force: true });
});

Given(prefix + 'a Rust crate with this Cargo.toml:', function (manifest) {
  this.inlineEscapeCrate = fs.mkdtempSync(path.join(os.tmpdir(), 'canon-crate-'));
  fs.mkdirSync(path.join(this.inlineEscapeCrate, 'src'));
  fs.writeFileSync(path.join(this.inlineEscapeCrate, 'Cargo.toml'), manifest + '\n');
  fs.writeFileSync(path.join(this.inlineEscapeCrate, 'src', 'main.rs'), 'fn main() { let _ = "api.openai.com"; }\n');
});

When(prefix + 'I run kogen-canon check on the crate', function () {
  this.inlineEscapeResult = run(executable(), ['check', this.inlineEscapeCrate]);
});

Then(prefix + 'check exits {int} with empty stdout and stderr', function (status) {
  assertCheck(this.inlineEscapeResult, status, '');
});

Then(prefix + 'check exits {int} with empty stderr and this stdout:', function (status, output) {
  assertCheck(this.inlineEscapeResult, status, output + '\n');
});
