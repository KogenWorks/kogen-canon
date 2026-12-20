'use strict';

const { Given, When, Then, After } = require('@cucumber/cucumber');
const assert = require('node:assert/strict');
const { spawnSync } = require('node:child_process');
const fs = require('node:fs');
const os = require('node:os');
const path = require('node:path');

const P = 'build-and-install-ios-app-on-device-over-ssh: ';
const T = { timeout: -1 };
let binary;

function builtBinary() {
  if (!binary) {
    const dir = fs.mkdtempSync(path.join(os.tmpdir(), 'canon-ios-ssh-bin-'));
    binary = path.join(dir, 'kogen-canon');
    const r = spawnSync('go', ['build', '-o', binary, '.'], { encoding: 'utf8' });
    assert.equal(r.status, 0, `go build -o <tmp>/kogen-canon . failed (exit ${r.status}): ${r.stdout}${r.stderr}`);
  }
  return binary;
}

function makeFixture(files) {
  const dir = fs.mkdtempSync(path.join(os.tmpdir(), 'canon-ios-ssh-repo-'));
  for (const [rel, content] of Object.entries(files)) {
    const full = path.join(dir, rel);
    fs.mkdirSync(path.dirname(full), { recursive: true });
    fs.writeFileSync(full, content);
  }
  return dir;
}

function runRules(repoDir, phase, taskFile) {
  const r = spawnSync(builtBinary(), ['rules', repoDir, '--phase', phase, '--task', taskFile], { encoding: 'utf8' });
  return { status: r.status, stdout: r.stdout || '', stderr: r.stderr || '' };
}

function indexRows() {
  return fs.readFileSync('INDEX.tsv', 'utf8').split('\n').slice(1).filter(Boolean).map((r) => r.split('\t'));
}

After(T, function () {
  if (this.tempDirs) {
    for (const dir of this.tempDirs) {
      fs.rmSync(dir, { recursive: true, force: true });
    }
  }
});

Given(P + 'a task file about installing the app on a phone over SSH', T, function () {
  this.tempDirs = this.tempDirs || [];
  const dir = fs.mkdtempSync(path.join(os.tmpdir(), 'canon-ios-ssh-task-'));
  this.tempDirs.push(dir);
  this.taskFile = path.join(dir, 'task.txt');
  fs.writeFileSync(this.taskFile, 'Build and install the iOS app on a phone over SSH.\n');
  this.unrelatedTaskFile = path.join(dir, 'unrelated.txt');
  fs.writeFileSync(this.unrelatedTaskFile, 'Adjust CSS padding on the landing page.\n');
});

When(P + 'I run kogen-canon rules on iOS and non-iOS fixtures with that task file', T, function () {
  assert.ok(this.taskFile, 'expected a task file');
  this.tempDirs = this.tempDirs || [];
  const ymlTargets = makeFixture({ 'project.yml': 'name: Demo\ntargets:\n  Demo:\n    type: application\n' });
  const pbxproj = makeFixture({ 'Demo.xcodeproj/project.pbxproj': '// !$*UTF8*$!\n' });
  const ymlNoTargets = makeFixture({ 'project.yml': 'name: Demo\noptions:\n  bundleIdPrefix: com.example\n' });
  const goOnly = makeFixture({ 'go.mod': 'module example.com/demo\n' });
  this.tempDirs.push(ymlTargets, pbxproj, ymlNoTargets, goOnly);
  this.runs = {
    ymlBuild: runRules(ymlTargets, 'build', this.taskFile),
    ymlReview: runRules(ymlTargets, 'review', this.taskFile),
    ymlUnrelated: runRules(ymlTargets, 'build', this.unrelatedTaskFile),
    pbxBuild: runRules(pbxproj, 'build', this.taskFile),
    ymlNoTargetsBuild: runRules(ymlNoTargets, 'build', this.taskFile),
    goBuild: runRules(goOnly, 'build', this.taskFile),
  };
});

Then(P + '{string} exists and contains the required commands and build flags', T, function (file) {
  assert.ok(fs.existsSync(file), `${file} does not exist`);
  const text = fs.readFileSync(file, 'utf8');
  for (const literal of [
    'security unlock-keychain',
    'security find-identity -v -p codesigning',
    'DEVELOPMENT_TEAM',
    'xcodebuild',
    'generic/platform=iOS',
    '-allowProvisioningUpdates',
    'CODE_SIGN_STYLE=Automatic',
    'xcrun devicectl list devices',
    'xcrun devicectl device install app',
    '--timeout 60',
  ]) {
    assert.ok(text.includes(literal), `${file} must contain ${JSON.stringify(literal)}`);
  }
});

Then(P + '{string} documents keychain unlocking, team resolution, device install and SSH limits without secrets', T, function (file) {
  assert.ok(fs.existsSync(file), `${file} does not exist`);
  const text = fs.readFileSync(file, 'utf8');
  assert.match(text, /same SSH session/i, `${file} must state the keychain is unlocked in the same SSH session`);
  assert.match(text, /protected file/i, `${file} must state the password comes from a protected file`);
  assert.match(text, /(never|not|without)[^\n]*command line/i, `${file} must forbid putting the password on a command line`);
  assert.match(text, /(never|not|without)[^\n]*print/i, `${file} must forbid printing the password`);
  assert.match(text, /GUI/i, `${file} must note a locked keychain refuses signing without a GUI`);
  assert.match(text, /organizational unit/i, `${file} must mention finding the team id in the signing certificate organizational unit`);
  assert.match(text, /unavailable/i, `${file} must note an unavailable phone fails install while the build is fine`);
  assert.match(text, /Xcode[^\n]*sign-in|sign-in[^\n]*SSH/i, `${file} must note Xcode sign-in cannot be done over SSH`);
  assert.doesNotMatch(text, /unlock-keychain[^\n]*\s-p\s+\S/, `${file} must not contain a hardcoded keychain password`);
  assert.doesNotMatch(text, /\b(?=[A-Z0-9]{10}\b)(?=[A-Z0-9]*\d)[A-Z0-9]{10}\b/, `${file} must not contain a hardcoded Apple team id`);
});

