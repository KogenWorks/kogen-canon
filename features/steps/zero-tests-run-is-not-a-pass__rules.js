'use strict';

const { Given, When, Then, After } = require('@cucumber/cucumber');
const assert = require('node:assert/strict');
const { spawnSync } = require('node:child_process');
const fs = require('node:fs');
const os = require('node:os');
const path = require('node:path');

const P = 'zero-tests-run-is-not-a-pass: ';
const T = { timeout: -1 };
let binary;

function builtBinary() {
  if (!binary) {
    const dir = fs.mkdtempSync(path.join(os.tmpdir(), 'canon-at10-bin-'));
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

function makeFixture(name) {
  const dir = fs.mkdtempSync(path.join(os.tmpdir(), 'canon-at10-repo-'));
  const content = name === 'go.mod'
    ? 'module example.com/fixture\n\ngo 1.22\n'
    : 'defmodule Fixture.MixProject do\n  def project, do: [app: :fixture, version: "0.1.0"]\nend\n';
  fs.writeFileSync(path.join(dir, name), content);
  return { name, dir };
}

After(T, function () {
  for (const repo of this.repos || []) {
    fs.rmSync(repo.dir, { recursive: true, force: true });
  }
});

Given(P + 'a fixture repository with {string}', T, function (name) {
  this.repos = [makeFixture(name)];
});

Given(P + 'a second fixture repository with {string}', T, function (name) {
  this.repos = this.repos || [];
  this.repos.push(makeFixture(name));
});

When(P + 'I run kogen-canon rules on both repositories with phases {string} and {string}', T, function (p1, p2) {
  assert.ok(this.repos && this.repos.length === 2, 'expected two fixture repositories');
  this.runs = {};
  for (const repo of this.repos) {
    this.runs[repo.name] = {};
    for (const phase of [p1, p2]) {
      const r = spawnSync(builtBinary(), ['rules', repo.dir, '--phase', phase], { encoding: 'utf8' });
      this.runs[repo.name][phase] = { status: r.status, stdout: r.stdout || '', stderr: r.stderr || '' };
    }
  }
});

Then(P + '{string} defines rule {string} requiring executed tests above zero and naming zero-test outputs', T, function (file, id) {
  const lines = readLines(file);
  const line = lines.find((l) => l.startsWith(`- ${id}. `));
  assert.ok(line, `${file} has no rule line starting with "- ${id}. "`);
  for (const token of ['NO TESTS RAN', 'no test files', 'Executed 0 tests']) {
    assert.ok(line.includes(token), `${id} in ${file} must mention ${token}: ${line}`);
  }
  assert.match(line, /Rails/i, `${id} in ${file} must mention Rails: ${line}`);
  assert.match(line, /0 tests/i, `${id} in ${file} must mention 0 tests: ${line}`);
  assert.match(line, /(zero|0)\s+(executed\s+)?tests/i, `${id} in ${file} must refer to zero executed tests: ${line}`);
  assert.match(line, /(not a pass|does not pass|not passing)/i, `${id} in ${file} must state that zero executed tests is not a pass: ${line}`);
  assert.match(line, /exit code/i, `${id} in ${file} must mention exit code: ${line}`);
  assert.match(line, /(alone|not enough|insufficient)/i, `${id} in ${file} must say exit code alone is not enough: ${line}`);
  assert.match(line, /parse/i, `${id} in ${file} must require parsing the test command summary: ${line}`);
  assert.match(line, /summary/i, `${id} in ${file} must mention the test command summary: ${line}`);
  assert.match(line, /(executed|count)/i, `${id} in ${file} must mention the executed count: ${line}`);
  assert.match(line, /(above zero|>\s*0|greater than (0|zero)|at least (1|one)|fail\b.*\b(0|zero))/i, `${id} in ${file} must require executed count above zero or failing on 0: ${line}`);
  assert.match(line, /real test/i, `${id} in ${file} must mention adding a real test: ${line}`);
});

Then(P + '{string} keeps its six existing lines word for word:', T, function (file, expectedText) {
  const actual = readLines(file);
  const expected = expectedText.split('\n');
  for (const line of expected) {
    assert.ok(actual.includes(line), `${file} is missing existing line word for word: ${line}`);
  }
});

Then(P + 'both repositories in phase {string} exit 0 and print an {string} rule line containing {string}, {string} and {string}', T, function (phase, id, a, b, c) {
  assert.ok(this.repos && this.repos.length === 2, 'expected two fixture repositories');
  for (const repo of this.repos) {
    const run = this.runs && this.runs[repo.name] && this.runs[repo.name][phase];
    assert.ok(run, `${repo.name} phase ${phase} was not run`);
    assert.equal(run.status, 0, `${repo.name} phase ${phase} exit ${run.status}: stderr=${run.stderr}`);
    assert.equal(run.stderr, '', `${repo.name} phase ${phase} unexpected stderr: ${run.stderr}`);
    const line = run.stdout.split('\n').find((l) => l.startsWith(`${id}. `));
    assert.ok(line, `${repo.name} phase ${phase} printed no line starting with "${id}. "; stdout:\n${run.stdout}`);
    for (const token of [a, b, c]) {
      assert.ok(line.includes(token), `${repo.name} phase ${phase} ${id} line missing ${token}: ${line}`);
    }
  }
});

Then(P + 'both repositories in phase {string} exit 0 and print a {string} line containing {string}, {string} and {string}', T, function (phase, prefix, a, b, c) {
  assert.ok(this.repos && this.repos.length === 2, 'expected two fixture repositories');
  for (const repo of this.repos) {
    const run = this.runs && this.runs[repo.name] && this.runs[repo.name][phase];
    assert.ok(run, `${repo.name} phase ${phase} was not run`);
    assert.equal(run.status, 0, `${repo.name} phase ${phase} exit ${run.status}: stderr=${run.stderr}`);
    assert.equal(run.stderr, '', `${repo.name} phase ${phase} unexpected stderr: ${run.stderr}`);
    const line = run.stdout.split('\n').find((l) => l.startsWith(prefix));
    assert.ok(line, `${repo.name} phase ${phase} printed no line starting with ${JSON.stringify(prefix)}; stdout:\n${run.stdout}`);
    for (const token of [a, b, c]) {
      assert.ok(line.includes(token), `${repo.name} phase ${phase} line starting with ${JSON.stringify(prefix)} missing ${token}: ${line}`);
    }
  }
});

Then(P + 'both repositories in phase {string} print no line starting with {string}', T, function (phase, prefix) {
  assert.ok(this.repos && this.repos.length === 2, 'expected two fixture repositories');
  for (const repo of this.repos) {
    const run = this.runs && this.runs[repo.name] && this.runs[repo.name][phase];
    assert.ok(run, `${repo.name} phase ${phase} was not run`);
    const hits = run.stdout.split('\n').filter((l) => l.startsWith(prefix));
    assert.deepEqual(hits, [], `${repo.name} phase ${phase} printed unexpected lines starting with ${JSON.stringify(prefix)}`);
  }
});

Then(P + 'the INDEX.tsv row of {string} has the exact file byte count and keeps stack {string}, globs {string}, keywords {string} and kind {string}', T, function (file, stack, globs, keywords, kind) {
  const rows = indexRows().filter((r) => r[0] === file);
  assert.equal(rows.length, 1, `INDEX.tsv has ${rows.length} rows for ${file}`);
  const row = rows[0];
  assert.equal(row[1], stack, `${file} stack changed`);
  assert.equal(row[2], globs, `${file} globs changed`);
  assert.equal(row[3], keywords, `${file} keywords changed`);
  assert.equal(row[5], kind, `${file} kind changed`);
  const size = String(fs.statSync(file).size);
  assert.equal(row[4], size, `INDEX.tsv bytes for ${file} is ${row[4]}, want ${size}`);
});

Then(P + '{string} has a table row for {string} and keeps rows for {string}', T, function (file, newId, keptList) {
  const lines = readLines(file);
  const newRow = lines.find((l) => new RegExp(`^\\|\\s*${newId}\\s*\\|\\s*\\S.*\\|$`).test(l));
  assert.ok(newRow, `${file} has no table row for ${newId}`);
  for (const id of keptList.split(',').map((s) => s.trim())) {
    const keptRow = lines.find((l) => new RegExp(`^\\|\\s*${id}\\s*\\|\\s*\\S.*\\|$`).test(l));
    assert.ok(keptRow, `${file} lost table row for ${id}`);
  }
});
