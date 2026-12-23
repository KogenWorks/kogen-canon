'use strict';

const { After, AfterAll, Given, When, Then } = require('@cucumber/cucumber');
const assert = require('node:assert');
const crypto = require('node:crypto');
const fs = require('node:fs');
const os = require('node:os');
const path = require('node:path');
const { spawnSync } = require('node:child_process');

const P = 'canon-rules-refuses-an-unreadable-folder: ';
const KEY = 'canonRulesRefusesAnUnreadableFolder';
const NO_TIMEOUT = { timeout: -1 };

let binaryDir;

function builtBinary() {
  if (!binaryDir) {
    binaryDir = fs.mkdtempSync(path.join(os.tmpdir(), 'canon-unreadable-bin-'));
    const r = spawnSync('go', ['build', '-o', path.join(binaryDir, 'kogen-canon'), '.'], { cwd: process.cwd(), encoding: 'utf8' });
    assert.strictEqual(r.status, 0, `go build failed (exit ${r.status}): ${r.stdout}${r.stderr}`);
  }
  return path.join(binaryDir, 'kogen-canon');
}

function state(world) {
  if (!world[KEY]) {
    const base = fs.mkdtempSync(path.join(os.tmpdir(), 'canon-unreadable-'));
    const folder = path.join(base, 'project');
    fs.mkdirSync(folder);
    world[KEY] = { base, folder, given: folder, locked: [] };
  }
  return world[KEY];
}

function run(world, given, phase, cwd) {
  const r = spawnSync(builtBinary(), ['rules', given, '--phase', phase], { cwd });
  assert.ifError(r.error);
  Object.assign(state(world), { given, status: r.status, stdout: r.stdout, stderr: r.stderr.toString('utf8') });
}

function answer(s) {
  return `rules ${s.given}: exit ${s.status}, ${s.stdout.length} bytes on stdout, stderr ${JSON.stringify(s.stderr)}`;
}

function assertRefused(s, named, cause) {
  assert.strictEqual(s.status, 2, answer(s));
  assert.strictEqual(s.stdout.length, 0, `stdout is not empty; ${answer(s)}`);
  assert.match(s.stderr, /^[^\n]+\n$/, `stderr is not one line; ${answer(s)}`);
  assert.ok(s.stderr.includes(named), `stderr does not name ${named}; ${answer(s)}`);
  assert.ok(s.stderr.includes(cause), `stderr does not give the cause ${JSON.stringify(cause)}; ${answer(s)}`);
}

After(function () {
  const s = this[KEY];
  if (!s) return;
  for (const file of s.locked) fs.chmodSync(file, 0o700);
  fs.rmSync(s.base, { recursive: true, force: true });
});

AfterAll(function () {
  if (binaryDir) fs.rmSync(binaryDir, { recursive: true, force: true });
});

Given(P + 'a folder with the file {string} containing {string}', function (rel, content) {
  const file = path.join(state(this).folder, rel);
  fs.mkdirSync(path.dirname(file), { recursive: true });
  fs.writeFileSync(file, content + '\n');
});

Given(P + 'an empty folder', function () {
  state(this);
});

Given(P + 'the subfolder {string}', function (rel) {
  fs.mkdirSync(path.join(state(this).folder, rel), { recursive: true });
});

Given(P + '{string} in the folder has no read permission', function (rel) {
  const s = state(this);
  const target = path.join(s.folder, rel);
  fs.chmodSync(target, 0o000);
  s.locked.unshift(target);
  try {
    fs.closeSync(fs.openSync(target, 'r'));
  } catch (error) {
    assert.strictEqual(error.code, 'EACCES', `opening ${target} failed with ${error.code}`);
    return undefined;
  }
  this.log('Skipped: this user can read files and folders without read permission.');
  return 'skipped';
});

When(P + 'I run rules with the path {string} for the phase {string}', NO_TIMEOUT, function (given, phase) {
  run(this, given, phase, state(this).folder);
});

When(P + 'I run rules with the path of {string} in the folder for the phase {string}', NO_TIMEOUT, function (rel, phase) {
  const s = state(this);
  run(this, path.join(s.folder, rel), phase, s.base);
});

When(P + 'I run rules with the folder for the phase {string}', NO_TIMEOUT, function (phase) {
  const s = state(this);
  run(this, s.folder, phase, s.base);
});

When(P + 'I run rules with a symbolic link to the folder for the phase {string}', NO_TIMEOUT, function (phase) {
  const s = state(this);
  const link = path.join(s.base, 'link');
  fs.symlinkSync(s.folder, link);
  run(this, link, phase, s.base);
});

Then(P + 'it exits 2 with nothing on standard output and one line on standard error naming the given path and {string}', function (cause) {
  const s = state(this);
  assertRefused(s, s.given, cause);
});

Then(P + 'it exits 2 with nothing on standard output and one line on standard error naming {string} below the given path and {string}', function (rel, cause) {
  const s = state(this);
  assertRefused(s, path.join(s.given, rel), cause);
});

Then(P + 'it exits 0 with nothing on standard error and {int} bytes on standard output with the SHA-256 {string}', function (bytes, sha) {
  const s = state(this);
  assert.strictEqual(s.status, 0, answer(s));
  assert.strictEqual(s.stderr, '', answer(s));
  const got = { bytes: s.stdout.length, sha: crypto.createHash('sha256').update(s.stdout).digest('hex') };
  assert.deepStrictEqual(got, { bytes, sha }, `the output differs from the recorded output; ${answer(s)}`);
});

Then(P + 'the README paragraph with {string} also says {string}', function (first, second) {
  const paragraphs = fs.readFileSync('README.md', 'utf8').split(/\n\s*\n/).map((p) => p.replace(/\s+/g, ' '));
  assert.ok(paragraphs.some((p) => p.includes(first) && p.includes(second)), `no README.md paragraph says both ${JSON.stringify(first)} and ${JSON.stringify(second)}`);
});

Then(P + 'make check passes in the repository', NO_TIMEOUT, function () {
  const r = spawnSync('make', ['check'], { cwd: process.cwd(), encoding: 'utf8' });
  assert.ifError(r.error);
  assert.strictEqual(r.status, 0, `make check exit ${r.status}:\n${r.stdout}${r.stderr}`);
});
