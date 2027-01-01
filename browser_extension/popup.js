// Text is only ever set as text: entry names come from the vault and the web.
const main = document.getElementById('main');
const send = (message) => chrome.runtime.sendMessage(message);

function el(tag, text, props = {}) {
  const node = Object.assign(document.createElement(tag), props);
  if (text) node.textContent = text;
  return node;
}

const button = (label, onclick, quiet) =>
  el('button', label, { onclick, className: quiet ? 'quiet' : '' });

const say = (text) => main.replaceChildren(el('p', text));

const PROBLEMS = {
  'not-installed': 'The Kavach helper is not installed. See docs/browser-extension.md.',
  unavailable: 'Open and unlock Kavach, and turn on Settings › Browsers.',
  locked: 'Unlock Kavach first.',
  insecure: 'Kavach fills only on secure (https) pages and local addresses.',
  refused: 'Pairing was refused.',
  reload: 'Reload this page, then try again.',
  'no-match': 'That login is for a different site.',
  expired: 'That sign-in is too old to save. Sign in again.',
};
const problem = (code) => PROBLEMS[code] || 'Something went wrong.';

function showCode(code) {
  say(`Switch to Kavach and allow the pairing if it shows ${code}.`);
}

function pair() {
  const [n] = crypto.getRandomValues(new Uint32Array(1));
  const code = String(n % 1000000).padStart(6, '0');
  showCode(code);
  send({ type: 'pair', code }).then((a) => (a.paired ? render() : say(problem(a.error))));
}

async function render() {
  const s = await send({ type: 'state' });
  if (s.pairing) return showCode(s.pairing);
  if (s.error === 'unpaired') {
    main.replaceChildren(
      el('p', 'Pair this browser with the Kavach app on this computer.'),
      button('Pair', pair),
    );
    return;
  }
  if (s.error) return say(problem(s.error));
  const rows = [];
  if (s.pending) {
    const row = el('div', '', { className: 'row' });
    const what = s.pending.action === 'update' ? 'Update password' : 'Save login';
    const label = el('div', `${what} for ${s.pending.title}?`);
    label.append(el('small', s.pending.username));
    row.append(
      label,
      button('Save', () => send({ type: 'save' }).then((a) => (a.error ? say(problem(a.error)) : render()))),
      button('No', () => send({ type: 'dismiss' }).then(render), true),
    );
    rows.push(row);
  }
  for (const login of s.logins) {
    const row = el('div', '', { className: 'row' });
    const label = el('div', login.title);
    label.append(el('small', login.username));
    row.append(label);
    if (login.hasTotp) {
      const copy = button('Code', async () => {
        const a = await send({ type: 'code', id: login.id });
        if (!a.totp) return say(problem(a.error));
        await navigator.clipboard.writeText(a.totp);
        copy.textContent = 'Copied';
      }, true);
      row.append(copy);
    }
    row.append(button('Fill', async () => {
      const a = await send({ type: 'fill', id: login.id });
      if (a.error) return say(problem(a.error));
      if (!a.filled) return say('No sign-in fields found on this page.');
      window.close();
    }));
    rows.push(row);
  }
  if (!s.logins.length) rows.push(el('p', `No logins saved for ${s.host}.`));
  main.replaceChildren(...rows);
}

render();
