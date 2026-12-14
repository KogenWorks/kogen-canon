'use strict';

const { After, AfterAll, Given, Then, When } = require('@cucumber/cucumber');
const assert = require('node:assert/strict');
const { spawnSync } = require('node:child_process');
const fs = require('node:fs');
const os = require('node:os');
const path = require('node:path');

const prefix = 'canon-cargo-inline-package-table: ';
let buildDirectory;
let binary;

function run(command, args) {
  const { error, status, stdout, stderr } = spawnSync(command, args, { encoding: 'utf8' });
  if (error) throw error;
  return { status, stdout, stderr };
}

After(function () {
  if (this.crate) fs.rmSync(this.crate, { recursive: true, force: true });
});

AfterAll(function () {
  if (buildDirectory) fs.rmSync(buildDirectory, { recursive: true, force: true });
});

Given(prefix + 'a Rust crate whose Cargo.toml contains:', function (manifest) {
  this.crate = fs.mkdtempSync(path.join(os.tmpdir(), 'canon-inline-crate-'));
  const src = path.join(this.crate, 'src');
  fs.mkdirSync(src);
  fs.writeFileSync(path.join(this.crate, 'Cargo.toml'), manifest + '\n');
  fs.writeFileSync(path.join(src, 'main.rs'), 'const ENDPOINT: &str = "https://api.openai.com/v1/responses";\n');
});

When(prefix + 'I run kogen-canon check on the crate', function () {
  if (!binary) {
    buildDirectory = fs.mkdtempSync(path.join(os.tmpdir(), 'canon-inline-build-'));
    const candidate = path.join(buildDirectory, 'kogen-canon');
    const result = run('go', ['build', '-o', candidate, '.']);
    assert.equal(result.status, 0, `go build: got ${JSON.stringify(result)}, want exit 0`);
    binary = candidate;
  }
  this.result = run(binary, ['check', this.crate]);
});

Then(prefix + 'check exits {int} with empty stderr and stdout:', function (status, contents) {
  const stdout = contents === '' ? '' : contents + '\n';
  assert.deepEqual(this.result, { status, stdout, stderr: '' }, 'kogen-canon check: got a different exit status or output than wanted');
});
