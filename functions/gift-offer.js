// The paywall's gift: email -> code -> terms -> five minutes at the gift price.
// The app shows the gift only while this answers 'ok' to 'status', so turning email off hides the gift.
// Plain JavaScript with module.exports: the self-hosted server runs functions that way.

const json = (body, status = 200) =>
  new Response(JSON.stringify(body), { status, headers: { 'Content-Type': 'application/json' } });

const hash = async (text) =>
  [...new Uint8Array(await crypto.subtle.digest('SHA-256', new TextEncoder().encode(text)))]
    .map((b) => b.toString(16).padStart(2, '0')).join('');

function newCode() {
  const box = new Uint32Array(1);
  do crypto.getRandomValues(box); while (box[0] >= 4294000000); // keeps every code equally likely
  return String(box[0] % 1000000).padStart(6, '0');
}

const key = Deno.env.get('API_KEY');
const base = Deno.env.get('INSFORGE_INTERNAL_URL') || Deno.env.get('INSFORGE_BASE_URL');

async function api(method, path, body) {
  const answer = await fetch(base + path, {
    method,
    headers: { Authorization: `Bearer ${key}`, 'Content-Type': 'application/json' },
    body: body && JSON.stringify(body),
    signal: AbortSignal.timeout(15000),
  });
  if (!answer.ok) throw new Error(`${path} ${answer.status}`);
  return await answer.json();
}

const call = (name, args) => api('POST', `/api/database/rpc/${name}`, args);

const mail = (to, code) => api('POST', '/api/email/send-raw', {
  to, subject: `${code} is your Bunny Plate code`,
  html: `<p>Your code to open your Bunny Plate gift:</p><p style="font-size:32px;font-weight:bold;letter-spacing:6px">${code}</p><p>It works for 10 minutes. If you didn't ask for it, ignore this email.</p>`,
});

// The admin dashboard can switch the gift off (feature flag "gift_offer") or pause it with maintenance mode.
// If that check itself can't be made, the gift carries on as before rather than disappearing by accident.
async function switchedOn() {
  try { return (await call('feature_on', { p_key: 'gift_offer' })) !== false; } catch { return true; }
}

async function handle(req) {
  if (req.method !== 'POST') return json({ result: 'bad' }, 405);
  const body = (await req.json().catch(() => null)) || {};
  const text = (v) => (typeof v === 'string' ? v.trim() : '');
  // 'off' to "status" hides the gift in the app; to anything else it stops a gift that was already open.
  if (!(await switchedOn())) return json({ result: 'off' });
  if (body.action === 'status') {
    const smtp = await api('GET', '/api/auth/smtp-config');
    return json({ result: smtp.enabled === true ? 'ok' : 'off' });
  }

  const email = text(body.email).toLowerCase();
  if (email.length > 254 || !/^[^\s@<>",;]+@[^\s@<>",;]+\.[^\s@<>",;]{2,}$/.test(email)) return json({ result: 'email' });
  const codeHash = (code) => hash(`${key}:${email}:${code}`);

  if (body.action === 'send') {
    const code = newCode();
    const p_hash = await codeHash(code);
    const result = await call('gift_send', { p_email: email, p_hash });
    if (result === 'ok') {
      try { await mail(email, code); } catch (error) {
        await call('gift_unsend', { p_email: email, p_hash });
        throw error;
      }
    }
    return json({ result });
  }
  if (body.action === 'verify') {
    const token = crypto.randomUUID();
    const result = await call('gift_verify', { p_email: email, p_hash: await codeHash(text(body.code)), p_token_hash: await hash(token) });
    return json(result === 'ok' ? { result, token } : { result });
  }
  if (body.action === 'claim') {
    const seconds = Number(await call('gift_claim', { p_email: email, p_token_hash: await hash(text(body.token)) }));
    if (!(seconds >= 0)) return json({ result: 'expired' });
    return json(seconds === 0 ? { result: 'used' } : { result: 'ok', seconds });
  }
  return json({ result: 'bad' }, 400);
}

module.exports = async function (req) {
  try {
    return await handle(req);
  } catch (error) {
    console.error('gift-offer', error.message); // a path and a status only, never the address or the code
    return json({ result: 'down' }, 500);
  }
};
