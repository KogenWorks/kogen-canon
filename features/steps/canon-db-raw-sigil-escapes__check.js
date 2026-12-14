'use strict';
const { Given, When, Then, After } = require('@cucumber/cucumber');
const assert = require('node:assert/strict');
const fs = require('node:fs');
const os = require('node:os');
const path = require('node:path');
const { spawnSync } = require('node:child_process');

const prefix = 'canon-db-raw-sigil-escapes: ';
const options = { timeout: -1 };

Given(prefix + 'a repository file {string} containing:', function (name, text) {
  if (!this.rawSigilEscapeDir) this.rawSigilEscapeDir = fs.mkdtempSync(path.join(os.tmpdir(), 'canon-db-raw-sigil-escapes-'));
  const file = path.join(this.rawSigilEscapeDir, 'repo', name);
  fs.mkdirSync(path.dirname(file), { recursive: true });
  fs.writeFileSync(file, text + '\n');
});

When(prefix + 'I run kogen-canon check on the repository', options, function () {
  const binary = path.join(this.rawSigilEscapeDir, 'kogen-canon');
  const build = spawnSync('go', ['build', '-o', binary, '.'], { encoding: 'utf8' });
  if (build.error) throw build.error;
  assert.equal(build.status, 0, `go build failed: ${build.stdout}${build.stderr}`);
  this.rawSigilEscapeResult = spawnSync(binary, ['check', path.join(this.rawSigilEscapeDir, 'repo')], { encoding: 'utf8' });
  if (this.rawSigilEscapeResult.error) throw this.rawSigilEscapeResult.error;
});

Then(prefix + 'check exits {int} with these handwritten database lines:', function (status, text) {
  const result = this.rawSigilEscapeResult;
  assert.deepEqual({
    status: result.status,
    stderr: result.stderr,
    lines: result.stdout.split('\n').filter(line => /^handwritten-test-db[ :]/.test(line)),
  }, { status, stderr: '', lines: text.split('\n') }, 'unexpected handwritten database check result');
});

After(function () {
  if (this.rawSigilEscapeDir) fs.rmSync(this.rawSigilEscapeDir, { recursive: true, force: true });
});
