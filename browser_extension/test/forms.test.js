const test = require('node:test');
const assert = require('node:assert');
const { pickFields, captured } = require('../forms.js');

const field = (type, more = {}) => ({
  type, autocomplete: '', name: '', id: '', value: '', form: 0, visible: true, ...more,
});

test('a plain sign-in form', () => {
  const f = [field('text', { name: 'login' }), field('password')];
  assert.deepStrictEqual(pickFields(f), { username: 0, password: 1, otp: -1 });
});

test('the username is the field before the password, in the same form', () => {
  const f = [
    field('text', { name: 'search', form: 1 }),
    field('email'),
    field('password'),
  ];
  assert.strictEqual(pickFields(f).username, 1);
});

test('hidden fields are ignored', () => {
  const f = [field('password', { visible: false }), field('text'), field('password')];
  assert.strictEqual(pickFields(f).password, 2);
});

test('first step of a two-step sign-in', () => {
  const f = [field('text', { name: 'q' }), field('email', { autocomplete: 'username' })];
  assert.deepStrictEqual(pickFields(f), { username: 1, password: -1, otp: -1 });
  assert.strictEqual(pickFields([field('text', { name: 'q' })]).username, -1);
});

test('one-time code field', () => {
  assert.strictEqual(pickFields([field('text', { autocomplete: 'one-time-code' })]).otp, 0);
  assert.strictEqual(pickFields([field('tel', { name: 'totp' })]).otp, 0);
});

test('captures what was typed', () => {
  const f = [field('text', { value: 'ann' }), field('password', { value: 'pw' })];
  assert.deepStrictEqual(captured(f), { username: 'ann', password: 'pw' });
});

test('a password change captures the new password', () => {
  const marked = [
    field('password', { value: 'old', autocomplete: 'current-password' }),
    field('password', { value: 'new1', autocomplete: 'new-password' }),
  ];
  assert.strictEqual(captured(marked).password, 'new1');
  const unmarked = ['old', 'new2', 'new2'].map((value) => field('password', { value }));
  assert.strictEqual(captured(unmarked).password, 'new2');
});

test('nothing typed, nothing captured', () => {
  assert.strictEqual(captured([field('text'), field('password')]), null);
});
