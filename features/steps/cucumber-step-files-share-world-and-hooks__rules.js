'use strict';

const { Given, When, Then, After } = require('@cucumber/cucumber');
const assert = require('node:assert/strict');
const { spawnSync } = require('node:child_process');
const fs = require('node:fs');
const os = require('node:os');
const path = require('node:path');

const SLUG = 'cucumber-step-files-share-world-and-hooks';
const P = SLUG + ': ';
const T = { timeout: -1 };
const RULE_FILE = 'rules/cucumber/step-files.md';
const TEMP_DIRS_KEY = SLUG + '_tempDirs';
const CUCUMBER_REPO_KEY = SLUG + '_cucumberRepo';
const GO_REPO_KEY = SLUG + '_goRepo';
const RUNS_KEY = SLUG + '_runs';
let binary;

function builtBinary() {
  if (!binary) {
    const dir = fs.mkdtempSync(path.join(os.tmpdir(), 'canon-cucumber-step-files-bin-'));
    binary = path.join(dir, 'kogen-canon');
    const r = spawnSync('go', ['build', '-o', binary, '.'], { encoding: 'utf8' });
    assert.equal(r.status, 0, `go build -o <tmp>/kogen-canon . failed (exit ${r.status}): ${r.stdout}${r.stderr}`);
  }
  return binary;
}

function makeFixture(files) {
  const dir = fs.mkdtempSync(path.join(os.tmpdir(), 'canon-cucumber-step-files-repo-'));
  for (const [rel, content] of Object.entries(files)) {
    const full = path.join(dir, rel);
    fs.mkdirSync(path.dirname(full), { recursive: true });
    fs.writeFileSync(full, content);
  }
  return dir;
}

function runRules(repoDir, phase) {
  const r = spawnSync(builtBinary(), ['rules', repoDir, '--phase', phase], { encoding: 'utf8' });
  return { status: r.status, stdout: r.stdout || '', stderr: r.stderr || '' };
}

function readRuleLines(file) {
  assert.ok(fs.existsSync(file), `${file} does not exist`);
  return fs
    .readFileSync(file, 'utf8')
    .split('\n')
    .filter((l) => l.startsWith('- '))
    .map((l) => l.slice(2).split(' Check: ')[0]);
}

function existingRulePrefixes(excludeFile) {
  const prefixes = new Set();
  for (const rel of fs.readdirSync('rules', { recursive: true })) {
    const full = 'rules/' + rel.split(path.sep).join('/');
    if (!full.endsWith('.md') || full === excludeFile) continue;
    for (const line of fs.readFileSync(full, 'utf8').split('\n')) {
      const m = /^- ([A-Z]{2})\d+\.\s/.exec(line);
      if (m) prefixes.add(m[1]);
    }
  }
  return prefixes;
}

function indexRows() {
  return fs
    .readFileSync('INDEX.tsv', 'utf8')
    .split('\n')
    .slice(1)
    .filter(Boolean)
    .map((r) => r.split('\t'));
}

After(T, function () {
  if (Array.isArray(this[TEMP_DIRS_KEY])) {
    for (const dir of this[TEMP_DIRS_KEY]) {
      fs.rmSync(dir, { recursive: true, force: true });
    }
  }
});

Given(P + 'Cucumber and Go fixture repositories', T, function () {
  if (!Array.isArray(this[TEMP_DIRS_KEY])) {
    this[TEMP_DIRS_KEY] = [];
  }
  this[CUCUMBER_REPO_KEY] = makeFixture({
    'package.json': JSON.stringify({
      name: 'demo-cucumber',
      devDependencies: { '@cucumber/cucumber': '^11.0.0' },
    }) + '\n',
  });
  this[GO_REPO_KEY] = makeFixture({
    'go.mod': 'module example.com/demo\n\ngo 1.22\n',
  });
  this[TEMP_DIRS_KEY].push(this[CUCUMBER_REPO_KEY], this[GO_REPO_KEY]);
});