Then(P + 'a project.yml fixture with targets prints {string} in build and no {string} line in review', T, function (prefix, forbiddenPrefix) {
  const b = this.runs.ymlBuild;
  assert.equal(b.status, 0, `build exit ${b.status}: stderr=${b.stderr}`);
  assert.equal(b.stderr, '', `build unexpected stderr: ${b.stderr}`);
  const line = b.stdout.split('\n').find((l) => l.startsWith(prefix));
  assert.ok(line, `build printed no line starting with ${JSON.stringify(prefix)}; stdout:\n${b.stdout}`);
  assert.ok(line.includes('security unlock-keychain'), `recipe line missing security unlock-keychain: ${line}`);

  const r = this.runs.ymlReview;
  assert.equal(r.status, 0, `review exit ${r.status}: stderr=${r.stderr}`);
  assert.equal(r.stderr, '', `review unexpected stderr: ${r.stderr}`);
  const forbidden = r.stdout.split('\n').filter((l) => l.startsWith(forbiddenPrefix));
  assert.deepEqual(forbidden, [], `review printed unexpected lines starting with ${JSON.stringify(forbiddenPrefix)}`);
});

Then(P + 'a project.pbxproj fixture prints {string} in build', T, function (prefix) {
  const b = this.runs.pbxBuild;
  assert.equal(b.status, 0, `pbxproj build exit ${b.status}: stderr=${b.stderr}`);
  assert.equal(b.stderr, '', `pbxproj build unexpected stderr: ${b.stderr}`);
  assert.ok(b.stdout.split('\n').some((l) => l.startsWith(prefix)), `pbxproj build printed no line starting with ${JSON.stringify(prefix)}; stdout:\n${b.stdout}`);
});

Then(P + 'a project.yml fixture without targets produces empty output in build', T, function () {
  const b = this.runs.ymlNoTargetsBuild;
  assert.equal(b.status, 0, `project.yml without targets exit ${b.status}: stderr=${b.stderr}`);
  assert.equal(b.stderr, '', `project.yml without targets unexpected stderr: ${b.stderr}`);
  assert.equal(b.stdout, '', `project.yml without targets should produce empty stdout; got:\n${b.stdout}`);
});

Then(P + 'a go.mod fixture does not print {string}', T, function (recipePrefix) {
  const b = this.runs.goBuild;
  assert.equal(b.status, 0, `go.mod build exit ${b.status}: stderr=${b.stderr}`);
  assert.equal(b.stderr, '', `go.mod build unexpected stderr: ${b.stderr}`);
  assert.ok(!b.stdout.includes(recipePrefix), `go.mod build unexpectedly printed ${JSON.stringify(recipePrefix)}`);
  assert.ok(b.stdout.split('\n').some((l) => /^GT\d+\./.test(l)), `go.mod build should still print Go rules; stdout:\n${b.stdout}`);
});

Then(P + 'a project.yml fixture with targets and an unrelated task omits {string}', T, function (recipePrefix) {
  const b = this.runs.ymlUnrelated;
  assert.equal(b.status, 0, `unrelated build exit ${b.status}: stderr=${b.stderr}`);
  assert.equal(b.stderr, '', `unrelated build unexpected stderr: ${b.stderr}`);
  assert.ok(!b.stdout.includes(recipePrefix), `unrelated build unexpectedly printed ${JSON.stringify(recipePrefix)}`);
});

Then(P + 'INDEX.tsv has a row for {string} with stack {string}, globs {string}, kind {string}, exact file byte size and keywords including {string}, {string}, {string}, {string}, {string} and {string}', T, function (file, stack, globs, kind, kw1, kw2, kw3, kw4, kw5, kw6) {
  const rows = indexRows().filter((r) => r[0] === file);
  assert.equal(rows.length, 1, `INDEX.tsv has ${rows.length} rows for ${file}`);
  const row = rows[0];
  assert.equal(row[1], stack, `${file} stack is ${row[1]}, want ${stack}`);
  assert.equal(row[2], globs, `${file} globs is ${row[2]}, want ${globs}`);
  assert.equal(row[5], kind, `${file} kind is ${row[5]}, want ${kind}`);
  const size = String(fs.statSync(file).size);
  assert.equal(row[4], size, `INDEX.tsv bytes for ${file} is ${row[4]}, want ${size}`);
  const keywords = row[3].split(',').map((k) => k.trim().toLowerCase());
  for (const kw of [kw1, kw2, kw3, kw4, kw5, kw6]) {
    assert.ok(keywords.includes(kw.toLowerCase()), `${file} keywords ${JSON.stringify(row[3])} missing ${JSON.stringify(kw)}`);
  }
});

Then(P + 'README.md lists the iOS route with project.yml targets and project.pbxproj', T, function () {
  const readme = fs.readFileSync('README.md', 'utf8');
  const routeRow = readme.split('\n').find((l) => /^\|\s*iOS\s*\|/i.test(l));
  assert.ok(routeRow, 'README.md route table is missing an iOS row');
  assert.ok(routeRow.includes('project.yml'), `README.md iOS route row must mention project.yml: ${routeRow}`);
  assert.ok(routeRow.includes('targets:'), `README.md iOS route row must mention targets:: ${routeRow}`);
  assert.ok(routeRow.includes('project.pbxproj'), `README.md iOS route row must mention project.pbxproj: ${routeRow}`);
});
