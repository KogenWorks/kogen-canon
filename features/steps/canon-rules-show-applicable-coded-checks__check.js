'use strict';

const { After, Given, When, Then } = require('@cucumber/cucumber');
const assert = require('node:assert');
const fs = require('node:fs');
const os = require('node:os');
const path = require('node:path');
const { spawnSync } = require('node:child_process');

const P = 'canon-rules-show-applicable-coded-checks: ';
const PHASES = ['build', 'review', 'doctor'];
const CHECK_LINE = /^Check: (\S+) \((\d+) real problems\)$/;
const COUNT_LINE = /^([a-z][a-z0-9-]*): (\d+)$/;
const FINDING_LINE = /^([a-z][a-z0-9-]*) (\S+):(\d+) (\S.*)$/;

let binary;

function builtBinary() {
  if (binary) return binary;
  const dir = fs.mkdtempSync(path.join(os.tmpdir(), 'kogen-canon-rules-bin-'));
  const out = path.join(dir, 'kogen-canon');
  const r = spawnSync('go', ['build', '-o', out, '.'], { cwd: process.cwd(), encoding: 'utf8', timeout: 100000 });
  assert.strictEqual(r.status, 0, `go build -o <tmp>/kogen-canon . failed (exit ${r.status}): ${r.stdout}${r.stderr}`);
  binary = out;
  return binary;
}

function splitLines(text) {
  return text.split('\n').filter((l) => l !== '');
}

function advertised(world, phase) {
  const run = world.rules[phase];
  const checks = splitLines(run.stdout).filter((l) => l.startsWith('Check: '));
  return checks.map((l) => {
    const m = CHECK_LINE.exec(l);
    assert.ok(m, `malformed Check line ${JSON.stringify(l)} for phase ${phase}\nstdout:\n${run.stdout}`);
    return m[1];
  });
}

After(function () {
  if (this.repo) fs.rmSync(this.repo, { recursive: true, force: true });
});

Given(P + 'a repository file {string} containing:', function (rel, content) {
  if (!this.repo) this.repo = fs.mkdtempSync(path.join(os.tmpdir(), 'kogen-canon-rules-repo-'));
  const file = path.join(this.repo, rel);
  fs.mkdirSync(path.dirname(file), { recursive: true });
  fs.writeFileSync(file, content + '\n');
});

When(P + 'I run kogen-canon check and kogen-canon rules for build, review and doctor on the repository', function () {
  const bin = builtBinary();
  const check = spawnSync(bin, ['check', this.repo], { encoding: 'utf8', timeout: 20000 });
  this.check = { status: check.status, stdout: check.stdout || '', stderr: check.stderr || '' };
  this.rules = {};
  for (const phase of PHASES) {
    const r = spawnSync(bin, ['rules', this.repo, '--phase', phase], { encoding: 'utf8', timeout: 20000 });
    assert.strictEqual(r.status, 0, `kogen-canon rules --phase ${phase} exit ${r.status}: ${r.stderr}`);
    this.rules[phase] = { status: r.status, stdout: r.stdout || '', stderr: r.stderr || '' };
  }
});

Then(P + 'kogen-canon check reports no finding', function () {
  const found = splitLines(this.check.stdout).filter((l) => FINDING_LINE.test(l));
  assert.deepStrictEqual(found, [], `expected no finding lines, exit ${this.check.status}\n${this.check.stdout}`);
  assert.strictEqual(this.check.status, 0, `check exit code\n${this.check.stdout}${this.check.stderr}`);
});

Then(P + 'kogen-canon check reports a finding of {string}', function (id) {
  const ids = splitLines(this.check.stdout).map((l) => FINDING_LINE.exec(l)).filter(Boolean).map((m) => m[1]);
  assert.ok(ids.includes(id), `expected a ${id} finding from kogen-canon check, exit ${this.check.status}\n${this.check.stdout}${this.check.stderr}`);
});

Then(P + 'the advertised checks of every phase are exactly:', function (table) {
  const expected = table.raw().map((row) => row[0].trim());
  for (const phase of PHASES) {
    assert.deepStrictEqual(advertised(this, phase), expected, `Check lines of kogen-canon rules --phase ${phase}\n${this.rules[phase].stdout}`);
  }
});

Then(P + 'the advertised checks of every phase equal the checks counted by kogen-canon check', function () {
  const counted = splitLines(this.check.stdout).map((l) => COUNT_LINE.exec(l)).filter(Boolean).map((m) => m[1]);
  assert.strictEqual(new Set(counted).size, counted.length, `kogen-canon check counts a check twice\n${this.check.stdout}`);
  for (const phase of PHASES) {
    const listed = advertised(this, phase);
    assert.strictEqual(new Set(listed).size, listed.length, `kogen-canon rules --phase ${phase} lists a check twice: ${listed.join(', ')}`);
    assert.deepStrictEqual([...listed].sort(), [...counted].sort(), `advertised checks of phase ${phase} differ from the checks counted by kogen-canon check\ncheck:\n${this.check.stdout}\nrules:\n${this.rules[phase].stdout}`);
  }
});

Then(P + 'no phase advertises a check and kogen-canon check prints nothing', function () {
  assert.deepStrictEqual({ status: this.check.status, stdout: this.check.stdout }, { status: 0, stdout: '' }, `kogen-canon check exit ${this.check.status}\n${this.check.stdout}${this.check.stderr}`);
  for (const phase of PHASES) {
    assert.deepStrictEqual(advertised(this, phase), [], `Check lines of kogen-canon rules --phase ${phase}`);
  }
});
