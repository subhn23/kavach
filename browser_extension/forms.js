// Which inputs on a page are the sign-in fields. Works on plain descriptions of
// the inputs so it can be tested without a browser.
(function () {
  const TEXT = ['text', 'email', 'tel', ''];
  const NAMED = /user|login|email|e-mail|account/i;
  const OTP = /otp|totp|2fa|mfa|one.?time/i;
  const says = (f, pattern) => pattern.test(f.name) || pattern.test(f.id);

  function pickFields(fields) {
    const seen = fields.map((f, i) => ({ ...f, i })).filter((f) => f.visible);
    const passwords = seen.filter((f) => f.type === 'password');
    const password =
      passwords.find((f) => f.autocomplete.includes('current-password')) ||
      passwords.find((f) => !f.autocomplete.includes('new-password')) ||
      passwords[0];
    const otp = seen.find(
      (f) => f.type !== 'password' &&
        (f.autocomplete.includes('one-time-code') || says(f, OTP)),
    );
    const texts = seen.filter((f) => TEXT.includes(f.type) && f !== otp);
    const marked = (f) =>
      f.autocomplete.includes('username') || f.autocomplete.includes('email');
    let username;
    if (password) {
      const before = texts.filter((f) => f.form === password.form && f.i < password.i);
      username = before.find(marked) || before[before.length - 1];
    } else {
      username = texts.find(marked) || texts.find((f) => f.type === 'email' || says(f, NAMED));
    }
    const at = (f) => (f ? f.i : -1);
    return { username: at(username), password: at(password), otp: at(otp) };
  }

  /** What the user submitted: the new password when they are changing it. */
  function captured(fields) {
    const picked = pickFields(fields);
    const passwords = fields.filter((f) => f.visible && f.type === 'password' && f.value);
    const fresh =
      passwords.find((f) => f.autocomplete.includes('new-password')) ||
      // Old, new, confirm.
      (passwords.length > 1
        ? passwords.find((f, i) => passwords.some((g, j) => i !== j && g.value === f.value))
        : undefined);
    const password = fresh ? fresh.value : passwords[0]?.value || '';
    const username = picked.username < 0 ? '' : fields[picked.username].value;
    return password || username ? { username, password } : null;
  }

  const api = { pickFields, captured };
  if (typeof module !== 'undefined') module.exports = api;
  else globalThis.KavachForms = api;
})();
