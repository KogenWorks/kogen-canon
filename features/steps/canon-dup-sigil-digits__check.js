const { Given, When, Then } = require('@cucumber/cucumber');
const { execFileSync, spawnSync } = require('node:child_process');
const { mkdirSync, mkdtempSync, rmSync, writeFileSync } = require('node:fs');
const { tmpdir } = require('node:os');
const { join } = require('node:path');
const { assertResult } = require('./canon-dup-sigil-digits__driver/result.cjs');

const prefix = 'canon-dup-sigil-digits: ';

Given(prefix + 'these Elixir assignment values in a.ex and b.ex:', function (values) {
  this.sigilValues = values.split('\n');
});

When(prefix + 'I run the built checker on the Elixir pair', { timeout: -1 }, function () {
  const dir = mkdtempSync(join(tmpdir(), 'canon-sigil-digits-'));
  try {
    const root = join(dir, 'sample');
    const bin = join(dir, 'kogen-canon');
    mkdirSync(root);
    writeFileSync(join(root, 'mix.exs'), '');
    for (const [index, name] of ['a.ex', 'b.ex'].entries()) {
      writeFileSync(join(root, name), `# fixture\nx = 1\ny = 2\nz = 3\nw = ${this.sigilValues[index]}\nu = 4\nv = 5\n`);
    }
    execFileSync('go', ['build', '-o', bin, '.'], { stdio: 'pipe' });
    const { error, status, signal, stdout, stderr } = spawnSync(bin, ['check', root], { encoding: 'utf8' });
    if (error) throw error;
    this.checkResult = { status, signal, stdout, stderr };
  } finally {
    rmSync(dir, { recursive: true, force: true });
  }
});

Then(prefix + 'the check exits {int} and writes:', function (status, stdout) {
  assertResult(this.checkResult, status, stdout + '\n');
});
