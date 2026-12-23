'use strict';

const { After, AfterAll, Given, When, Then } = require('@cucumber/cucumber');
const assert = require('node:assert');
const fs = require('node:fs');
const os = require('node:os');
const path = require('node:path');
const { spawnSync } = require('node:child_process');

const P = 'canon-rules-find-nested-mix-apps: ';
const PHASES = ['build', 'review', 'doctor'];
const NO_TIMEOUT = { timeout: -1 };

let binaryDir;

function builtBinary() {
  if (!binaryDir) {
    binaryDir = fs.mkdtempSync(path.join(os.tmpdir(), 'canon-nested-mix-bin-'));
    const r = spawnSync('go', ['build', '-o', path.join(binaryDir, 'kogen-canon'), '.'], { cwd: process.cwd(), encoding: 'utf8' });
    assert.strictEqual(r.status, 0, `go build -o <tmp>/kogen-canon . failed (exit ${r.status}): ${r.stdout}${r.stderr}`);
  }
  return path.join(binaryDir, 'kogen-canon');
}

function lines(text) {
  return text.split('\n').filter((l) => l !== '');
}

function tempDir(world, key) {
  if (!world[key]) world[key] = fs.mkdtempSync(path.join(os.tmpdir(), `canon-nested-mix-${key}-`));
  return world[key];
}

function writeFile(root, rel, content) {
  const file = path.join(root, rel);
  fs.mkdirSync(path.dirname(file), { recursive: true });
  fs.writeFileSync(file, content + '\n');
}

function rulesRun(bin, root, phase) {
  const r = spawnSync(bin, ['rules', root, '--phase', phase], { encoding: 'utf8' });
  assert.strictEqual(r.status, 0, `kogen-canon rules ${root} --phase ${phase} exit ${r.status}: ${r.stderr}`);
  return r.stdout;
}

function advertised(stdout) {
  return lines(stdout).filter((l) => l.startsWith('Check: ')).map((l) => /^Check: (\S+) /.exec(l)[1]);
}

function runAll(world, target) {
  const bin = builtBinary();
  const check = spawnSync(bin, ['check', world.repo], { encoding: 'utf8' });
  world.check = { status: check.status, stdout: check.stdout || '', stderr: check.stderr || '' };
  world.rules = {};
  world.controlRules = {};
  const controlRoot = tempDir(world, 'control');
  for (const phase of PHASES) {
    world.rules[phase] = rulesRun(bin, target, phase);
    world.controlRules[phase] = rulesRun(bin, controlRoot, phase);
  }
}

After(NO_TIMEOUT, function () {
  for (const dir of [this.repo, this.control, this.outside, this.linkHome]) if (dir) fs.rmSync(dir, { recursive: true, force: true });
});

AfterAll(NO_TIMEOUT, function () {
  if (binaryDir) fs.rmSync(binaryDir, { recursive: true, force: true });
});

Given(P + 'the repository file {string} containing:', NO_TIMEOUT, function (rel, content) {
  writeFile(tempDir(this, 'repo'), rel, content);
});

Given(P + 'the control file {string} containing:', NO_TIMEOUT, function (rel, content) {
  writeFile(tempDir(this, 'control'), rel, content);
});

Given(P + 'the outside file {string} containing:', NO_TIMEOUT, function (rel, content) {
  writeFile(tempDir(this, 'outside'), rel, content);
});

Given(P + 'the repository link {string} points to the outside tree', NO_TIMEOUT, function (rel) {
  const link = path.join(tempDir(this, 'repo'), rel);
  fs.mkdirSync(path.dirname(link), { recursive: true });
  fs.symlinkSync(tempDir(this, 'outside'), link);
});

When(P + 'I run kogen-canon check on the repository and kogen-canon rules for build, review and doctor on the repository and on the control repository', NO_TIMEOUT, function () {
  tempDir(this, 'repo');
  runAll(this, this.repo);
});

When(P + 'I run kogen-canon check on the repository and kogen-canon rules for build, review and doctor on a link to the repository and on the control repository', NO_TIMEOUT, function () {
  tempDir(this, 'repo');
  const link = path.join(tempDir(this, 'linkHome'), 'repo-link');
  fs.symlinkSync(this.repo, link);
  runAll(this, link);
});

