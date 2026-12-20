'use strict';

const { Given, When, Then, After } = require('@cucumber/cucumber');
const assert = require('node:assert/strict');
const { spawnSync } = require('node:child_process');
const fs = require('node:fs');
const os = require('node:os');
const path = require('node:path');

const SLUG = 'ats-allows-local-networking-for-simulator-stub';
const P = SLUG + ': ';
const T = { timeout: -1 };
const IOS_REPO_KEY = SLUG + ':iosRepo';
const GO_REPO_KEY = SLUG + ':goRepo';
const RUNS_KEY = SLUG + ':runs';
let binary;

function builtBinary() {
  if (!binary) {
    const dir = fs.mkdtempSync(path.join(os.tmpdir(), 'canon-ix9-bin-'));
    binary = path.join(dir, 'kogen-canon');
    const r = spawnSync('go', ['build', '-o', binary, '.'], { encoding: 'utf8' });
    assert.equal(r.status, 0, `go build -o <tmp>/kogen-canon . failed (exit ${r.status}): ${r.stdout}${r.stderr}`);
  }
  return binary;
}

function readLines(file) {
  return fs.readFileSync(file, 'utf8').replace(/\n$/, '').split('\n');
}

function indexRows() {
  return fs.readFileSync('INDEX.tsv', 'utf8').split('\n').slice(1).filter(Boolean).map((r) => r.split('\t'));
}

function makeFixture(filename, content) {
  const dir = fs.mkdtempSync(path.join(os.tmpdir(), 'canon-ix9-repo-'));
  fs.writeFileSync(path.join(dir, filename), content);
  return dir;
}

After(T, function () {
  for (const key of [IOS_REPO_KEY, GO_REPO_KEY]) {
    const dir = this[key];
    if (typeof dir === 'string') {
      fs.rmSync(dir, { recursive: true, force: true });
    }
    delete this[key];
  }
  delete this[RUNS_KEY];
});

Given(P + 'an iOS fixture repository with {string} containing {string}', T, function (filename, marker) {
  this[IOS_REPO_KEY] = makeFixture(filename, `name: Demo\n${marker}\n  Demo:\n    type: application\n`);
});

Given(P + 'a Go fixture repository with only {string}', T, function (filename) {
  this[GO_REPO_KEY] = makeFixture(filename, 'module example.com/demo\n\ngo 1.22\n');
});

When(
  P + 'I run the built kogen-canon rules command on both repositories for phases {string} and {string}',
  T,
  function (p1, p2) {
    const iosRepo = this[IOS_REPO_KEY];
    const goRepo = this[GO_REPO_KEY];
    assert.ok(typeof iosRepo === 'string' && typeof goRepo === 'string', 'expected both iOS and Go fixture repositories');
    const runs = { ios: {}, go: {} };
    for (const [label, dir] of [
      ['ios', iosRepo],
      ['go', goRepo],
    ]) {
      for (const phase of [p1, p2]) {
        const r = spawnSync(builtBinary(), ['rules', dir, '--phase', phase], { encoding: 'utf8' });
        runs[label][phase] = { status: r.status, stdout: r.stdout || '', stderr: r.stderr || '' };
      }
    }
    this[RUNS_KEY] = runs;
  }
);

