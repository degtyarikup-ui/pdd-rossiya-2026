const assert = require('node:assert/strict');
const test = require('node:test');
const {readFileSync} = require('node:fs');
const vm = require('node:vm');

const entry = readFileSync(__dirname + '/checkout_entry.js', 'utf8');
function load(search, hash = '', pending) {
  const source = {dataset: {checkout: 'checkout.js', previous: 'existing.js', app: 'app.js', school: 'school.js'}};
  let result;
  vm.runInNewContext(entry, {
    URLSearchParams,
    location: {search, hash},
    sessionStorage: {getItem: name => name === 'pdd_web_oauth_pending' ? JSON.stringify(pending) : null},
    document: {currentScript: source, createElement: () => ({dataset:{}}), head: {appendChild: s => {result = s;}}},
  });
  return result;
}

test('only explicit SBP and a matching checkout tab load the payment bundle', () => {
  assert.equal(load('?checkout=sbp&tier=monthly').src, 'checkout.js');
  assert.equal(load('?oauth=2', '#pdd-oauth=sample', {checkoutTier: 'sixMonths'}).src, 'checkout.js');
  assert.equal(load('?oauth=2', '#pdd-oauth=sample', {checkoutTier: 'invalid'}).src, 'existing.js');
  assert.equal(load('?checkout_tier=sixMonths', '#pdd-oauth=sample').src, 'existing.js');
  assert.equal(load('', '', {checkoutTier:'monthly'}).src, 'existing.js');
});
test('ordinary visits and school login retain their existing entry points', () => {
  for (const query of ['', '?school_group=my', '?school_login=sample']) {
    const result = load(query);
    assert.equal(result.src, 'existing.js');
    assert.equal(result.dataset.app, 'app.js');
    assert.equal(result.dataset.school, 'school.js');
  }
});