When(P + 'I run the built kogen-canon rules command for build and review', T, function () {
  this[RUNS_KEY] = {
    cucumberBuild: runRules(this[CUCUMBER_REPO_KEY], 'build'),
    cucumberReview: runRules(this[CUCUMBER_REPO_KEY], 'review'),
    goBuild: runRules(this[GO_REPO_KEY], 'build'),
    goReview: runRules(this[GO_REPO_KEY], 'review'),
  };
});

Then(P + '{string} exists with rule lines using a new two-letter id prefix', T, function (file) {
  const lines = readRuleLines(file);
  assert.ok(lines.length > 0, `${file} must contain at least one "- <ID>. " rule line`);
  const used = existingRulePrefixes(file);
  const foundPrefixes = new Set();
  const ids = new Set();
  for (const line of lines) {
    const m = /^([A-Z]{2})(\d+)\.\s+\S/.exec(line);
    assert.ok(m, `rule line in ${file} must start with "<TwoLetters><Number>. ": ${line}`);
    const prefix = m[1];
    const id = m[1] + m[2];
    assert.ok(!used.has(prefix), `rule prefix ${prefix} in ${file} is already used by another rule file`);
    assert.ok(!ids.has(id), `duplicate rule id ${id} in ${file}`);
    foundPrefixes.add(prefix);
    ids.add(id);
  }
  assert.equal(
    foundPrefixes.size,
    1,
    `${file} must use one consistent two-letter id prefix, got: ${[...foundPrefixes].join(', ')}`
  );
});

Then(
  P + '{string} states the shared World, slug-scoped state, safe hook cleanup and key search rules',
  T,
  function (file) {
    assert.ok(fs.existsSync(file), `${file} does not exist`);
    const text = fs.readFileSync(file, 'utf8');
    for (const literal of ['World', 'After', 'object is not iterable']) {
      assert.ok(text.includes(literal), `${file} must contain ${JSON.stringify(literal)}`);
    }
    assert.match(text, /shares one[^\n]*World/i, `${file} must state that step files share one World`);
    assert.match(text, /untagged[^\n]*hook/i, `${file} must state that untagged hooks run after every scenario`);
    assert.match(text, /slug/i, `${file} must state that World keys carry the feature's own slug`);
    assert.match(text, /module/i, `${file} must state that state may live in variables of the step file's own module`);
    for (const genericKey of ['repos', 'state', 'fixtures']) {
      assert.ok(text.includes(genericKey), `${file} must warn against generic key ${JSON.stringify(genericKey)}`);
    }
    assert.match(text, /cleans up only/i, `${file} must state that a hook cleans up only what its own file created`);
    assert.match(text, /tolerates other shapes/i, `${file} must state that a hook tolerates other shapes under the World`);
    assert.match(
      text,
      /search[^\n]*other step files/i,
      `${file} must state to search the other step files before adding a World key`
    );
  }
);

Then(
  P + 'the Cucumber fixture prints the step-file rules containing {string} in build and as {string} lines in review',
  T,
  function (token, breachPrefix) {
    assert.equal(breachPrefix, 'Breach:');
    const buildRun = this[RUNS_KEY].cucumberBuild;
    const reviewRun = this[RUNS_KEY].cucumberReview;
    assert.equal(buildRun.status, 0, `Cucumber build exit ${buildRun.status}: stderr=${buildRun.stderr}`);
    assert.equal(buildRun.stderr, '', `Cucumber build unexpected stderr: ${buildRun.stderr}`);
    assert.equal(reviewRun.status, 0, `Cucumber review exit ${reviewRun.status}: stderr=${reviewRun.stderr}`);
    assert.equal(reviewRun.stderr, '', `Cucumber review unexpected stderr: ${reviewRun.stderr}`);

    const expectedRules = readRuleLines(RULE_FILE);
    const buildLines = buildRun.stdout.split('\n');
    const reviewLines = reviewRun.stdout.split('\n');

    for (const rule of expectedRules) {
      assert.ok(buildLines.includes(rule), `Cucumber build output missing rule line: ${rule}`);
      assert.ok(
        reviewLines.includes('Breach: ' + rule),
        `Cucumber review output missing breach line: Breach: ${rule}`
      );
    }
    assert.ok(
      buildLines.some((l) => /^[A-Z]{2}\d+\.\s/.test(l) && l.includes(token)),
      `Cucumber build output has no rule line containing ${JSON.stringify(token)}`
    );
    assert.ok(
      reviewLines.some((l) => /^Breach: [A-Z]{2}\d+\.\s/.test(l) && l.includes(token)),
      `Cucumber review output has no Breach: rule line containing ${JSON.stringify(token)}`
    );
  }
);

