'use strict';
const { Given, When, Then, After } = require('@cucumber/cucumber');
const assert = require('node:assert/strict');
const fs = require('node:fs');
const os = require('node:os');
const path = require('node:path');
const { spawnSync } = require('node:child_process');

const prefix = 'canon-handwritten-db-uppercase-sigil-escape: ';

Given(prefix + 'a repository file {string} containing:', function (name, text) {
  if (!this.uppercaseSigilDir) this.uppercaseSigilDir = fs.mkdtempSync(path.join(os.tmpdir(), prefix.split(':')[0] + '-'));
  const file = path.join(this.uppercaseSigilDir, 'repo', name);
  fs.mkdirSync(path.dirname(file), { recursive: true });
  fs.writeFileSync(file, text + '\n');
});

When(prefix + 'I run kogen-canon check on the repository', { timeout: -1 }, function () {
  const binary = path.join(this.uppercaseSigilDir, 'kogen-canon');
  const build = spawnSync('go', ['build', '-o', binary, '.'], { encoding: 'utf8' });
  if (build.error) throw build.error;
  assert.equal(build.status, 0, `go build got status ${build.status}; want 0\n${build.stdout}${build.stderr}`);
  this.uppercaseSigilResult = spawnSync(binary, ['check', path.join(this.uppercaseSigilDir, 'repo')], { encoding: 'utf8' });
  if (this.uppercaseSigilResult.error) throw this.uppercaseSigilResult.error;
});

Then(prefix + 'check exits {int} with these handwritten database lines:', function (status, text) {
  const result = this.uppercaseSigilResult;
  const got = {
    status: result.status,
    stderr: result.stderr,
    lines: result.stdout.split('\n').filter(line => /^handwritten-test-db[ :]/.test(line)),
  };
  const want = { status, stderr: '', lines: text.split('\n') };
  assert.deepEqual(got, want, `unexpected handwritten database result: got ${JSON.stringify(got)}; want ${JSON.stringify(want)}`);
});

After(function () {
  if (this.uppercaseSigilDir) fs.rmSync(this.uppercaseSigilDir, { recursive: true, force: true });
});
