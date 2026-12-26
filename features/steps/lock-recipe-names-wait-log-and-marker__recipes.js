'use strict';
const { Given, When, Then, After } = require('@cucumber/cucumber');
const assert = require('node:assert/strict');
const { spawnSync } = require('node:child_process');
const { createHash } = require('node:crypto');
const fs = require('node:fs');
const os = require('node:os');
const path = require('node:path');

const P = 'lock-recipe-names-wait-log-and-marker: ';
const RECIPE = 'recipes/postgresql/diagnose-lock-contention.md';
const T = { timeout: -1 };
let binary;

function build() {
  if (!binary) {
    const dir = fs.mkdtempSync(path.join(os.tmpdir(), 'canon-lock-wait-bin-'));
    binary = path.join(dir, 'kogen-canon');
    const r = spawnSync('go', ['build', '-o', binary, '.'], { encoding: 'utf8' });
    assert.equal(r.status, 0, `go build -o <tmp>/kogen-canon . failed (exit ${r.status}): ${r.stdout}${r.stderr}`);
  }
  return binary;
}

function squash(text) {
  return text.split(/\s+/).filter(Boolean).join(' ');
}

function recipeSteps() {
  return fs.readFileSync(RECIPE, 'utf8').split('\n').map(l => l.trim()).filter(Boolean);
}

function recipeLine(world, name, phase) {
  const run = world.runs[phase || 'build'];
  assert.ok(run, `no run of phase ${JSON.stringify(phase || 'build')}`);
  const prefix = `Recipe ${name}: `;
  const line = run.stdout.split('\n').find(l => l.startsWith(prefix));
  assert.ok(line, `phase ${run.phase}: no stdout line starts with ${JSON.stringify(prefix)}; stdout:\n${run.stdout}`);
  return squash(line);
}

function indexRows() {
  return fs.readFileSync('INDEX.tsv', 'utf8').split('\n').slice(1).filter(Boolean).map(r => r.split('\t'));
}

After(T, function () {
  if (this.repo) fs.rmSync(this.repo, { recursive: true, force: true });
  if (this.taskDir) fs.rmSync(this.taskDir, { recursive: true, force: true });
});

Given(P + 'a fixture PostgreSQL repository', T, function () {
  this.repo = fs.mkdtempSync(path.join(os.tmpdir(), 'canon-lock-wait-repo-'));
  fs.writeFileSync(path.join(this.repo, 'mix.exs'), 'defmodule Fixture.MixProject do\n  def deps, do: [{:postgrex, "~> 0.19"}]\nend\n');
});

Given(P + 'a task file containing:', T, function (text) {
  this.taskDir = fs.mkdtempSync(path.join(os.tmpdir(), 'canon-lock-wait-task-'));
  this.task = path.join(this.taskDir, 'task.txt');
  fs.writeFileSync(this.task, text + '\n');
});

When(P + 'I run kogen-canon rules on the repository with phase {string} and the task file', T, function (phase) {
  const r = spawnSync(build(), ['rules', this.repo, '--phase', phase, '--task', this.task], { encoding: 'utf8' });
  this.runs = this.runs || {};
  this.runs[phase] = { phase, status: r.status, stdout: r.stdout || '', stderr: r.stderr || '' };
  this.lastPhase = phase;
});

Then(P + 'the exit code is {int}', T, function (code) {
  const run = this.runs[this.lastPhase];
  assert.equal(run.status, code, `phase ${run.phase} stdout: ${run.stdout}\nstderr: ${run.stderr}`);
  assert.equal(run.stderr, '', `phase ${run.phase} unexpected stderr: ${run.stderr}`);
});

Then(P + 'the lock contention recipe consists of numbered steps', T, function () {
  const steps = recipeSteps();
  assert.ok(steps.length >= 7, `expected more than the 6 original steps, got ${steps.length}`);
  steps.forEach((line, i) => {
    assert.ok(line.startsWith(`${i + 1}. `), `line ${i + 1} must start with "${i + 1}. ": ${line}`);
  });
});

Then(P + 'a step of the lock contention recipe names log_lock_waits and deadlock_timeout for the disposable test cluster only', T, function () {
  const steps = recipeSteps();
  const step = steps.find(l => l.includes('log_lock_waits') && l.includes('deadlock_timeout'));
  assert.ok(step, `no step names both log_lock_waits and deadlock_timeout:\n${steps.join('\n')}`);
  assert.match(step, /\bdisposable\b/i, `wait-log step must limit settings to the disposable test cluster: ${step}`);
  assert.match(step, /\btest cluster\b/i, `wait-log step must name the disposable test cluster: ${step}`);
  assert.match(step, /\bonly\b/i, `wait-log step must restrict settings to the disposable test cluster only: ${step}`);
  assert.match(step, /\bwaiting statement\b|\bstatement\b/i, `wait-log step must mention reading the waiting statement: ${step}`);
  assert.match(step, /\bholder\b|\bholds?\b|\bholding\b/i, `wait-log step must mention reading the lock holder: ${step}`);
  assert.match(step, /\bkey\b/i, `wait-log step must mention reading the key: ${step}`);
});

Then(P + 'a step of the lock contention recipe adds a per-connection test-module marker and statement logging', T, function () {
  const steps = recipeSteps();
  const step = steps.find(l => /\bmarker\b/i.test(l) && /\bmodule\b/i.test(l));
  assert.ok(step, `no step describes a marker statement carrying the test module name:\n${steps.join('\n')}`);
  assert.match(step, /\bconnection\b/i, `marker step must run per test connection: ${step}`);
  assert.match(step, /\bstatement/i, `marker step must name a marker statement and statement logging: ${step}`);
  assert.match(step, /\blog/i, `marker step must mention logging statements for the diagnosis run: ${step}`);
});