Then(
  P + 'the Go fixture prints neither {string} nor any step-file rule in build or review',
  T,
  function (token) {
    const expectedRules = readRuleLines(RULE_FILE);
    for (const [label, run] of [
      ['go.mod build', this[RUNS_KEY].goBuild],
      ['go.mod review', this[RUNS_KEY].goReview],
    ]) {
      assert.equal(run.status, 0, `${label} exit ${run.status}: stderr=${run.stderr}`);
      assert.equal(run.stderr, '', `${label} unexpected stderr: ${run.stderr}`);
      assert.ok(!run.stdout.includes(token), `${label} unexpectedly printed ${JSON.stringify(token)}`);
      const outLines = run.stdout.split('\n');
      for (const rule of expectedRules) {
        assert.ok(!outLines.includes(rule), `${label} unexpectedly printed rule line: ${rule}`);
        assert.ok(!outLines.includes('Breach: ' + rule), `${label} unexpectedly printed breach line: Breach: ${rule}`);
      }
    }
    assert.ok(
      this[RUNS_KEY].goBuild.stdout.split('\n').some((l) => /^GT\d+\./.test(l)),
      'go.mod build should still print Go rules'
    );
  }
);

Then(
  P + 'INDEX.tsv has a row for {string} with stack {string}, globs {string}, kind {string} and exact file byte size',
  T,
  function (file, stack, globs, kind) {
    const rows = indexRows().filter((r) => r[0] === file);
    assert.equal(rows.length, 1, `INDEX.tsv has ${rows.length} rows for ${file}`);
    const row = rows[0];
    assert.equal(row[1], stack, `${file} stack is ${row[1]}, want ${stack}`);
    assert.equal(row[2], globs, `${file} globs is ${row[2]}, want ${globs}`);
    assert.ok(row[3].trim().length > 0, `${file} keywords must not be empty`);
    assert.equal(row[5], kind, `${file} kind is ${row[5]}, want ${kind}`);
    const size = String(fs.statSync(file).size);
    assert.equal(row[4], size, `INDEX.tsv bytes for ${file} is ${row[4]}, want ${size}`);
  }
);

Then(P + 'SOURCES.md has a table row for every rule id in {string}', T, function (file) {
  const lines = readRuleLines(file);
  const sourcesLines = fs.readFileSync('SOURCES.md', 'utf8').split('\n');
  for (const line of lines) {
    const id = line.split('.')[0];
    const row = sourcesLines.find((l) => new RegExp(`^\\|\\s*${id}\\s*\\|\\s*\\S.*\\|$`).test(l));
    assert.ok(row, `SOURCES.md is missing a table row for rule id ${id}`);
  }
  for (const kept of ['AC2', 'GT1', 'ID1']) {
    const row = sourcesLines.find((l) => new RegExp(`^\\|\\s*${kept}\\s*\\|\\s*\\S.*\\|$`).test(l));
    assert.ok(row, `SOURCES.md lost existing table row for ${kept}`);
  }
});

Then(P + 'README.md still lists the Cucumber route', T, function () {
  const readme = fs.readFileSync('README.md', 'utf8');
  assert.match(
    readme,
    /^\|\s*Cucumber\s*\|.*Godog.*@cucumber\/cucumber.*\|$/m,
    'README.md is missing the Cucumber route table row'
  );
});
