'use strict';
const { Given, When, Then, After } = require('@cucumber/cucumber');
const assert = require('node:assert/strict');
const fs = require('node:fs');
const os = require('node:os');
const path = require('node:path');
const { spawnSync } = require('node:child_process');

const prefix = 'canon-elixir-env-word-boundary: ';

function assertCheck(result, status, output) {
  if (result.error) throw result.error;
  assert.deepEqual({
    status: result.status,
    stderr: result.stderr,
    lines: result.stdout.split('\n').filter(line => /^elixir-env-in-lib[ :]/.test(line)),
  }, { status, stderr: '', lines: output.split('\n') }, 'got checker result; want expected exit, empty stderr and exact environment output');
}

exports.assertCheck = assertCheck;

Given(prefix + 'lib\\/worker.ex contains:', function (source) {
  this.envBoundaryDir = fs.mkdtempSync(path.join(os.tmpdir(), 'canon-env-boundary-'));
  this.envBoundaryRepo = path.join(this.envBoundaryDir, 'repo');
  fs.mkdirSync(path.join(this.envBoundaryRepo, 'lib'), { recursive: true });
  fs.writeFileSync(path.join(this.envBoundaryRepo, 'mix.exs'), '');
  fs.writeFileSync(path.join(this.envBoundaryRepo, 'lib', 'worker.ex'), source + '\n');
});

When(prefix + 'I check the repository', function () {
  const binary = path.join(this.envBoundaryDir, 'kogen-canon');
  const build = spawnSync('go', ['build', '-o', binary, '.'], { encoding: 'utf8' });
  if (build.error) throw build.error;
  assert.equal(build.status, 0, `go build: got ${build.status}, want 0\n${build.stdout}${build.stderr}`);
  this.envBoundaryResult = spawnSync(binary, ['check', this.envBoundaryRepo], { encoding: 'utf8' });
});

Then(prefix + 'the checker exits {int} with this environment output:', function (status, output) {
  assertCheck(this.envBoundaryResult, status, output);
});

After(function () {
  if (this.envBoundaryDir) fs.rmSync(this.envBoundaryDir, { recursive: true, force: true });
});
