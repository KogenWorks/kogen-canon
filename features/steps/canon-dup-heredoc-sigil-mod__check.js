'use strict';
const { Given, When, Then } = require('@cucumber/cucumber');
const { normalize, check, expectResult } = require('./canon-dup-heredoc-sigil-mod__driver/observe.cjs');

const prefix = 'canon-dup-heredoc-sigil-mod: ';

Given(prefix + 'this Elixir source:', function (source) {
  this.source = source;
});

Given(prefix + 'this shared source after two different heredoc sigils:', function (source) {
  this.sources = ['~w"""\n  foo\n  """a\n', '~r"""\n  bar\n  """i\n'].map(head => head + source);
});

When(prefix + 'I normalize the source', { timeout: -1 }, function () {
  this.result = normalize(this.source);
});

When(prefix + 'I check the Mix repository', { timeout: -1 }, function () {
  this.result = check(this.sources);
});

Then(prefix + 'the numbered normalized lines are exactly:', function (output) {
  expectResult(this.result, 0, output);
});

Then(prefix + 'check exits {int} with exactly this output:', function (status, output) {
  expectResult(this.result, status, output);
});
