'use strict';

const { Given, When, Then, After } = require('@cucumber/cucumber');
const assert = require('node:assert/strict');
const { spawnSync } = require('node:child_process');
const fs = require('node:fs');
const os = require('node:os');
const path = require('node:path');

const prefix = 'canon-handwritten-db-all-sigils: ';

function assertCheck(result, status, output) {
  assert.deepEqual({
    status: result.status,
    stderr: result.stderr,
    lines: result.stdout.split('\n').filter(line => /^handwritten-test-db[ :]/.test(line)).sort(),
  }, { status, stderr: '', lines: output.split('\n').sort() }, 'got a different status, stderr or handwritten database report than wanted');
}

exports.assertCheck = assertCheck;

Given(prefix + 'a repository file {string} containing:', function (name, source) {
  if (!this.dbSigilDir) this.dbSigilDir = fs.mkdtempSync(path.join(os.tmpdir(), 'canon-db-sigils-'));
  const file = path.join(this.dbSigilDir, 'repo', name);
  fs.mkdirSync(path.dirname(file), { recursive: true });
  fs.writeFileSync(file, source + '\n');
});

When(prefix + 'I run the check command', { timeout: -1 }, function () {
  const binary = path.join(this.dbSigilDir, 'kogen-canon');
  const built = spawnSync('go', ['build', '-o', binary, '.'], { encoding: 'utf8' });
  if (built.error) throw built.error;
  assert.equal(built.status, 0, `go build: got ${built.status}, want 0\n${built.stdout}${built.stderr}`);
  this.dbSigilCheck = spawnSync(binary, ['check', path.join(this.dbSigilDir, 'repo')], { encoding: 'utf8' });
  if (this.dbSigilCheck.error) throw this.dbSigilCheck.error;
});

Then(prefix + 'the check exits {int} with exactly these handwritten database output lines:', function (status, output) {
  assertCheck(this.dbSigilCheck, status, output);
});

After(function () {
  if (this.dbSigilDir) fs.rmSync(this.dbSigilDir, { recursive: true, force: true });
});
