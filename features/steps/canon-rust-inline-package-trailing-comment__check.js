'use strict';

const { After, Given, Then, When } = require('@cucumber/cucumber');
const assert = require('node:assert/strict');
const { execFileSync, spawnSync } = require('node:child_process');
const fs = require('node:fs');
const os = require('node:os');
const path = require('node:path');

const slug = 'canon-rust-inline-package-trailing-comment';
const prefix = slug + ': ';

After(function () {
  if (this.workspace) fs.rmSync(this.workspace, { recursive: true, force: true });
});

Given(prefix + 'a Rust crate whose Cargo.toml contains:', function (manifest) {
  this.workspace = fs.mkdtempSync(path.join(os.tmpdir(), slug + '-'));
  this.crate = path.join(this.workspace, 'crate');
  fs.mkdirSync(path.join(this.crate, 'src'), { recursive: true });
  fs.writeFileSync(path.join(this.crate, 'Cargo.toml'), manifest + '\n');
  fs.writeFileSync(path.join(this.crate, 'src', 'main.rs'), 'const ENDPOINT: &str = "https://api.openai.com/v1/responses";\n');
});

When(prefix + 'I run kogen-canon check on the crate', function () {
  const binary = path.join(this.workspace, 'kogen-canon');
  execFileSync('go', ['build', '-o', binary, '.']);
  const { error, status, stdout, stderr } = spawnSync(binary, ['check', this.crate], { encoding: 'utf8' });
  if (error) throw error;
  this.result = { status, stdout, stderr };
});

Then(prefix + 'check exits {int} with empty stderr and stdout:', function (status, contents) {
  const stdout = contents === '' ? '' : contents + '\n';
  assert.deepEqual(this.result, { status, stdout, stderr: '' }, 'kogen-canon check result differs');
});