Then(P + 'a step of the lock contention recipe says to read the unique index or constraint definition before judging fixtures independent', T, function () {
  const steps = recipeSteps();
  const step = steps.find(l => /(unique index|constraint)/i.test(l) && /\bindependent\b/i.test(l));
  assert.ok(step, `no step says to read the unique index or constraint definition before judging fixtures independent:\n${steps.join('\n')}`);
  assert.match(step, /\bdefinition\b/i, `index step must say to read the definition: ${step}`);
  assert.match(step, /\bcolumns?\b/i, `index step must say to compare fixtures on its columns: ${step}`);
});

Then(P + 'the lock contention recipe requires removing the wait log, statement log and marker before finishing and forbids changing a shared or long-lived server', T, function () {
  const steps = recipeSteps();
  const removal = steps.find(l => /\bremove\b/i.test(l) && /\bmarker\b/i.test(l) && /(wait log|log_lock_waits)/i.test(l));
  assert.ok(removal, `no step says to remove the wait log and marker before finishing:\n${steps.join('\n')}`);
  assert.match(removal, /statement log/i, `removal step must also remove the statement log: ${removal}`);
  assert.match(removal, /\bfinish|\bbefore\b/i, `removal step must require removal before the change is finished: ${removal}`);
  const full = steps.join(' ');
  const sentences = full.split(/(?<=\.)\s+/);
  const sharedGuard = sentences.find(s => /(shared|long-lived)/i.test(s) && /\b(never|do not|don't)\b/i.test(s));
  assert.ok(sharedGuard, `recipe must forbid changing a shared or long-lived server's settings:\n${steps.join('\n')}`);
});

Then(P + 'the rendered build recipe matches the lock contention recipe file', T, function () {
  const expected = 'Recipe diagnose-lock-contention: ' + squash(fs.readFileSync(RECIPE, 'utf8'));
  assert.equal(recipeLine(this, 'diagnose-lock-contention', 'build'), expected);
});

Then(P + 'the lock contention recipe and rendered build output keep every sentence of the six existing steps in order:', T, function (text) {
  const fileText = squash(fs.readFileSync(RECIPE, 'utf8'));
  const rendered = recipeLine(this, 'diagnose-lock-contention', 'build');
  const existingSteps = text.split('\n').map(squash).filter(Boolean);
  let lastPos = -1;
  for (const stepText of existingSteps) {
    const sentences = stepText.split(/(?<=\.)\s+/).filter(Boolean);
    for (const sentence of sentences) {
      assert.ok(fileText.includes(sentence), `${RECIPE} lost existing sentence: ${JSON.stringify(sentence)}`);
      assert.ok(rendered.includes(sentence), `rendered build recipe lost existing sentence: ${JSON.stringify(sentence)}`);
    }
    const pos = fileText.indexOf(sentences[0]);
    assert.ok(pos > lastPos, `existing step out of relative order: ${JSON.stringify(sentences[0])}`);
    lastPos = pos;
  }
});

Then(P + 'the recipe {string} printed for phase {string} equals the one printed for phase {string}', T, function (name, a, b) {
  assert.equal(recipeLine(this, name, a), recipeLine(this, name, b));
});

Then(P + 'phase {string} prints no line starting with {string}', T, function (phase, start) {
  const lines = this.runs[phase].stdout.split('\n').filter(l => l.startsWith(start));
  assert.deepEqual(lines, [], `phase ${phase} printed lines starting with ${JSON.stringify(start)}`);
});

Then(P + 'the INDEX.tsv row of {string} keeps stack {string}, globs {string} and keywords {string}', T, function (file, stack, globs, keywords) {
  const rows = indexRows().filter(f => f[0] === file);
  assert.equal(rows.length, 1, `INDEX.tsv has ${rows.length} rows for ${file}`);
  assert.deepEqual(rows[0].slice(1, 4), [stack, globs, keywords]);
});

Then(P + 'every recipe row of INDEX.tsv states the byte size of its file', T, function () {
  const recipes = indexRows().filter(f => f[5] === 'recipes');
  assert.ok(recipes.length > 0, 'INDEX.tsv has no recipe rows');
  const wrong = recipes
    .filter(f => Number(f[4]) !== fs.statSync(f[0]).size)
    .map(f => `${f[0]} states ${f[4]}, file has ${fs.statSync(f[0]).size}`);
  assert.deepEqual(wrong, []);
});

Then(P + 'all other recipes match the Shape snapshot:', T, function (digest) {
  const hash = createHash('sha256');
  for (const file of fs.readdirSync('recipes', { recursive: true }).filter(name => name.endsWith('.md')).sort()) {
    const relative = 'recipes/' + file.split(path.sep).join('/');
    if (relative === RECIPE || relative === 'recipes/go/fix-slow-or-flaky-go-tests.md' || relative === 'recipes/ecto/isolate-sandbox-owners.md' || relative === 'recipes/elixir/test-run-leaves-nothing-behind.md' || relative === 'recipes/elixir/oban-on-sqlite.md' || relative === 'recipes/ios/build-and-install-on-device-over-ssh.md' || relative === 'recipes/any/parse-dates-with-small-local-model.md' || relative === 'recipes/any/diagnose-slow-test-suite.md' || relative === 'recipes/elixir/fast-elixir-check.md' || relative === 'recipes/any/canonical-id-slug-urls.md') continue;
    hash.update(relative + '\0' + fs.readFileSync(relative, 'utf8') + '\0');
  }
  assert.equal(hash.digest('hex'), digest.trim(), 'another recipe file changed');
});
