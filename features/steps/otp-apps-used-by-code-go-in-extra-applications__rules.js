'use strict';

const { Given, When, Then, After } = require('@cucumber/cucumber');
const assert = require('node:assert/strict');
const { spawnSync } = require('node:child_process');
const fs = require('node:fs');
const os = require('node:os');
const path = require('node:path');

const P = 'otp-apps-used-by-code-go-in-extra-applications: ';
const T = { timeout: -1 };
const REPOS_KEY = 'otp-apps-used-by-code-go-in-extra-applications:repos';
const RUNS_KEY = 'otp-apps-used-by-code-go-in-extra-applications:runs';
let binary;

function builtBinary() {
  if (!binary) {
    const dir = fs.mkdtempSync(path.join(os.tmpdir(), 'canon-eo7-bin-'));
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
  const dir = fs.mkdtempSync(path.join(os.tmpdir(), 'canon-eo7-repo-'));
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

Then(P + '{string} defines rule {string} after {string} requiring used OTP apps in extra_applications', T, function (file, id, afterId) {
  const lines = readLines(file);
  const afterIdx = lines.findIndex((l) => l.startsWith(`- ${afterId}. `));
  const idx = lines.findIndex((l) => l.startsWith(`- ${id}. `));
  assert.notEqual(afterIdx, -1, `${file} has no rule line starting with "- ${afterId}. "`);
  assert.notEqual(idx, -1, `${file} has no rule line starting with "- ${id}. "`);
  assert.ok(idx > afterIdx, `${id} in ${file} (line ${idx + 1}) must appear after ${afterId} (line ${afterIdx + 1})`);
  const line = lines[idx];
  assert.ok(line.includes('extra_applications'), `${id} in ${file} must contain extra_applications: ${line}`);
  assert.ok(line.includes(':inets'), `${id} in ${file} must contain :inets: ${line}`);
  assert.ok(line.includes(':ssl'), `${id} in ${file} must contain :ssl: ${line}`);
  assert.ok(line.includes('module :http_util is not available'), `${id} in ${file} must contain "module :http_util is not available": ${line}`);
  assert.ok(line.includes('mix.exs'), `${id} in ${file} must mention mix.exs: ${line}`);
  assert.ok(line.includes(':httpc'), `${id} in ${file} must mention :httpc: ${line}`);
  assert.match(line, /HTTPS/i, `${id} in ${file} must mention HTTPS: ${line}`);
  assert.match(line, /same\s+change/i, `${id} in ${file} must state to add the application in the same change: ${line}`);
  assert.match(line, /not\s+a\s+new\s+dependency/i, `${id} in ${file} must state that this is not a new dependency: ${line}`);
  assert.ok(line.includes('Application.ensure_all_started'), `${id} in ${file} must state that Application.ensure_all_started does not replace the entry: ${line}`);
});

Then(P + '{string} keeps its six existing lines word for word:', T, function (file, expectedText) {
  const actual = readLines(file);
  const expected = expectedText.split('\n');
  for (const line of expected) {
    assert.ok(actual.includes(line), `${file} is missing existing line word for word: ${line}`);
  }
});

Then(P + 'the {string} repository in phase {string} exits 0 and prints an {string} rule line containing {string}', T, function (repoName, phase, id, token) {
  const runs = this[RUNS_KEY];
  const run = runs && runs[repoName] && runs[repoName][phase];
  assert.ok(run, `${repoName} phase ${phase} was not run`);
  assert.equal(run.status, 0, `${repoName} phase ${phase} exit ${run.status}: stderr=${run.stderr}`);
  assert.equal(run.stderr, '', `${repoName} phase ${phase} unexpected stderr: ${run.stderr}`);
  const line = run.stdout.split('\n').find((l) => l.startsWith(`${id}. `));
  assert.ok(line, `${repoName} phase ${phase} printed no line starting with "${id}. "; stdout:\n${run.stdout}`);
  assert.ok(line.includes(token), `${repoName} phase ${phase} ${id} line missing ${token}: ${line}`);
});

Then(P + 'the {string} repository in phase {string} exits 0 and prints a {string} line containing {string}', T, function (repoName, phase, prefix, token) {
  const runs = this[RUNS_KEY];
  const run = runs && runs[repoName] && runs[repoName][phase];
  assert.ok(run, `${repoName} phase ${phase} was not run`);
  assert.equal(run.status, 0, `${repoName} phase ${phase} exit ${run.status}: stderr=${run.stderr}`);
  assert.equal(run.stderr, '', `${repoName} phase ${phase} unexpected stderr: ${run.stderr}`);
  const line = run.stdout.split('\n').find((l) => l.startsWith(prefix));
  assert.ok(line, `${repoName} phase ${phase} printed no line starting with ${JSON.stringify(prefix)}; stdout:\n${run.stdout}`);
  assert.ok(line.includes(token), `${repoName} phase ${phase} line starting with ${JSON.stringify(prefix)} missing ${token}: ${line}`);
});

Then(P + 'the {string} repository in phase {string} prints no line starting with {string}', T, function (repoName, phase, prefix) {
  const runs = this[RUNS_KEY];
  const run = runs && runs[repoName] && runs[repoName][phase];
  assert.ok(run, `${repoName} phase ${phase} was not run`);
  const hits = run.stdout.split('\n').filter((l) => l.startsWith(prefix));
  assert.deepEqual(hits, [], `${repoName} phase ${phase} printed unexpected lines starting with ${JSON.stringify(prefix)}`);
});

Then(P + 'the {string} repository in phases {string} and {string} exits 0 and prints neither {string} nor {string}', T, function (repoName, p1, p2, a, b) {
  const runs = this[RUNS_KEY];
  for (const phase of [p1, p2]) {
    const run = runs && runs[repoName] && runs[repoName][phase];
    assert.ok(run, `${repoName} phase ${phase} was not run`);
    assert.equal(run.status, 0, `${repoName} phase ${phase} exit ${run.status}: stderr=${run.stderr}`);
    assert.equal(run.stderr, '', `${repoName} phase ${phase} unexpected stderr: ${run.stderr}`);
    assert.ok(!run.stdout.includes(a), `${repoName} phase ${phase} unexpectedly printed ${a}:\n${run.stdout}`);
    assert.ok(!run.stdout.includes(b), `${repoName} phase ${phase} unexpectedly printed ${b}:\n${run.stdout}`);
  }
});

Then(P + 'the INDEX.tsv row of {string} has the exact file byte count, keeps stack {string}, globs {string} and kind {string}, and includes keywords {string}', T, function (file, stack, globs, kind, expectedKeywords) {
  const rows = indexRows().filter((r) => r[0] === file);
  assert.equal(rows.length, 1, `INDEX.tsv has ${rows.length} rows for ${file}`);
  const row = rows[0];
  assert.equal(row[1], stack, `${file} stack changed`);
  assert.equal(row[2], globs, `${file} globs changed`);
  assert.equal(row[5], kind, `${file} kind changed`);
  const size = String(fs.statSync(file).size);
  assert.equal(row[4], size, `INDEX.tsv bytes for ${file} is ${row[4]}, want ${size}`);
  const actualKeywords = row[3].split(',').map((k) => k.trim()).filter(Boolean);
  for (const kw of expectedKeywords.split(',').map((k) => k.trim()).filter(Boolean)) {
    assert.ok(actualKeywords.includes(kw), `INDEX.tsv keywords for ${file} missing ${kw}: ${row[3]}`);
  }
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
