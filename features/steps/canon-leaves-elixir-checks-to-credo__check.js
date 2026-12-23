'use strict';

const { After, Given, When, Then } = require('@cucumber/cucumber');
const assert = require('node:assert/strict');
const fs = require('node:fs');
const os = require('node:os');
const path = require('node:path');
const { spawnSync } = require('node:child_process');

const P = 'canon-leaves-elixir-checks-to-credo: ';
const BUILD_TIMEOUT = { timeout: 110000 };

let binary;

function builtBinary() {
  if (!binary) {
    const dir = fs.mkdtempSync(path.join(os.tmpdir(), 'canon-credo-bin-'));
    const out = path.join(dir, 'kogen-canon');
    const r = spawnSync('go', ['build', '-o', out, '.'], { encoding: 'utf8', timeout: 100000 });
    assert.equal(r.status, 0, `go build -o <tmp>/kogen-canon . failed (exit ${r.status}): ${r.stdout}${r.stderr}`);
    binary = out;
  }
  return binary;
}

function run(world, args) {
  const r = spawnSync(builtBinary(), args, { encoding: 'utf8', timeout: 20000 });
  world.result = { status: r.status, stdout: r.stdout || '', stderr: r.stderr || '' };
}

function report(world) {
  const { status, stdout, stderr } = world.result;
  return `\nexit ${status}\nstdout:\n${stdout}\nstderr:\n${stderr}`;
}

function lines(text) {
  return text.split('\n').filter((l) => l !== '');
}

function rows(file) {
  return lines(fs.readFileSync(file, 'utf8')).slice(1).map((l) => l.split('\t'));
}

After(function () {
  if (this.folder) fs.rmSync(this.folder, { recursive: true, force: true });
});

Given(P + 'the folder has the file {string} containing:', function (name, text) {
  if (!this.folder) this.folder = fs.mkdtempSync(path.join(os.tmpdir(), 'canon-credo-folder-'));
  const file = path.join(this.folder, name);
  fs.mkdirSync(path.dirname(file), { recursive: true });
  fs.writeFileSync(file, text + '\n');
});

When(P + 'I run kogen-canon check on the folder', BUILD_TIMEOUT, function () {
  run(this, ['check', this.folder]);
});

When(P + 'I run kogen-canon rules on the folder with --phase build', BUILD_TIMEOUT, function () {
  run(this, ['rules', this.folder, '--phase', 'build']);
});

When(P + 'I run kogen-canon rules for the file name {string}', BUILD_TIMEOUT, function (name) {
  run(this, ['rules', name]);
});

Then(P + 'the command prints nothing and exits {int}', function (status) {
  assert.deepEqual(this.result, { status, stdout: '', stderr: '' }, report(this));
});

Then(P + 'the command exits {int} and prints exactly:', function (status, text) {
  assert.deepEqual(this.result, { status, stdout: text + '\n', stderr: '' }, report(this));
});

Then(P + 'the answer has a line starting with {string}', function (prefix) {
  assert.equal(this.result.status, 0, report(this));
  assert.ok(lines(this.result.stdout).some((l) => l.startsWith(prefix)), `no line starts with ${prefix}${report(this)}`);
});

Then(P + 'the answer has no line starting with Check:', function () {
  assert.deepEqual(lines(this.result.stdout).filter((l) => l.startsWith('Check:')), [], report(this));
});

Then(P + 'the lines of the answer starting with Check: are exactly:', function (text) {
  assert.equal(this.result.status, 0, report(this));
  assert.deepEqual(lines(this.result.stdout).filter((l) => l.startsWith('Check:')), lines(text), report(this));
});

Then(P + 'the answer has the line:', function (text) {
  assert.ok(lines(this.result.stdout).includes(text), `missing line ${JSON.stringify(text)}${report(this)}`);
});

Then(P + 'rules\\/checks.tsv and the check rows of INDEX.tsv name exactly these checks:', function (table) {
  const want = table.raw().map(([id]) => id).sort();
  assert.deepEqual(rows('rules/checks.tsv').map((r) => r[1]).sort(), want, 'checks named by rules/checks.tsv');
  assert.deepEqual(rows('INDEX.tsv').filter((r) => r[5] === 'check').map((r) => r[0]).sort(), want.map((id) => `checks/go.md#${id}`), 'check rows of INDEX.tsv');
});

Then(P + 'the INDEX.tsv row of {string} gives {string} for {string}', function (file, want, rule) {
  const hits = rows('INDEX.tsv').filter((r) => r[0] === file);
  assert.equal(hits.length, 1, `INDEX.tsv rows for ${file}`);
  const entry = hits[0][6].split(';').find((e) => e.startsWith(rule + ':'));
  assert.equal(entry, `${rule}:${want}`, `INDEX.tsv check_could_replace of ${file}`);
});

Then(P + 'every byte count in INDEX.tsv is the size of the file or check line it names', function () {
  const wrong = [];
  for (const row of rows('INDEX.tsv')) {
    const [file, id] = row[0].split('#');
    const text = fs.readFileSync(file, 'utf8');
    let size = Buffer.byteLength(text);
    if (id) {
      const named = text.split('\n').filter((l) => l.startsWith(`- \`${id}\``));
      assert.equal(named.length, 1, `lines of ${file} describing ${id}`);
      size = Buffer.byteLength(named[0] + '\n');
    }
    if (row[4] !== String(size)) wrong.push(`${row[0]}: got ${row[4]}, want ${size}`);
  }
  assert.deepEqual(wrong, [], 'byte counts in INDEX.tsv');
});

Then(P + 'README.md says:', function (text) {
  const readme = fs.readFileSync('README.md', 'utf8').replace(/\s+/g, ' ');
  for (const sentence of lines(text)) {
    assert.ok(readme.includes(sentence), `README.md does not say ${JSON.stringify(sentence)}`);
  }
});