Then(P + 'kogen-canon check reports {string} at {string}', NO_TIMEOUT, function (id, location) {
  const found = lines(this.check.stdout).filter((l) => l.startsWith(id + ' ' + location + ' '));
  assert.strictEqual(found.length, 1, `expected one ${id} finding at ${location} from kogen-canon check, exit ${this.check.status}\n${this.check.stdout}${this.check.stderr}`);
});

Then(P + 'the rules answer of every phase for the repository equals the control answer and is not empty', NO_TIMEOUT, function () {
  for (const phase of PHASES) {
    assert.notStrictEqual(this.controlRules[phase], '', `control answer of kogen-canon rules --phase ${phase} is empty`);
    assert.strictEqual(this.rules[phase], this.controlRules[phase], `kogen-canon rules --phase ${phase} differs from the control answer\nrepository:\n${this.rules[phase]}\ncontrol:\n${this.controlRules[phase]}`);
  }
});

Then(P + 'the rules answer of every phase for the repository is empty', NO_TIMEOUT, function () {
  for (const phase of PHASES) {
    assert.strictEqual(this.rules[phase], '', `kogen-canon rules --phase ${phase} printed:\n${this.rules[phase]}`);
  }
});

Then(P + 'no line of any rules answer for the repository appears twice', NO_TIMEOUT, function () {
  for (const phase of PHASES) {
    const all = lines(this.rules[phase]);
    const repeated = all.filter((l, i) => all.indexOf(l) !== i);
    assert.deepStrictEqual(repeated, [], `kogen-canon rules --phase ${phase} repeats lines:\n${repeated.join('\n')}`);
  }
});

Then(P + 'the doctor answer has a line starting with {string}', NO_TIMEOUT, function (prefix) {
  assert.ok(lines(this.rules.doctor).some((l) => l.startsWith(prefix)), `no line starting with ${prefix} in:\n${this.rules.doctor}`);
});

Then(P + 'the doctor answer has no line starting with {string}', NO_TIMEOUT, function (prefix) {
  assert.ok(!lines(this.rules.doctor).some((l) => l.startsWith(prefix)), `a line starting with ${prefix} in:\n${this.rules.doctor}`);
});

Then(P + 'the doctor answer has a line starting with {string} before a line starting with {string}', NO_TIMEOUT, function (first, second) {
  const all = lines(this.rules.doctor);
  const a = all.findIndex((l) => l.startsWith(first));
  const b = all.findIndex((l) => l.startsWith(second));
  assert.ok(a >= 0 && b >= 0 && a < b, `expected a line starting with ${first} (index ${a}) before a line starting with ${second} (index ${b}) in:\n${this.rules.doctor}`);
});

Then(P + 'the advertised checks of every phase are the checks counted by kogen-canon check', NO_TIMEOUT, function () {
  const counted = lines(this.check.stdout).map((l) => /^([a-z][a-z0-9-]*): \d+$/.exec(l)).filter(Boolean).map((m) => m[1]);
  assert.notStrictEqual(counted.length, 0, `kogen-canon check counted no check\n${this.check.stdout}`);
  for (const phase of PHASES) {
    assert.deepStrictEqual([...advertised(this.rules[phase])].sort(), [...counted].sort(), `Check lines of kogen-canon rules --phase ${phase} differ from the checks counted by kogen-canon check\ncheck:\n${this.check.stdout}\nrules:\n${this.rules[phase]}`);
  }
});

Then(P + 'no phase advertises a check and kogen-canon check prints nothing', NO_TIMEOUT, function () {
  assert.deepStrictEqual({ status: this.check.status, stdout: this.check.stdout }, { status: 0, stdout: '' }, `kogen-canon check exit ${this.check.status}\n${this.check.stdout}${this.check.stderr}`);
  for (const phase of PHASES) {
    assert.deepStrictEqual(advertised(this.rules[phase]), [], `Check lines of kogen-canon rules --phase ${phase}`);
  }
});
