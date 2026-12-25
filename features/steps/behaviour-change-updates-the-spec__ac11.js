'use strict';

const assert = require('node:assert/strict');
const { spawnSync } = require('node:child_process');
const fs = require('node:fs');
const os = require('node:os');
const path = require('node:path');
const { Given, When, Then, After } = require('@cucumber/cucumber');

const WORLD_KEY = 'behaviourChangeUpdatesTheSpec';

const BASELINE_CODE_RULES = [
  '- AC2. No fallback, default or retry that hides a failure; let it raise or return the error. Required input missing means stop.',
  '- AC4. Change only what the request needs; no extra files, options or abstractions.',
  '- AC5. Never hardcode a value so a test passes.',
  '- AC7. Update every caller, import and test when removing or renaming; grep the old name must return nothing.',
  '- AC8. When a change gives a header, field or status code a new meaning, search existing acceptance scenarios and tests for uses the new meaning breaks and change them in the same change (for example, a change id reused by two requests); grep the header, field name or status in scenarios, tests, examples and docs.',
  '- AC9. Parse source code, manifests and HTML with the language\'s own parser or AST library, never with hand-written regexes or tokenizers.',
  '- AC10. Before finishing, check every requirement of the Intent line by line against the final diff, and restore untouched tests and existing behavior without loosening assertions.'
];

const BASELINE_KEYWORDS = ['change', 'comment', 'fallback', 'remove', 'scope'];
const BASELINE_CHECK_REPLACE = 'AC2:none;AC4:none;AC5:none;AC7:none;AC8:none;AC9:none;AC10:none';
const BASELINE_MODEL_FOLLOWS = 'AC2:no;AC4:no;AC5:no;AC7:no;AC8:unknown;AC9:no;AC10:no';

const BASELINE_SOURCE_IDS = [
  'AC2', 'AC4', 'AC5', 'AC7', 'AC8', 'AC9', 'AC10',
  'AT1', 'AT2', 'AT3', 'AT7', 'AT8', 'AT10', 'AT11', 'AT12', 'AT13',
  'AG2', 'AI2', 'AI3', 'AI4',
  'ES3', 'ES7', 'EI4', 'EE4', 'EE5', 'EN3', 'EN4', 'EO1', 'EO6', 'EO7',
  'EX2', 'EX3', 'EX4', 'EX5', 'EX6', 'EX7', 'EX8',
  'EY1', 'EY2', 'EY3', 'EY4', 'EY5', 'EY6', 'EY7',
  'PS1', 'PS2', 'PS3', 'PS5', 'PU1', 'PU2', 'PU3', 'PU4', 'PU5',
  'PD2', 'PD5', 'PD6', 'PD8', 'PD9', 'PD10', 'PM1', 'PM7',
  'PL2', 'PL3', 'PL5', 'PL6', 'PL7', 'PL8',
  'PV1', 'PV2', 'PV3', 'PV4', 'PV7',
  'PC2', 'PC3', 'PC4', 'PC5', 'PC6',
  'GT1', 'GT3', 'GT4', 'GT6', 'GT8', 'GT9', 'GT10',
  'GC2', 'GC6', 'GC7', 'GC8', 'GC9', 'GC10', 'GC11',
  'WB2', 'WB4', 'WB5', 'WB6', 'WB7', 'WB8', 'WB9',
  'AS1', 'AS2', 'AS3', 'AS4', 'AS5',
  'IX1', 'IX2', 'IX3', 'IX4', 'IX5', 'IX6', 'IX7', 'IX8', 'IX9',
  'ID1', 'ID2', 'ID3', 'ID4',
  'IS1', 'IS2', 'IS3', 'IS4', 'IS5', 'IS6',
  'IT1', 'IT2',
  'ID5', 'ID6', 'ID7', 'ID8', 'ID9', 'ID10',
  'IP1', 'IP2', 'IP3', 'IP4', 'IP5',
  'CS1', 'CS2', 'CS3', 'CS4', 'CS5', 'CS6', 'CS7',
  'PR1', 'PR2', 'PR3', 'PR4', 'PT1-PT8'
];

function stateOf(world) {
  if (!world[WORLD_KEY] || typeof world[WORLD_KEY] !== 'object') {
    world[WORLD_KEY] = { tempDirs: [], files: {}, phaseOutputs: {} };
  }
  return world[WORLD_KEY];
}

After(function () {
  const st = this && this[WORLD_KEY];
  if (!st || !Array.isArray(st.tempDirs)) {
    return;
  }
  for (const dir of st.tempDirs) {
    fs.rmSync(dir, { recursive: true, force: true });
  }
  st.tempDirs = [];
});

