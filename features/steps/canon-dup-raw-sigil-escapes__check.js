'use strict';

const { Given, When, Then } = require('@cucumber/cucumber');
const { normalize, check, expectResult } = require('./canon-dup-raw-sigil-escapes__driver/observe.cjs');

const prefix = 'canon-dup-raw-sigil-escapes: ';
const compilation = { timeout: -1 };

Given(prefix + 'this Elixir source:', function (source) {
  this.source = source;
});

When(prefix + 'I normalize the Elixir source', compilation, function () {
  this.observed = normalize(this.source);
});

Then(prefix + 'the numbered normalized lines are exactly:', function (expected) {
  expectResult('normalizedLines', this.observed, 0, expected + '\n');
});

Given(prefix + 'a Mix fixture with these six-line Elixir blocks:', function (table) {
  this.blocks = table.hashes();
});

When(prefix + 'I run the built checker on the fixture', compilation, function () {
  this.observed = check(this.blocks);
});

Then(prefix + 'the check exits {int} and writes exactly:', function (status, expected) {
  expectResult('kogen-canon check', this.observed, status, expected + '\n');
});
