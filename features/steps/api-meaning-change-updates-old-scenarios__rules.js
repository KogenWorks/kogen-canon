'use strict';

const { Given, When, Then, After } = require('@cucumber/cucumber');
const assert = require('node:assert/strict');
const { spawnSync } = require('node:child_process');
const fs = require('node:fs');
const os = require('node:os');
const path = require('node:path');

const P = 'api-meaning-change-updates-old-scenarios: ';
const T = { timeout: -1 };
const REPOS_KEY = 'api-meaning-change-updates-old-scenarios:repos';
const RUNS_KEY = 'api-meaning-change-updates-old-scenarios:runs';
let binary;

function builtBinary() {
  if (!binary) {
    const dir = fs.mkdtempSync(path.join(os.tmpdir(), 'canon-ac8-bin-'));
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
  const dir = fs.mkdtempSync(path.join(os.tmpdir(), 'canon-ac8-repo-'));
  const content = name === 'go.mod'
    ? 'module example.com/fixture\n\ngo 1.22\n'
    : 'defmodule Fixture.MixProject do\n  def project, do: [app: :fixture, version: "0.1.0"]\nend\n';
  fs.writeFileSync(path.join(dir, name), content);
  return { name, dir };
}

After(T, function () {
  const repos = this[REPOS_KEY];
  if (Array.isArray(repos)) {
    for (const repo of repos) {
      if (repo && typeof repo.dir === 'string') {
        fs.rmSync(repo.dir, { recursive: true, force: true });
      }
    }
  }
  delete this[REPOS_KEY];
  delete this[RUNS_KEY];
});

Given(P + 'a fixture repository with {string}', T, function (name) {
  this[REPOS_KEY] = [makeFixture(name)];
});

Given(P + 'a second fixture repository with {string}', T, function (name) {
  if (!Array.isArray(this[REPOS_KEY])) {
    this[REPOS_KEY] = [];
  }
  this[REPOS_KEY].push(makeFixture(name));
});

When(P + 'I run kogen-canon rules on both repositories with phases {string} and {string}', T, function (p1, p2) {
  const repos = this[REPOS_KEY];
  assert.ok(Array.isArray(repos) && repos.length === 2, 'expected two fixture repositories');
  const runs = {};
  for (const repo of repos) {
    runs[repo.name] = {};
    for (const phase of [p1, p2]) {
      const r = spawnSync(builtBinary(), ['rules', repo.dir, '--phase', phase], { encoding: 'utf8' });
      runs[repo.name][phase] = { status: r.status, stdout: r.stdout || '', stderr: r.stderr || '' };
    }
  }
  this[RUNS_KEY] = runs;
});

Then(P + '{string} defines rule {string} after {string} requiring searching and updating scenarios and tests on new meanings', T, function (file, id, afterId) {
  const lines = readLines(file);
  const afterIdx = lines.findIndex((l) => l.startsWith(`- ${afterId}. `));
  const idx = lines.findIndex((l) => l.startsWith(`- ${id}. `));
  assert.notEqual(afterIdx, -1, `${file} has no rule line starting with "- ${afterId}. "`);
  assert.notEqual(idx, -1, `${file} has no rule line starting with "- ${id}. "`);
  assert.ok(idx > afterIdx, `${id} in ${file} (line ${idx + 1}) must appear after ${afterId} (line ${afterIdx + 1})`);
  const line = lines[idx];
  for (const token of ['new meaning', 'change id']) {
    assert.ok(line.includes(token), `${id} in ${file} must mention ${token}: ${line}`);
  }
  assert.match(line, /grep/i, `${id} in ${file} must name grep for the search: ${line}`);
  assert.match(line, /scenario/i, `${id} in ${file} must mention acceptance scenarios: ${line}`);
  assert.match(line, /test/i, `${id} in ${file} must mention tests: ${line}`);
  assert.match(line, /same change/i, `${id} in ${file} must require changing broken uses in the same change: ${line}`);
  assert.match(line, /(header|field|status)/i, `${id} in ${file} must mention header, field or status code: ${line}`);
});

Then(P + '{string} keeps its four existing lines word for word:', T, function (file, expectedText) {
  const actual = readLines(file);
  const expected = expectedText.split('\n');
  for (const line of expected) {
    assert.ok(actual.includes(line), `${file} is missing existing line word for word: ${line}`);
  }
});

Then(P + 'both repositories in phase {string} exit 0 and print an {string} rule line containing {string} and {string}', T, function (phase, id, a, b) {
  const repos = this[REPOS_KEY];
  const runs = this[RUNS_KEY];
  assert.ok(Array.isArray(repos) && repos.length === 2, 'expected two fixture repositories');
  for (const repo of repos) {
    const run = runs && runs[repo.name] && runs[repo.name][phase];
    assert.ok(run, `${repo.name} phase ${phase} was not run`);
    assert.equal(run.status, 0, `${repo.name} phase ${phase} exit ${run.status}: stderr=${run.stderr}`);
    assert.equal(run.stderr, '', `${repo.name} phase ${phase} unexpected stderr: ${run.stderr}`);
    const line = run.stdout.split('\n').find((l) => l.startsWith(`${id}. `));
    assert.ok(line, `${repo.name} phase ${phase} printed no line starting with "${id}. "; stdout:\n${run.stdout}`);
    for (const token of [a, b]) {
      assert.ok(line.includes(token), `${repo.name} phase ${phase} ${id} line missing ${token}: ${line}`);
    }
  }
});

Then(P + 'both repositories in phase {string} exit 0 and print a {string} line containing {string} and {string}', T, function (phase, prefix, a, b) {
  const repos = this[REPOS_KEY];
  const runs = this[RUNS_KEY];
  assert.ok(Array.isArray(repos) && repos.length === 2, 'expected two fixture repositories');
  for (const repo of repos) {
    const run = runs && runs[repo.name] && runs[repo.name][phase];
    assert.ok(run, `${repo.name} phase ${phase} was not run`);
    assert.equal(run.status, 0, `${repo.name} phase ${phase} exit ${run.status}: stderr=${run.stderr}`);
    assert.equal(run.stderr, '', `${repo.name} phase ${phase} unexpected stderr: ${run.stderr}`);
    const line = run.stdout.split('\n').find((l) => l.startsWith(prefix));
    assert.ok(line, `${repo.name} phase ${phase} printed no line starting with ${JSON.stringify(prefix)}; stdout:\n${run.stdout}`);
    for (const token of [a, b]) {
      assert.ok(line.includes(token), `${repo.name} phase ${phase} line starting with ${JSON.stringify(prefix)} missing ${token}: ${line}`);
    }
  }
});

Then(P + 'both repositories in phase {string} print no line starting with {string}', T, function (phase, prefix) {
  const repos = this[REPOS_KEY];
  const runs = this[RUNS_KEY];
  assert.ok(Array.isArray(repos) && repos.length === 2, 'expected two fixture repositories');
  for (const repo of repos) {
    const run = runs && runs[repo.name] && runs[repo.name][phase];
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