Given('behaviour-change-updates-the-spec: the repository checkout is ready', function () {
  const st = stateOf(this);
  st.repoRoot = process.cwd();
  assert.ok(fs.existsSync(path.join(st.repoRoot, 'rules/any/code.md')), 'rules/any/code.md must exist');
  assert.ok(fs.existsSync(path.join(st.repoRoot, 'INDEX.tsv')), 'INDEX.tsv must exist');
  assert.ok(fs.existsSync(path.join(st.repoRoot, 'SOURCES.md')), 'SOURCES.md must exist');
});

When('behaviour-change-updates-the-spec: I read {string}', function (relPath) {
  const st = stateOf(this);
  const fullPath = path.join(st.repoRoot, relPath);
  const content = fs.readFileSync(fullPath, 'utf8');
  st.files[relPath] = {
    content,
    bytes: Buffer.byteLength(content, 'utf8'),
    lines: content.replace(/\n$/, '').split('\n')
  };
});

Then('behaviour-change-updates-the-spec: {string} preserves AC2, AC4, AC5, AC7, AC8, AC9, and AC10 word for word', function (relPath) {
  const st = stateOf(this);
  const file = st.files[relPath];
  assert.ok(file, `Expected ${relPath} to have been read`);
  for (let i = 0; i < BASELINE_CODE_RULES.length; i++) {
    assert.equal(
      file.lines[i],
      BASELINE_CODE_RULES[i],
      `Line ${i + 1} of ${relPath} must preserve existing rule word for word`
    );
  }
});

Then('behaviour-change-updates-the-spec: {string} defines AC11 immediately after AC10 covering spec updates and forbidding weakening', function (relPath) {
  const st = stateOf(this);
  const file = st.files[relPath];
  assert.ok(file, `Expected ${relPath} to have been read`);
  const ac10Index = file.lines.findIndex((l) => l.startsWith('- AC10. '));
  assert.ok(ac10Index >= 0, `Expected AC10 line in ${relPath}`);
  const ac11Line = file.lines[ac10Index + 1];
  assert.ok(
    typeof ac11Line === 'string' && ac11Line.startsWith('- AC11. '),
    `Expected line immediately after AC10 in ${relPath} to start with "- AC11. ", got: ${JSON.stringify(ac11Line)}`
  );
  assert.ok(ac11Line.includes('spec/'), `AC11 must name spec/, got: ${ac11Line}`);
  assert.match(ac11Line, /update/i, `AC11 must state updating spec/ on behaviour changes, got: ${ac11Line}`);
  assert.match(ac11Line, /weaken/i, `AC11 must forbid weakening a spec/ scenario or invariant, got: ${ac11Line}`);
});

When('behaviour-change-updates-the-spec: I inspect {string} and {string}', function (indexPath, sourcesPath) {
  const st = stateOf(this);
  for (const relPath of [indexPath, sourcesPath, 'rules/any/code.md']) {
    const content = fs.readFileSync(path.join(st.repoRoot, relPath), 'utf8');
    st.files[relPath] = {
      content,
      bytes: Buffer.byteLength(content, 'utf8'),
      lines: content.replace(/\n$/, '').split('\n')
    };
  }
});

Then(
  'behaviour-change-updates-the-spec: {string} records the exact byte size of {string} with stack {string}, globs {string}, kind {string}, keyword {string}, {string}, and {string}',
  function (indexPath, targetPath, stack, globs, kind, keyword, checkToken, modelToken) {
    const st = stateOf(this);
    const indexFile = st.files[indexPath];
    const targetFile = st.files[targetPath];
    assert.ok(indexFile && targetFile, 'Expected INDEX.tsv and target file to be loaded');

    const rows = indexFile.lines.slice(1).map((line) => line.split('\t'));
    const row = rows.find((fields) => fields[0] === targetPath);
    assert.ok(row, `Expected row for ${targetPath} in ${indexPath}`);
    assert.equal(row.length, 8, `Expected 8 tab-separated columns for ${targetPath}`);
    assert.equal(row[1], stack, `stack column for ${targetPath}`);
    assert.equal(row[2], globs, `globs column for ${targetPath}`);

    const keywords = row[3].split(',').map((k) => k.trim()).filter(Boolean);
    assert.ok(keywords.includes(keyword), `Expected keyword "${keyword}" in ${row[3]}`);
    for (const existing of BASELINE_KEYWORDS) {
      assert.ok(keywords.includes(existing), `Expected existing keyword "${existing}" in ${row[3]}`);
    }

    assert.equal(row[4], String(targetFile.bytes), `bytes column for ${targetPath} must equal exact file byte size`);
    assert.equal(row[5], kind, `kind column for ${targetPath}`);
    assert.equal(row[6], `${BASELINE_CHECK_REPLACE};${checkToken}`, `check_could_replace column for ${targetPath}`);
    assert.equal(row[7], `${BASELINE_MODEL_FOLLOWS};${modelToken}`, `model_follows_unprompted column for ${targetPath}`);
  }
);

