'use strict';

const { Given, When, Then, After } = require('@cucumber/cucumber');
const assert = require('node:assert/strict');
const { spawnSync } = require('node:child_process');
const fs = require('node:fs');
const os = require('node:os');
const path = require('node:path');

const SLUG = 'canon-update-all-rule-states-the-truth';
const P = SLUG + ': ';
const T = { timeout: 110000 };
const TEMP = SLUG + ':temp';
const RUNS = SLUG + ':runs';

const plain = (text) => text.replaceAll('`', '');

After(function () {
  if (this[TEMP]) fs.rmSync(this[TEMP], { recursive: true, force: true });
});

Given(P + 'a fixture project whose mix.exs has these dependencies:', function (deps) {
  this[TEMP] = fs.mkdtempSync(path.join(os.tmpdir(), 'canon-pd2-'));
  const project = path.join(this[TEMP], 'project');
  fs.mkdirSync(project);
  fs.writeFileSync(path.join(project, 'mix.exs'), `defmodule Fixture.MixProject do\n  defp deps do\n${deps}\n  end\nend\n`);
});

When(P + 'I run kogen-canon rules on it for the phases {string} and {string}', T, function (first, second) {
  const binary = path.join(this[TEMP], 'kogen-canon');
  const build = spawnSync('go', ['build', '-o', binary, '.'], { encoding: 'utf8' });
  assert.equal(build.status, 0, `go build failed: ${build.error || ''}${build.stdout}${build.stderr}`);
  this[RUNS] = {};
  for (const phase of [first, second]) {
    const run = spawnSync(binary, ['rules', path.join(this[TEMP], 'project'), '--phase', phase], { encoding: 'utf8' });
    assert.equal(run.status, 0, `phase ${phase} exited ${run.status}: ${run.stderr}`);
    this[RUNS][phase] = run.stdout.split('\n');
  }
});

Then(P + 'phase {string} prints one line starting with {string} that says:', function (phase, start, phrases) {
  const found = this[RUNS][phase].filter((line) => line.startsWith(start + ' '));
  assert.equal(found.length, 1, `phase ${phase}: got ${found.length} lines starting with ${start}, want 1:\n${found.join('\n')}`);
  for (const phrase of phrases.split('\n')) {
    assert.ok(plain(found[0]).includes(phrase), `phase ${phase}: got ${found[0]}\nwant it to say: ${phrase}`);
  }
});

Then(P + 'both phases still print these rules after it, word for word and in this order:', function (rules) {
  const want = rules.split('\n');
  for (const [phase, lines] of Object.entries(this[RUNS])) {
    const prefix = phase === 'review' ? 'Breach: ' : '';
    const start = lines.findIndex((line) => line.startsWith(prefix + 'PD2. '));
    assert.notEqual(start, -1, `phase ${phase} printed no PD2 line`);
    assert.deepEqual(lines.slice(start + 1, start + 1 + want.length), want.map((rule) => prefix + rule), `phase ${phase}: the rules after PD2 changed`);
  }
});

Then(P + 'the SOURCES.md row of {string} contains {string}', function (id, source) {
  const rows = fs.readFileSync('SOURCES.md', 'utf8').split('\n').filter((line) => line.startsWith(`| ${id} |`));
  assert.equal(rows.length, 1, `SOURCES.md: got ${rows.length} rows for ${id}, want 1`);
  assert.ok(rows[0].includes(source), `SOURCES.md: got ${rows[0]}\nwant it to contain ${source}`);
});

Then(P + 'the INDEX.tsv row of {string} records the size of the file in bytes', function (file) {
  const rows = fs.readFileSync('INDEX.tsv', 'utf8').split('\n').map((line) => line.split('\t')).filter((row) => row[0] === file);
  assert.equal(rows.length, 1, `INDEX.tsv: got ${rows.length} rows for ${file}, want 1`);
  const size = String(fs.statSync(file).size);
  assert.equal(rows[0][4], size, `INDEX.tsv: got ${rows[0][4]} bytes for ${file}, want ${size}`);
});
