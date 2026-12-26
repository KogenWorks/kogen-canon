'use strict';
const { Given, When, Then, After } = require('@cucumber/cucumber');
const assert = require('node:assert/strict');
const { spawnSync } = require('node:child_process');
const { createHash } = require('node:crypto');
const fs = require('node:fs');
const os = require('node:os');
const path = require('node:path');
const { noObsoleteGuidance, correctGuidance, postgresqlRecipe } = require('./correct-sandbox-advisory-lock-guidance__observer/output.cjs');
const P = 'correct-sandbox-advisory-lock-guidance: ';
const suite = 'rules/phoenix/suite-speed.md';

After(function () {
  if (this.pt3Temp) fs.rmSync(this.pt3Temp, { recursive: true, force: true });
});

function run(program, args) {
  const result = spawnSync(program, args, { encoding: 'utf8' });
  if (result.error) throw result.error;
  assert.equal(result.status, 0, `${program} ${args.join(' ')}: signal ${result.signal}; stdout: ${result.stdout}; stderr: ${result.stderr}`);
  assert.equal(result.stderr, '', `${program} ${args.join(' ')}: unexpected stderr`);
  return result.stdout;
}

Given(P + 'a synthetic Phoenix and PostgreSQL project', function () {
  this.pt3Temp = fs.mkdtempSync(path.join(os.tmpdir(), 'canon-pt3-'));
  this.repo = path.join(this.pt3Temp, 'project');
  fs.mkdirSync(this.repo);
  fs.writeFileSync(path.join(this.repo, 'mix.exs'), 'defmodule Fixture.MixProject do\n  defp deps, do: [{:phoenix, x}, {:postgrex, x}]\nend\n');
});

When(P + 'I run kogen-canon rules in Build, Review and Doctor', { timeout: -1 }, function () {
  const binary = path.join(this.pt3Temp, 'kogen-canon');
  run('go', ['build', '-o', binary, '.']);
  this.outputs = Object.fromEntries(['build', 'review', 'doctor'].map(phase => [phase, run(binary, ['rules', this.repo, '--phase', phase])]));
});

Then(P + 'no phase repeats the obsolete guidance:', function (obsolete) {
  noObsoleteGuidance(this.outputs, obsolete);
});

Then(P + 'PT3 in Build and Doctor and the PT3 breach in Review and Doctor all say:', function (rule) {
  correctGuidance(this.outputs, rule);
});

Then(P + 'Build and Doctor still render the PostgreSQL diagnose-lock-contention recipe, but Review does not', function () {
  postgresqlRecipe(this.outputs);
});

Then(P + 'the suite-speed index row gives the exact file byte count and keeps these other fields:', function (fields) {
  const [header, ...rows] = fs.readFileSync('INDEX.tsv', 'utf8').split('\n').map(line => line.split('\t'));
  const matching = rows.filter(row => row[0] === suite);
  assert.equal(matching.length, 1, `${suite}: expected one index row`);
  const row = Object.fromEntries(header.map((column, i) => [column, matching[0][i]]));
  assert.equal(row.bytes, String(fs.statSync(suite).size), `${suite}: INDEX.tsv bytes must equal the file size`);
  for (const field of fields.split('\n')) {
    const [column, ...value] = field.split(': ');
    assert.equal(row[column], value.join(': '), `${suite}: index column ${column} changed`);
  }
});

Then(P + 'PT3 cites both PostgreSQL references instead of {string}:', function (obsolete, references) {
  const sources = fs.readFileSync('SOURCES.md', 'utf8');
  const pt3Notes = sources.split(/\n\s*\n/).filter(paragraph => /\bPT3\b/.test(paragraph)).join('\n');
  assert.ok(!sources.includes(obsolete), `SOURCES.md repeats obsolete provenance: ${obsolete}`);
  for (const url of references.split('\n')) {
    assert.ok(pt3Notes.includes(url), `PT3 provenance in SOURCES.md is missing ${url}`);
  }
});

Then(P + 'the rule and recipe documents excluding the PT3 line match the Shape snapshot:', function (digest) {
  const hash = createHash('sha256');
  for (const base of ['recipes', 'rules']) {
    for (const file of fs.readdirSync(base, { recursive: true }).filter(name => name.endsWith('.md')).sort()) {
      const relative = base + '/' + file.split(path.sep).join('/');
      if (relative === 'recipes/postgresql/diagnose-lock-contention.md' || relative === 'recipes/go/fix-slow-or-flaky-go-tests.md' || relative === 'recipes/ecto/isolate-sandbox-owners.md' || relative === 'recipes/elixir/test-run-leaves-nothing-behind.md' || relative === 'recipes/elixir/oban-on-sqlite.md' || relative === 'recipes/ios/build-and-install-on-device-over-ssh.md' || relative === 'recipes/any/parse-dates-with-small-local-model.md' || relative === 'recipes/any/diagnose-slow-test-suite.md' || relative === 'recipes/any/canonical-id-slug-urls.md' || relative === 'rules/go/tests.md' || relative === 'rules/any/tests.md' || relative === 'rules/elixir/exunit.md' || relative === 'rules/elixir/style.md' || relative === 'rules/elixir/otp.md' || relative === 'rules/ios/xcodegen.md' || relative === 'rules/ios/acceptance-driver.md' || relative === 'rules/cucumber/step-files.md' || relative === 'rules/postgresql/roles.md') continue;
      const text = fs.readFileSync(relative, 'utf8');
      if (['rules/ios/swiftui.md', 'rules/ios/testing.md', 'rules/ios/design-picture.md'].includes(relative)) continue;
      const changed = { [suite]: /^- PT3\. .*\n/gm, 'rules/phoenix/ecto.md': /^- PD2\. .*\n/gm, 'rules/any/code.md': /^- AC(?:9|10)\. .*\n/gm }[relative];
      const kept = changed ? text.replace(changed, '') : text;
      hash.update(relative + '\0' + kept + '\0');
    }
  }
  assert.equal(hash.digest('hex'), digest, 'unrelated rule or recipe Markdown differs from the Shape snapshot');
});
