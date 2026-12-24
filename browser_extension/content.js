// Fills the page when asked, and notices sign-ins so they can be saved.
// Only the top frame: an embedded frame never receives or reports a password.
(function () {
  const inputs = () => [...document.querySelectorAll('input')];

  function describe(list) {
    const forms = [...document.forms];
    return list.map((el) => ({
      type: el.type,
      autocomplete: (el.getAttribute('autocomplete') || '').toLowerCase(),
      name: el.name,
      id: el.id,
      value: el.value,
      form: forms.indexOf(el.form),
      visible:
        !el.disabled && !el.readOnly && el.getClientRects().length > 0 &&
        getComputedStyle(el).visibility !== 'hidden',
    }));
  }

  function put(el, value) {
    if (!el || !value) return false;
    const set = Object.getOwnPropertyDescriptor(HTMLInputElement.prototype, 'value').set;
    el.focus();
    set.call(el, value);
    el.dispatchEvent(new Event('input', { bubbles: true }));
    el.dispatchEvent(new Event('change', { bubbles: true }));
    return true;
  }

  chrome.runtime.onMessage.addListener((message, sender, reply) => {
    if (sender.id !== chrome.runtime.id || message.type !== 'fill') return;
    // The page may have moved on since the password was asked for.
    if (location.origin !== message.origin) return reply({ filled: false });
    const list = inputs();
    const picked = KavachForms.pickFields(describe(list));
    const done = [
      put(list[picked.username], message.username),
      put(list[picked.password], message.password),
      put(list[picked.otp], message.totp),
    ];
    reply({ filled: done.includes(true) });
  });

  let last = '';
  function report(event) {
    // Not for events a page script made up.
    if (!event.isTrusted) return;
    const found = KavachForms.captured(describe(inputs()));
    if (!found) return;
    const key = JSON.stringify(found);
    if (key === last) return;
    last = key;
    chrome.runtime.sendMessage({ type: 'captured', ...found }).catch(() => {});
  }

  if (window !== window.top) return;
  document.addEventListener('submit', report, true);
  document.addEventListener(
    'click',
    (e) => e.target.closest?.('button, input[type=submit], [role=button]') && report(e),
    true,
  );
  document.addEventListener('keydown', (e) => e.key === 'Enter' && report(e), true);
})();
