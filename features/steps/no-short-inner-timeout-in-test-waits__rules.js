'use strict';

const { Given, When, Then, After } = require('@cucumber/cucumber');
const assert = require('node:assert/strict');
const { spawnSync } = require('node:child_process');
const fs = require('node:fs');
const os = require('node:os');
const path = require('node:path');

const P = 'no-short-inner-timeout-in-test-waits: ';
const T = { timeout: -1 };
let binary;

function builtBinary() {
  if (!binary) {
    const dir = fs.mkdtempSync(path.join(os.tmpdir(), 'canon-ex5-bin-'));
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

After(T, function () {
  if (this.repoDir) {
    fs.rmSync(this.repoDir, { recursive: true, force: true });
  }
});

Given(P + 'a fixture repository with {string}', T, function (name) {
  const dir = fs.mkdtempSync(path.join(os.tmpdir(), 'canon-ex5-repo-'));
  const content = 'defmodule Fixture.MixProject do\n  def project, do: [app: :fixture, version: "0.1.0"]\nend\n';
  fs.writeFileSync(path.join(dir, name), content);
  this.repoDir = dir;
});

When(P + 'I run kogen-canon rules on the repository with phases {string} and {string}', T, function (p1, p2) {
  assert.ok(this.repoDir, 'expected a fixture repository');
  this.runs = {};
  for (const phase of [p1, p2]) {
    const r = spawnSync(builtBinary(), ['rules', this.repoDir, '--phase', phase], { encoding: 'utf8' });
    this.runs[phase] = { status: r.status, stdout: r.stdout || '', stderr: r.stderr || '' };
  }
});

Then(P + '{string} defines rule {string} forbidding short inner timeouts on state-read waits and preserving bounded race-test barriers', T, function (file, id) {
  const lines = readLines(file);
  const line = lines.find((l) => l.startsWith(`- ${id}. `));
  assert.ok(line, `${file} has no rule line starting with "- ${id}. "`);
  assert.ok(line.includes(':sys.get_state(pid, :infinity)'), `${id} in ${file} must contain :sys.get_state(pid, :infinity): ${line}`);
  assert.ok(line.includes(':sys.get_state(pid)'), `${id} in ${file} must mention :sys.get_state(pid): ${line}`);
  assert.match(line, /ExUnit/i, `${id} in ${file} must name the ExUnit test timeout: ${line}`);
  assert.match(line, /timeout/i, `${id} in ${file} must mention the ExUnit test timeout: ${line}`);
  assert.match(line, /guard/i, `${id} in ${file} must state that the ExUnit test timeout is the guard: ${line}`);
  assert.match(line, /hang/i, `${id} in ${file} must mention a hang: ${line}`);
  assert.match(line, /inner/i, `${id} in ${file} must refer to inner limits: ${line}`);
  assert.match(line, /remove/i, `${id} in ${file} must say inner limits are removed: ${line}`);
  assert.match(line, /(never|not|don't|do not)\s+raise/i, `${id} in ${file} must say inner limits are never raised: ${line}`);
  assert.match(line, /(process state|state|looks?\s+something\s+up|lookup)/i, `${id} in ${file} must describe waits that read process state or look something up: ${line}`);
  assert.match(line, /barrier/i, `${id} in ${file} must mention bounded barrier waits of race tests: ${line}`);
  assert.match(line, /race/i, `${id} in ${file} must mention race tests: ${line}`);
  assert.ok(line.includes('recipes/ecto/isolate-sandbox-owners.md'), `${id} in ${file} must reference recipes/ecto/isolate-sandbox-owners.md: ${line}`);
});

Then(P + '{string} keeps its four existing lines word for word:', T, function (file, expectedText) {
  const actual = readLines(file);
  const expected = expectedText.split('\n');
  for (const line of expected) {
    assert.ok(actual.includes(line), `${file} is missing existing line word for word: ${line}`);
  }
});

Then(P + 'phase {string} exits 0 and prints an {string} rule line containing {string}', T, function (phase, id, token) {
  const run = this.runs && this.runs[phase];
  assert.ok(run, `phase ${phase} was not run`);
  assert.equal(run.status, 0, `phase ${phase} exit ${run.status}: stderr=${run.stderr}`);
  assert.equal(run.stderr, '', `phase ${phase} unexpected stderr: ${run.stderr}`);
  const line = run.stdout.split('\n').find((l) => l.startsWith(`${id}. `));
  assert.ok(line, `phase ${phase} printed no line starting with "${id}. "; stdout:\n${run.stdout}`);
  assert.ok(line.includes(token), `phase ${phase} ${id} line missing ${token}: ${line}`);
});

Then(P + 'phase {string} exits 0 and prints a {string} line containing {string}', T, function (phase, prefix, token) {
  const run = this.runs && this.runs[phase];
  assert.ok(run, `phase ${phase} was not run`);
  assert.equal(run.status, 0, `phase ${phase} exit ${run.status}: stderr=${run.stderr}`);
  assert.equal(run.stderr, '', `phase ${phase} unexpected stderr: ${run.stderr}`);
  const line = run.stdout.split('\n').find((l) => l.startsWith(prefix));
  assert.ok(line, `phase ${phase} printed no line starting with ${JSON.stringify(prefix)}; stdout:\n${run.stdout}`);
  assert.ok(line.includes(token), `phase ${phase} line starting with ${JSON.stringify(prefix)} missing ${token}: ${line}`);
});

Then(P + 'phase {string} prints no line starting with {string}', T, function (phase, prefix) {
  const run = this.runs && this.runs[phase];
  assert.ok(run, `phase ${phase} was not run`);
  const hits = run.stdout.split('\n').filter((l) => l.startsWith(prefix));
  assert.deepEqual(hits, [], `phase ${phase} printed unexpected lines starting with ${JSON.stringify(prefix)}`);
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
