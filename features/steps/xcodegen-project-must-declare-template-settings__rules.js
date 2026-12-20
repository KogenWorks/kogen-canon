'use strict';

const { Given, When, Then, After } = require('@cucumber/cucumber');
const assert = require('node:assert/strict');
const { spawnSync } = require('node:child_process');
const fs = require('node:fs');
const os = require('node:os');
const path = require('node:path');

const P = 'xcodegen-project-must-declare-template-settings: ';
const T = { timeout: -1 };
const RULE_FILE = 'rules/ios/xcodegen.md';
let binary;

function builtBinary() {
  if (!binary) {
    const dir = fs.mkdtempSync(path.join(os.tmpdir(), 'canon-ios-xcodegen-bin-'));
    binary = path.join(dir, 'kogen-canon');
    const r = spawnSync('go', ['build', '-o', binary, '.'], { encoding: 'utf8' });
    assert.equal(r.status, 0, `go build -o <tmp>/kogen-canon . failed (exit ${r.status}): ${r.stdout}${r.stderr}`);
  }
  return binary;
}

function makeFixture(files) {
  const dir = fs.mkdtempSync(path.join(os.tmpdir(), 'canon-ios-xcodegen-repo-'));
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
  if (this.tempDirs) {
    for (const dir of this.tempDirs) {
      fs.rmSync(dir, { recursive: true, force: true });
    }
  }
});

Given(P + 'iOS and Go fixture repositories', T, function () {
  this.tempDirs = this.tempDirs || [];
  this.ymlRepo = makeFixture({
    'project.yml': 'name: Demo\ntargets:\n  Demo:\n    type: application\n',
  });
  this.pbxRepo = makeFixture({
    'Demo.xcodeproj/project.pbxproj': '// !$*UTF8*$!\n',
  });
  this.goRepo = makeFixture({
    'go.mod': 'module example.com/demo\n\ngo 1.22\n',
  });
  this.tempDirs.push(this.ymlRepo, this.pbxRepo, this.goRepo);
});