Then(
  P + '{string} defines rule {string} after {string} requiring local networking ATS exception',
  T,
  function (file, id, afterId) {
    const lines = readLines(file);
    const afterIdx = lines.findIndex((l) => l.startsWith(`- ${afterId}. `));
    const idx = lines.findIndex((l) => l.startsWith(`- ${id}. `));
    assert.notEqual(afterIdx, -1, `${file} has no rule line starting with "- ${afterId}. "`);
    assert.notEqual(idx, -1, `${file} has no rule line starting with "- ${id}. "`);
    assert.ok(idx > afterIdx, `${id} in ${file} (line ${idx + 1}) must appear after ${afterId} (line ${afterIdx + 1})`);
    const line = lines[idx];
    for (const token of [
      'NSAppTransportSecurity',
      'NSAllowsLocalNetworking: YES',
      'NSAllowsArbitraryLoads',
      'project.yml',
      'info.properties',
    ]) {
      assert.ok(line.includes(token), `${id} in ${file} must contain ${JSON.stringify(token)}: ${line}`);
    }
    assert.match(
      line,
      /(local\s+addresses?\s+only|only\s+local\s+addresses?)/i,
      `${id} in ${file} must state that NSAllowsLocalNetworking allows local addresses only: ${line}`
    );
    assert.match(
      line,
      /(never|do not|don't|must not)[^\n]*NSAllowsArbitraryLoads|NSAllowsArbitraryLoads[^\n]*(never|not\s+used|forbidden)/i,
      `${id} in ${file} must forbid NSAllowsArbitraryLoads: ${line}`
    );
  }
);

Then(P + '{string} keeps its eight existing lines word for word:', T, function (file, expectedText) {
  const actual = readLines(file);
  const expected = expectedText.split('\n');
  for (const line of expected) {
    assert.ok(actual.includes(line), `${file} is missing existing line word for word: ${line}`);
  }
});

Then(
  P + 'the iOS repository in phase {string} exits 0 and prints an {string} rule line containing {string}',
  T,
  function (phase, id, token) {
    const run = this[RUNS_KEY] && this[RUNS_KEY].ios && this[RUNS_KEY].ios[phase];
    assert.ok(run, `iOS repository phase ${phase} was not run`);
    assert.equal(run.status, 0, `iOS phase ${phase} exit ${run.status}: stderr=${run.stderr}`);
    assert.equal(run.stderr, '', `iOS phase ${phase} unexpected stderr: ${run.stderr}`);
    const line = run.stdout.split('\n').find((l) => l.startsWith(`${id}. `));
    assert.ok(line, `iOS phase ${phase} printed no line starting with "${id}. "; stdout:\n${run.stdout}`);
    assert.ok(line.includes(token), `iOS phase ${phase} ${id} line missing ${JSON.stringify(token)}: ${line}`);
  }
);

Then(
  P + 'the iOS repository in phase {string} exits 0 and prints a {string} line containing {string}',
  T,
  function (phase, prefix, token) {
    const run = this[RUNS_KEY] && this[RUNS_KEY].ios && this[RUNS_KEY].ios[phase];
    assert.ok(run, `iOS repository phase ${phase} was not run`);
    assert.equal(run.status, 0, `iOS phase ${phase} exit ${run.status}: stderr=${run.stderr}`);
    assert.equal(run.stderr, '', `iOS phase ${phase} unexpected stderr: ${run.stderr}`);
    const line = run.stdout.split('\n').find((l) => l.startsWith(prefix));
    assert.ok(line, `iOS phase ${phase} printed no line starting with ${JSON.stringify(prefix)}; stdout:\n${run.stdout}`);
    assert.ok(line.includes(token), `iOS phase ${phase} line missing ${JSON.stringify(token)}: ${line}`);
  }
);

Then(
  P + 'the Go repository in phases {string} and {string} exits 0 and prints neither {string} nor {string}',
  T,
  function (p1, p2, a, b) {
    for (const phase of [p1, p2]) {
      const run = this[RUNS_KEY] && this[RUNS_KEY].go && this[RUNS_KEY].go[phase];
      assert.ok(run, `Go repository phase ${phase} was not run`);
      assert.equal(run.status, 0, `Go phase ${phase} exit ${run.status}: stderr=${run.stderr}`);
      assert.equal(run.stderr, '', `Go phase ${phase} unexpected stderr: ${run.stderr}`);
      assert.ok(!run.stdout.includes(a), `Go phase ${phase} unexpectedly printed ${JSON.stringify(a)}`);
      assert.ok(!run.stdout.includes(b), `Go phase ${phase} unexpectedly printed ${JSON.stringify(b)}`);
    }
    assert.ok(
      this[RUNS_KEY].go[p1].stdout.split('\n').some((l) => /^GT\d+\./.test(l)),
      'Go phase build should still print Go rules'
    );
  }
);

Then(
  P + 'the INDEX.tsv row of {string} has the exact file byte count and keeps stack {string}, globs {string}, keywords {string} and kind {string}',
  T,
  function (file, stack, globs, keywords, kind) {
    const rows = indexRows().filter((r) => r[0] === file);
    assert.equal(rows.length, 1, `INDEX.tsv has ${rows.length} rows for ${file}`);
    const row = rows[0];
    assert.equal(row[1], stack, `${file} stack changed`);
    assert.equal(row[2], globs, `${file} globs changed`);
    assert.equal(row[3], keywords, `${file} keywords changed`);
    assert.equal(row[5], kind, `${file} kind changed`);
    const size = String(fs.statSync(file).size);
    assert.equal(row[4], size, `INDEX.tsv bytes for ${file} is ${row[4]}, want ${size}`);
  }
);

Then(P + '{string} has a table row for {string} and keeps rows for {string}', T, function (file, newId, keptList) {
  const lines = readLines(file);
  const newRow = lines.find((l) => new RegExp(`^\\|\\s*${newId}\\s*\\|\\s*\\S.*\\|$`).test(l));
  assert.ok(newRow, `${file} has no table row for ${newId}`);
  for (const id of keptList.split(',').map((s) => s.trim())) {
    const keptRow = lines.find((l) => new RegExp(`^\\|\\s*${id}\\s*\\|\\s*\\S.*\\|$`).test(l));
    assert.ok(keptRow, `${file} lost table row for ${id}`);
  }
});
