'use strict';

const { After, Given, When, Then } = require('@cucumber/cucumber');
const assert = require('node:assert');
const fs = require('node:fs');
const os = require('node:os');
const path = require('node:path');
const { spawnSync } = require('node:child_process');

const P = 'canon-rules-find-nested-go-modules: ';
const PHASES = ['build', 'review', 'doctor'];

let binary;

function builtBinary() {
  if (binary) return binary;
  const dir = fs.mkdtempSync(path.join(os.tmpdir(), 'canon-nested-go-bin-'));
  const out = path.join(dir, 'kogen-canon');
  const r = spawnSync('go', ['build', '-o', out, '.'], { cwd: process.cwd(), encoding: 'utf8', timeout: 100000 });
  assert.strictEqual(r.status, 0, `go build -o <tmp>/kogen-canon . failed (exit ${r.status}): ${r.stdout}${r.stderr}`);
  binary = out;
  return binary;
}

function lines(text) {
  return text.split('\n').filter((l) => l !== '');
}

function writeFile(root, rel, content) {
  const file = path.join(root, rel);
  fs.mkdirSync(path.dirname(file), { recursive: true });
  fs.writeFileSync(file, content + '\n');
}

function rulesRun(bin, root, phase) {
  const r = spawnSync(bin, ['rules', root, '--phase', phase], { encoding: 'utf8', timeout: 20000 });
  assert.strictEqual(r.status, 0, `kogen-canon rules <repo> --phase ${phase} exit ${r.status}: ${r.stderr}`);
  return r.stdout;
}

function advertised(stdout) {
  return lines(stdout).filter((l) => l.startsWith('Check: ')).map((l) => /^Check: (\S+) /.exec(l)[1]);
}

After(function () {
  for (const dir of [this.repo, this.control]) if (dir) fs.rmSync(dir, { recursive: true, force: true });
});

Given(P + 'the repository file {string} containing:', function (rel, content) {
  if (!this.repo) this.repo = fs.mkdtempSync(path.join(os.tmpdir(), 'canon-nested-go-repo-'));
  writeFile(this.repo, rel, content);
});

Given(P + 'the control file {string} containing:', function (rel, content) {
  if (!this.control) this.control = fs.mkdtempSync(path.join(os.tmpdir(), 'canon-nested-go-control-'));
  writeFile(this.control, rel, content);
});

When(P + 'I run kogen-canon check on the repository and kogen-canon rules for build, review and doctor on the repository and on the control repository', function () {
  const bin = builtBinary();
  if (!this.control) this.control = fs.mkdtempSync(path.join(os.tmpdir(), 'canon-nested-go-control-'));
  const check = spawnSync(bin, ['check', this.repo], { encoding: 'utf8', timeout: 20000 });
  this.check = { status: check.status, stdout: check.stdout || '', stderr: check.stderr || '' };
  this.rules = {};
  this.controlRules = {};
  for (const phase of PHASES) {
    this.rules[phase] = rulesRun(bin, this.repo, phase);
    this.controlRules[phase] = rulesRun(bin, this.control, phase);
  }
});

Then(P + 'kogen-canon check reports {string} at {string}', function (id, location) {
  const found = lines(this.check.stdout).filter((l) => l.startsWith(id + ' ' + location + ' '));
  assert.strictEqual(found.length, 1, `expected one ${id} finding at ${location} from kogen-canon check, exit ${this.check.status}\n${this.check.stdout}${this.check.stderr}`);
});

Then(P + 'the rules answer of every phase for the repository equals the control answer and is not empty', function () {
  for (const phase of PHASES) {
    assert.notStrictEqual(this.controlRules[phase], '', `control answer of kogen-canon rules --phase ${phase} is empty`);
    assert.strictEqual(this.rules[phase], this.controlRules[phase], `kogen-canon rules --phase ${phase} differs from the control answer\nrepository:\n${this.rules[phase]}\ncontrol:\n${this.controlRules[phase]}`);
  }
});

Then(P + 'the rules answer of every phase for the repository is empty', function () {
  for (const phase of PHASES) {
    assert.strictEqual(this.rules[phase], '', `kogen-canon rules --phase ${phase} printed:\n${this.rules[phase]}`);
  }
});

Then(P + 'the doctor answer has a line starting with {string} before a line starting with {string}', function (first, second) {
  const all = lines(this.rules.doctor);
  const a = all.findIndex((l) => l.startsWith(first));
  const b = all.findIndex((l) => l.startsWith(second));
  assert.ok(a >= 0 && b >= 0 && a < b, `expected a line starting with ${first} (index ${a}) before a line starting with ${second} (index ${b}) in:\n${this.rules.doctor}`);
});

Then(P + 'the advertised checks of every phase are the checks counted by kogen-canon check', function () {
  const counted = lines(this.check.stdout).map((l) => /^([a-z][a-z0-9-]*): \d+$/.exec(l)).filter(Boolean).map((m) => m[1]);
  assert.notStrictEqual(counted.length, 0, `kogen-canon check counted no check\n${this.check.stdout}`);
  for (const phase of PHASES) {
    assert.deepStrictEqual([...advertised(this.rules[phase])].sort(), [...counted].sort(), `Check lines of kogen-canon rules --phase ${phase} differ from the checks counted by kogen-canon check\ncheck:\n${this.check.stdout}\nrules:\n${this.rules[phase]}`);
  }
});

Then(P + 'no phase advertises a check and kogen-canon check prints nothing', function () {
  assert.deepStrictEqual({ status: this.check.status, stdout: this.check.stdout }, { status: 0, stdout: '' }, `kogen-canon check exit ${this.check.status}\n${this.check.stdout}${this.check.stderr}`);
  for (const phase of PHASES) {
    assert.deepStrictEqual(advertised(this.rules[phase]), [], `Check lines of kogen-canon rules --phase ${phase}`);
  }
});
