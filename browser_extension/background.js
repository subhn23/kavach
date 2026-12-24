// Talks to the Kavach app. The page's address always comes from the browser,
// never from the page itself.
const HOST = 'dev.kavach.host';
const KEEP = 5 * 60 * 1000;

async function native(message) {
  try {
    return await chrome.runtime.sendNativeMessage(HOST, message);
  } catch (_) {
    return { error: 'not-installed' };
  }
}

async function ask(message) {
  const { token = '' } = await chrome.storage.local.get('token');
  return native({ ...message, token });
}

const activeTab = async () =>
  (await chrome.tabs.query({ active: true, currentWindow: true }))[0];

// Captured sign-ins live in memory only, for a few minutes.
async function remembered(tabId) {
  const key = `tab${tabId}`;
  const found = (await chrome.storage.session.get(key))[key];
  return found && Date.now() - found.at < KEEP ? found : null;
}

const remember = (tabId, value) =>
  chrome.storage.session.set({ [`tab${tabId}`]: { ...value, at: Date.now() } });

async function forget(tabId) {
  await chrome.storage.session.remove(`tab${tabId}`);
  await chrome.action.setBadgeText({ tabId, text: '' }).catch(() => {});
}

async function onCaptured(message, sender) {
  const tabId = sender.tab.id;
  const before = await remembered(tabId);
  // Not to be lost to a later click that has no password in it.
  if (!message.password && before?.action) return;
  const origin = new URL(sender.url).origin;
  // Two-step sign-ins send the name first, on its own.
  const username =
    message.username || (before && before.origin === origin ? before.username : '');
  const entry = { origin, url: sender.url, username, password: message.password };
  await remember(tabId, entry);
  if (!entry.password) return;
  const answer = await ask({ type: 'check', url: entry.url, username, password: entry.password });
  if (answer.action !== 'new' && answer.action !== 'update') return forget(tabId);
  await remember(tabId, { ...entry, action: answer.action, title: answer.title });
  await chrome.action.setBadgeText({ tabId, text: '+' });
}

const actions = {
  async state() {
    const tab = await activeTab();
    const { pairing } = await chrome.storage.session.get('pairing');
    const answer = await ask({ type: 'logins', url: tab.url || '' });
    const pending = await remembered(tab.id);
    return {
      ...answer,
      pairing: pairing && Date.now() - pairing.at < 2 * 60 * 1000 ? pairing.code : undefined,
      host: tab.url ? new URL(tab.url).hostname : '',
      pending: pending?.action && {
        action: pending.action,
        title: pending.title,
        username: pending.username,
      },
    };
  },

  async pair({ code }) {
    await chrome.storage.session.set({ pairing: { code, at: Date.now() } });
    const edge = navigator.userAgent.includes('Edg/');
    const answer = await native({ type: 'pair', name: edge ? 'Edge' : 'Chrome', code });
    if (answer.token) await chrome.storage.local.set({ token: answer.token });
    await chrome.storage.session.remove('pairing');
    return answer.token ? { paired: true } : answer;
  },

  async fill({ id }) {
    const tab = await activeTab();
    const secret = await ask({ type: 'secret', url: tab.url, id });
    if (secret.error) return secret;
    try {
      return await chrome.tabs.sendMessage(
        tab.id,
        { type: 'fill', origin: new URL(tab.url).origin, ...secret },
        { frameId: 0 },
      );
    } catch (_) {
      return { error: 'reload' };
    }
  },

  async code({ id }) {
    const tab = await activeTab();
    const secret = await ask({ type: 'secret', url: tab.url, id });
    return secret.error ? secret : { totp: secret.totp };
  },

  async save() {
    const tab = await activeTab();
    const p = await remembered(tab.id);
    if (!p) return { error: 'expired' };
    const answer = await ask({
      type: 'save', url: p.url, username: p.username, password: p.password,
    });
    if (!answer.error) await forget(tab.id);
    return answer;
  },

  async dismiss() {
    await forget((await activeTab()).id);
    return {};
  },
};

chrome.runtime.onMessage.addListener((message, sender, reply) => {
  if (sender.id !== chrome.runtime.id) return;
  if (message.type === 'captured') {
    if (sender.tab && sender.frameId === 0) onCaptured(message, sender);
    return;
  }
  // Everything else is for the popup only, never for a content script.
  if (sender.tab || !Object.hasOwn(actions, message.type)) return;
  actions[message.type](message).then(reply, () => reply({ error: 'failed' }));
  return true;
});

// The browser clears a tab's badge when the page changes, as it does after
// signing in.
chrome.tabs.onUpdated.addListener(async (tabId, change) => {
  if (change.status !== 'complete') return;
  if ((await remembered(tabId))?.action) {
    await chrome.action.setBadgeText({ tabId, text: '+' });
  }
});

chrome.tabs.onRemoved.addListener((tabId) => forget(tabId));
