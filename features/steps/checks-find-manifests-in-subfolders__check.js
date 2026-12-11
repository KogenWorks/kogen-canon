'use strict';
const { Given, When, Then, After } = require('@cucumber/cucumber');
const assert = require('node:assert/strict');
const fs = require('node:fs');
const os = require('node:os');
const path = require('node:path');
const { spawnSync } = require('node:child_process');
const P = 'checks-find-manifests-in-subfolders: ';
const FINDING = /^[a-z][a-z0-9-]* \S+:\d+ \S/;
let binary;
function build() {
  if (!binary) {
    const dir = fs.mkdtempSync(path.join(os.tmpdir(), 'manifests-bin-'));
    binary = path.join(dir, 'kogen-canon');
    const r = spawnSync('go', ['build', '-o', binary, '.'], { encoding: 'utf8', timeout: 100000 });
    assert.equal(r.status, 0, `go build -o <tmp>/kogen-canon . failed (exit ${r.status}): ${r.stdout}${r.stderr}`);
  }
  return binary;
}
function describe(world) {
  return `\nexit ${world.result.status}\nstdout:\n${world.result.stdout}\nstderr:\n${world.result.stderr}`;
}
After(function () { if (this.repo) fs.rmSync(this.repo, { recursive: true, force: true }); });
Given(P + 'a repository file {string} containing:', function (name, text) {
  if (!this.repo) this.repo = fs.mkdtempSync(path.join(os.tmpdir(), 'manifests-repo-'));
  const file = path.join(this.repo, name);
  fs.mkdirSync(path.dirname(file), { recursive: true });
  fs.writeFileSync(file, text + '\n');
});
When(P + 'I run the check command on the repository', function () {
  this.result = spawnSync(build(), ['check', this.repo], { encoding: 'utf8', timeout: 20000 });
});
Then(P + 'the findings are exactly:', function (table) {
  const actual = this.result.stdout.split('\n').filter((l) => FINDING.test(l)).map((l) => l.replace(/^(\S+ \S+:\d+) .+$/, '$1')).sort();
  const expected = table.raw().map((row) => row[0]).sort();
  assert.deepEqual(actual, expected, `finding lines differ${describe(this)}`);
});
Then(P + 'the output contains the line {string}', function (line) {
  assert.ok(this.result.stdout.split('\n').includes(line), `missing line ${JSON.stringify(line)}${describe(this)}`);
});
Then(P + 'the output has no line starting with {string}', function (prefix) {
  const hits = this.result.stdout.split('\n').filter((l) => l.startsWith(prefix));
  assert.deepEqual(hits, [], `unexpected lines starting with ${JSON.stringify(prefix)}${describe(this)}`);
});
Then(P + 'the exit code is {int}', function (code) {
  assert.equal(this.result.status, code, `exit code${describe(this)}`);
});
Then(P + 'the project\'s configured checks pass', function () {
  const yaml = fs.readFileSync('.kogen/project.yaml', 'utf8');
  const section = yaml.split(/^\s*checks:\s*$/m)[1].split(/^\s*acceptance:/m)[0];
  const commands = [...section.matchAll(/^\s*run:\s*'(.*)'\s*$/gm)].map((m) => m[1].replace(/''/g, "'"));
  assert.ok(commands.length > 0, 'no checks found in .kogen/project.yaml');
  for (const command of commands) {
    const r = spawnSync('sh', ['-c', command], { cwd: process.cwd(), encoding: 'utf8', timeout: 100000 });
    assert.equal(r.status, 0, `configured check \`${command}\` failed (exit ${r.status}): ${r.stdout}${r.stderr}`);
  }
});