When(P + 'I run the built kogen-canon rules command for build and review', T, function () {
  this.runs = {
    ymlBuild: runRules(this.ymlRepo, 'build'),
    ymlReview: runRules(this.ymlRepo, 'review'),
    pbxBuild: runRules(this.pbxRepo, 'build'),
    pbxReview: runRules(this.pbxRepo, 'review'),
    goBuild: runRules(this.goRepo, 'build'),
    goReview: runRules(this.goRepo, 'review'),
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

Then(P + '{string} declares all required XcodeGen app-target settings checked with Xcode 27.2', T, function (file) {
  assert.ok(fs.existsSync(file), `${file} does not exist`);
  const text = fs.readFileSync(file, 'utf8');
  for (const literal of [
    'project.yml',
    'INFOPLIST_KEY_UILaunchScreen_Generation',
    'UILaunchScreen',
    'info.properties',
    'INFOPLIST_KEY_UIApplicationSceneManifest_Generation',
    'INFOPLIST_KEY_UIApplicationSupportsIndirectInputEvents',
    'MARKETING_VERSION',
    'CURRENT_PROJECT_VERSION',
    'CFBundleShortVersionString',
    'Assets.xcassets',
    'AccentColor',
    'AppIcon',
    'ASSETCATALOG_COMPILER_GLOBAL_ACCENT_COLOR_NAME',
    'SWIFT_APPROACHABLE_CONCURRENCY',
    'SWIFT_DEFAULT_ACTOR_ISOLATION',
    'MainActor',
    'SWIFT_UPCOMING_FEATURE_MEMBER_IMPORT_VISIBILITY',
    'ENABLE_USER_SCRIPT_SANDBOXING',
    'deploymentTarget',
    '17.0',
    'Info.plist',
    'Xcode 27.2',
  ]) {
    assert.ok(text.includes(literal), `${file} must contain ${JSON.stringify(literal)}`);
  }
  assert.match(text, /orientation/i, `${file} must mention interface orientations`);
  assert.match(text, /app target only/i, `${file} must restrict the Swift concurrency settings to the app target only`);
  assert.match(text, /ENABLE_USER_SCRIPT_SANDBOXING[^\n]*YES/i, `${file} must require ENABLE_USER_SCRIPT_SANDBOXING: YES`);
  assert.match(text, /ENABLE_USER_SCRIPT_SANDBOXING[^\n]*\bNO\b/, `${file} must note XcodeGen sets ENABLE_USER_SCRIPT_SANDBOXING to NO`);
  assert.match(text, /built app/i, `${file} must say to verify against the built app's Info.plist`);
});

function assertIOSRuleOutput(buildRun, reviewRun, token, label) {
  assert.equal(buildRun.status, 0, `${label} build exit ${buildRun.status}: stderr=${buildRun.stderr}`);
  assert.equal(buildRun.stderr, '', `${label} build unexpected stderr: ${buildRun.stderr}`);
  assert.equal(reviewRun.status, 0, `${label} review exit ${reviewRun.status}: stderr=${reviewRun.stderr}`);
  assert.equal(reviewRun.stderr, '', `${label} review unexpected stderr: ${reviewRun.stderr}`);

  const expectedRules = readRuleLines(RULE_FILE);
  const buildLines = buildRun.stdout.split('\n');
  const reviewLines = reviewRun.stdout.split('\n');

  for (const rule of expectedRules) {
    assert.ok(buildLines.includes(rule), `${label} build output missing rule line: ${rule}`);
    assert.ok(reviewLines.includes('Breach: ' + rule), `${label} review output missing breach line: Breach: ${rule}`);
  }
  assert.ok(
    buildLines.some((l) => /^[A-Z]{2}\d+\.\s/.test(l) && l.includes(token)),
    `${label} build output has no rule line containing ${JSON.stringify(token)}`
  );
  assert.ok(
    reviewLines.some((l) => /^Breach: [A-Z]{2}\d+\.\s/.test(l) && l.includes(token)),
    `${label} review output has no Breach: rule line containing ${JSON.stringify(token)}`
  );
}

Then(
  P + 'the project.yml fixture prints the XcodeGen rules containing {string} in build and as {string} lines in review',
  T,
  function (token, breachPrefix) {
    assert.equal(breachPrefix, 'Breach:');
    assertIOSRuleOutput(this.runs.ymlBuild, this.runs.ymlReview, token, 'project.yml');
  }
);

Then(
  P + 'the project.pbxproj fixture prints the XcodeGen rules containing {string} in build and as {string} lines in review',
  T,
  function (token, breachPrefix) {
    assert.equal(breachPrefix, 'Breach:');
    assertIOSRuleOutput(this.runs.pbxBuild, this.runs.pbxReview, token, 'project.pbxproj');
  }
);

Then(
  P + 'the go.mod fixture prints neither {string} nor {string} in build or review',
  T,
  function (a, b) {
    for (const [label, run] of [
      ['go.mod build', this.runs.goBuild],
      ['go.mod review', this.runs.goReview],
    ]) {
      assert.equal(run.status, 0, `${label} exit ${run.status}: stderr=${run.stderr}`);
      assert.equal(run.stderr, '', `${label} unexpected stderr: ${run.stderr}`);
      assert.ok(!run.stdout.includes(a), `${label} unexpectedly printed ${JSON.stringify(a)}`);
      assert.ok(!run.stdout.includes(b), `${label} unexpectedly printed ${JSON.stringify(b)}`);
    }
    assert.ok(
      this.runs.goBuild.stdout.split('\n').some((l) => /^GT\d+\./.test(l)),
      'go.mod build should still print Go rules'
    );
  }
);

Then(
  P + 'INDEX.tsv has a row for {string} with stack {string}, kind {string} and exact file byte size',
  T,
  function (file, stack, kind) {
    const rows = indexRows().filter((r) => r[0] === file);
    assert.equal(rows.length, 1, `INDEX.tsv has ${rows.length} rows for ${file}`);
    const row = rows[0];
    assert.equal(row[1], stack, `${file} stack is ${row[1]}, want ${stack}`);
    assert.ok(row[2].split(',').includes('project.yml'), `${file} globs ${JSON.stringify(row[2])} must include project.yml`);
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
  for (const kept of ['AC2', 'GT1', 'WB2']) {
    const row = sourcesLines.find((l) => new RegExp(`^\\|\\s*${kept}\\s*\\|\\s*\\S.*\\|$`).test(l));
    assert.ok(row, `SOURCES.md lost existing table row for ${kept}`);
  }
});

Then(P + 'README.md lists the iOS route', T, function () {
  const readme = fs.readFileSync('README.md', 'utf8');
  const routeRow = readme.split('\n').find((l) => /^\|\s*iOS\s*\|/i.test(l));
  assert.ok(routeRow, 'README.md route table is missing an iOS row');
  assert.ok(routeRow.includes('project.yml'), `README.md iOS route row must mention project.yml: ${routeRow}`);
  assert.ok(routeRow.includes('targets:'), `README.md iOS route row must mention targets:: ${routeRow}`);
  assert.ok(routeRow.includes('project.pbxproj'), `README.md iOS route row must mention project.pbxproj: ${routeRow}`);
});
