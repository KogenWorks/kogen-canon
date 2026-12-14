'use strict';
const { Given, When, Then, After } = require('@cucumber/cucumber');
const assert = require('node:assert/strict');
const fs = require('node:fs');
const os = require('node:os');
const path = require('node:path');
const { spawnSync } = require('node:child_process');

const P = 'canon-handwritten-db-raw-elixir-sigils: ';
const options = { timeout: -1 };

function assertCheck(result, status, output) {
  assert.deepEqual({
    status: result.status,
    stderr: result.stderr,
    lines: result.stdout.split('\n').filter(line => /^handwritten-test-db[ :]/.test(line)).sort(),
  }, { status, stderr: '', lines: output.split('\n').sort() });
}

exports.assertCheck = assertCheck;

Given(P + 'a repository file {string} containing:', options, function (name, text) {
  if (!this.rawSigilDir) this.rawSigilDir = fs.mkdtempSync(path.join(os.tmpdir(), 'canon-sigils-'));
  const file = path.join(this.rawSigilDir, 'repo', name);
  fs.mkdirSync(path.dirname(file), { recursive: true });
  fs.writeFileSync(file, text + '\n');
});

When(P + 'I run the check command', options, function () {
  const binary = path.join(this.rawSigilDir, 'kogen-canon');
  const built = spawnSync('go', ['build', '-o', binary, '.'], { encoding: 'utf8' });
  if (built.error) throw built.error;
  assert.equal(built.status, 0, `go build failed: ${built.stdout}${built.stderr}`);
  this.rawSigilCheck = spawnSync(binary, ['check', path.join(this.rawSigilDir, 'repo')], { encoding: 'utf8' });
  if (this.rawSigilCheck.error) throw this.rawSigilCheck.error;
});

Then(P + 'the check exits {int} with exactly these handwritten database output lines:', options, function (status, output) {
  assertCheck(this.rawSigilCheck, status, output);
});

After(options, function () {
  if (this.rawSigilDir) fs.rmSync(this.rawSigilDir, { recursive: true, force: true });
});
