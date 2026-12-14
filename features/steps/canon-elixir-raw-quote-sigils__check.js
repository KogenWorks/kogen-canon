'use strict';
const { Given, When, Then, After } = require('@cucumber/cucumber');
const assert = require('node:assert/strict');
const fs = require('node:fs');
const os = require('node:os');
const path = require('node:path');
const { spawnSync } = require('node:child_process');

const prefix = 'canon-elixir-raw-quote-sigils: ';
const options = { timeout: -1 };

function assertCheck(result, status, output) {
  const lines = result.stdout.split('\n').filter(line => /^handwritten-test-db[ :]/.test(line));
  assert.deepEqual({ status: result.status, stderr: result.stderr, lines },
    { status, stderr: '', lines: output.split('\n') });
}

exports.assertCheck = assertCheck;

Given(prefix + 'a repository file {string} containing:', function (name, text) {
  this.quoteSigilDir ??= fs.mkdtempSync(path.join(os.tmpdir(), 'canon-quote-sigils-'));
  const file = path.join(this.quoteSigilDir, 'repo', name);
  fs.mkdirSync(path.dirname(file), { recursive: true });
  fs.writeFileSync(file, text + '\n');
});

When(prefix + 'I run the check command', options, function () {
  const binary = path.join(this.quoteSigilDir, 'kogen-canon');
  const built = spawnSync('go', ['build', '-o', binary, '.'], { encoding: 'utf8' });
  if (built.error) throw built.error;
  assert.equal(built.status, 0, `go build: got ${built.status}, want 0\n${built.stdout}${built.stderr}`);
  this.quoteSigilResult = spawnSync(binary, ['check', path.join(this.quoteSigilDir, 'repo')], { encoding: 'utf8' });
  if (this.quoteSigilResult.error) throw this.quoteSigilResult.error;
});

Then(prefix + 'the check exits {int} with exactly these handwritten database output lines:', function (status, output) {
  assertCheck(this.quoteSigilResult, status, output);
});

After(function () {
  if (this.quoteSigilDir) fs.rmSync(this.quoteSigilDir, { recursive: true, force: true });
});
