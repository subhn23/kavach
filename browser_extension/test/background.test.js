const test = require('node:test');
const assert = require('node:assert');
const fs = require('node:fs');
const vm = require('node:vm');

// Runs background.js against a stand-in for the browser.
function load(reply) {
  const listeners = {};
  const sent = [];
  const badges = [];
  const store = () => {
    const data = {};
    return {
      get: async (k) => (k in data ? { [k]: data[k] } : {}),
      set: async (o) => Object.assign(data, o),
      remove: async (k) => delete data[k],
    };
  };
  const on = (name) => ({ addListener: (f) => (listeners[name] = f) });
  const chrome = {
    runtime: {
      id: 'ext',
      onMessage: on('message'),
      sendNativeMessage: async (_, m) => (sent.push(m), reply(m)),
    },
    storage: { local: store(), session: store() },
    tabs: {
      query: async () => [{ id: 7, url: 'https://site.test/home' }],
      onRemoved: on('removed'),
      onUpdated: on('updated'),
    },
    action: { setBadgeText: async (b) => badges.push(b.text) },
  };
  vm.runInNewContext(fs.readFileSync(`${__dirname}/../background.js`, 'utf8'), {
    chrome, URL, Date, navigator: { userAgent: '' },
  });
  const page = { id: 'ext', frameId: 0, tab: { id: 7 }, url: 'https://site.test/login' };
  const settle = () => new Promise((r) => setImmediate(r));
  return {
    sent, badges, settle, listeners,
    async captured(username, password, sender = page) {
      listeners.message({ type: 'captured', username, password }, sender, () => {});
      await settle();
    },
    popup: (message, sender = { id: 'ext' }) =>
      new Promise((r) => {
        if (!listeners.message(message, sender, r)) r(undefined);
      }),
  };
}

const app = (m) =>
  m.type === 'check' ? { action: 'new', title: 'site.test' }
    : m.type === 'save' ? { saved: true } : { logins: [] };

test('a sign-in is offered for saving, with the address from the browser', async () => {
  const b = load(app);
  await b.captured('ann', 'pw');
  assert.deepStrictEqual(b.badges, ['+']);
  await b.popup({ type: 'save' });
  const save = b.sent.find((m) => m.type === 'save');
  assert.strictEqual(save.url, 'https://site.test/login');
  assert.strictEqual(save.password, 'pw');
});

test('a later click without a password keeps the offer', async () => {
  const b = load(app);
  await b.captured('ann', 'pw');
  await b.captured('someone', '');
  assert.strictEqual((await b.popup({ type: 'state' })).pending.username, 'ann');
});

test('the badge returns after the page moves on', async () => {
  const b = load(app);
  await b.captured('ann', 'pw');
  b.listeners.updated(7, { status: 'complete' });
  await b.settle();
  assert.deepStrictEqual(b.badges, ['+', '+']);
});

test('the name from the first step is used in the second', async () => {
  const b = load(app);
  await b.captured('ann', '');
  await b.captured('', 'pw');
  assert.strictEqual(b.sent.find((m) => m.type === 'check').username, 'ann');
});

test('a page cannot use the popup actions, nor frames report sign-ins', async () => {
  const b = load(app);
  const fromPage = { id: 'ext', tab: { id: 7 }, frameId: 0 };
  assert.strictEqual(await b.popup({ type: 'fill', id: '1' }, fromPage), undefined);
  await b.captured('ann', 'pw', { ...fromPage, frameId: 3, url: 'https://ad.test' });
  assert.deepStrictEqual(b.sent, []);
});