Then('behaviour-change-updates-the-spec: {string} includes an AC11 row and keeps all existing rows', function (sourcesPath) {
  const st = stateOf(this);
  const sourcesFile = st.files[sourcesPath];
  assert.ok(sourcesFile, `Expected ${sourcesPath} to be loaded`);

  const ac11Row = sourcesFile.lines.find((line) => /^\| AC11 \| .+ \|$/.test(line));
  assert.ok(ac11Row, `Expected a non-empty "| AC11 | ... |" row in ${sourcesPath}`);

  const presentIds = new Set();
  for (const line of sourcesFile.lines) {
    const match = /^\| ([A-Z][A-Z0-9-]+) \|/.exec(line);
    if (match) {
      presentIds.add(match[1]);
    }
  }
  const missing = BASELINE_SOURCE_IDS.filter((id) => !presentIds.has(id));
  assert.deepEqual(missing, [], `Expected all existing SOURCES.md rows to be preserved, missing: ${missing.join(', ')}`);
});

Given('behaviour-change-updates-the-spec: a temporary Go fixture repository and built kogen-canon binary', function () {
  const st = stateOf(this);
  st.repoRoot = process.cwd();
  const tmpDir = fs.mkdtempSync(path.join(os.tmpdir(), 'canon-ac11-'));
  st.tempDirs.push(tmpDir);

  const fixtureRepo = path.join(tmpDir, 'repo');
  fs.mkdirSync(fixtureRepo);
  fs.writeFileSync(path.join(fixtureRepo, 'go.mod'), 'module example.com/demo\n\ngo 1.24\n', 'utf8');

  const binPath = path.join(tmpDir, 'kogen-canon');
  const build = spawnSync('go', ['build', '-o', binPath, '.'], {
    cwd: st.repoRoot,
    encoding: 'utf8'
  });
  assert.equal(build.status, 0, `go build failed: ${build.stderr || build.stdout}`);

  st.fixtureRepo = fixtureRepo;
  st.binPath = binPath;
});

When('behaviour-change-updates-the-spec: I run kogen-canon rules for phases {string}, {string}, and {string}', function (p1, p2, p3) {
  const st = stateOf(this);
  st.phaseOutputs = {};
  for (const phase of [p1, p2, p3]) {
    const res = spawnSync(st.binPath, ['rules', st.fixtureRepo, '--phase', phase], {
      cwd: st.repoRoot,
      encoding: 'utf8'
    });
    assert.equal(res.status, 0, `kogen-canon rules --phase ${phase} failed: ${res.stderr}`);
    assert.equal(res.stderr, '', `Expected empty stderr for --phase ${phase}`);
    st.phaseOutputs[phase] = res.stdout.split('\n');
  }
});

Then('behaviour-change-updates-the-spec: build output includes the AC11 rule line', function () {
  const st = stateOf(this);
  const lines = st.phaseOutputs.build || [];
  const line = lines.find((l) => l.startsWith('AC11. '));
  assert.ok(line, 'Expected build output to include a line starting with "AC11. "');
});

Then('behaviour-change-updates-the-spec: review output includes the {string} line', function (prefix) {
  const st = stateOf(this);
  const lines = st.phaseOutputs.review || [];
  const line = lines.find((l) => l.startsWith(`${prefix} `));
  assert.ok(line, `Expected review output to include a line starting with "${prefix} "`);
});

Then('behaviour-change-updates-the-spec: doctor output includes both the AC11 rule line and the {string} line', function (prefix) {
  const st = stateOf(this);
  const lines = st.phaseOutputs.doctor || [];
  const buildLine = lines.find((l) => l.startsWith('AC11. '));
  const reviewLine = lines.find((l) => l.startsWith(`${prefix} `));
  assert.ok(buildLine, 'Expected doctor output to include a line starting with "AC11. "');
  assert.ok(reviewLine, `Expected doctor output to include a line starting with "${prefix} "`);
});
