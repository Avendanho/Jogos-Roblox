/**
 * Uploads all 18 V2 hand-painted kitchen textures, portal vortex swirls, feathered sunbeam shafts,
 * and crisp HUD icon PNGs from assets/stylized_textures_v2/ to Roblox Open Cloud!
 */
const fs = require('fs');
const path = require('path');

const DIR = path.resolve('assets/stylized_textures_v2');
const IDS_PATH = path.join(DIR, 'decal_ids_v2.json');
const sleep = (ms) => new Promise((r) => setTimeout(r, ms));

function loadApiKey() {
  if (process.env.ROBLOX_API_KEY) return process.env.ROBLOX_API_KEY.trim();
  if (fs.existsSync('test_key.txt')) return fs.readFileSync('test_key.txt', 'utf8').trim();
  throw new Error('ROBLOX_API_KEY or test_key.txt required.');
}

async function introspect(apiKey) {
  const res = await fetch('https://apis.roblox.com/api-keys/v1/introspect', {
    method: 'POST',
    headers: { 'Content-Type': 'application/json' },
    body: JSON.stringify({ apiKey }),
  });
  const data = await res.json();
  if (!res.ok || !data.enabled || data.expired) throw new Error('API key invalid');
  return String(data.authorizedUserId);
}

async function uploadDecal(apiKey, userId, name, pngPath) {
  const buf = fs.readFileSync(pngPath);
  const reqPayload = {
    assetType: 'Decal',
    displayName: ('DDTF_V2_' + name).replace(/[^a-zA-Z0-9 _-]/g, '_').slice(0, 50),
    description: 'DDTF V2 Stylized Texture / Portal Swirl / HUD Icon: ' + name,
    creationContext: { creator: { userId } },
  };
  const form = new FormData();
  form.append('request', JSON.stringify(reqPayload));
  form.append('fileContent', new Blob([buf], { type: 'image/png' }), path.basename(pngPath));

  for (let attempt = 1; attempt <= 5; attempt++) {
    const res = await fetch('https://apis.roblox.com/assets/v1/assets', {
      method: 'POST',
      headers: { 'x-api-key': apiKey },
      body: form,
    });
    const text = await res.text();
    let parsed = {};
    try { parsed = JSON.parse(text); } catch { parsed = { raw: text }; }
    if (res.status === 429 || res.status >= 500) { await sleep(1500 * attempt); continue; }
    if (!res.ok) throw new Error(`HTTP ${res.status}: ${text}`);
    if (parsed.done && parsed.response && parsed.response.assetId) return String(parsed.response.assetId);
    const opPath = parsed.path || (parsed.operationId ? `operations/${parsed.operationId}` : null);
    if (!opPath) throw new Error('No opPath: ' + text);
    const clean = opPath.startsWith('assets/v1/') ? opPath : `assets/v1/${opPath.replace(/^\/+/, '')}`;
    const pollUrl = `https://apis.roblox.com/${clean}`;
    const deadline = Date.now() + 90000;
    while (Date.now() < deadline) {
      await sleep(1400);
      const pr = await fetch(pollUrl, { headers: { 'x-api-key': apiKey } });
      if (pr.status === 429 || pr.status >= 500) { await sleep(2000); continue; }
      const op = await pr.json();
      if (op.done) {
        if (op.error) throw new Error('Rejected: ' + JSON.stringify(op.error));
        const id = op.response && (op.response.assetId || op.response.id);
        if (!id) throw new Error('No assetId');
        return String(id);
      }
    }
    throw new Error('Timeout ' + opPath);
  }
  throw new Error('Max retries for ' + name);
}

async function main() {
  const apiKey = loadApiKey();
  const userId = await introspect(apiKey);
  const files = fs.readdirSync(DIR).filter((f) => f.endsWith('.png')).sort();
  const ids = fs.existsSync(IDS_PATH) ? JSON.parse(fs.readFileSync(IDS_PATH, 'utf8')) : {};
  const pending = files.filter((f) => !ids[path.basename(f, '.png')]);
  console.log(`V2 Texture/Icon uploader: userId=${userId}, total=${files.length}, pending=${pending.length}`);

  let done = 0;
  let failed = 0;
  let cursor = 0;
  async function worker() {
    while (cursor < pending.length) {
      const f = pending[cursor++];
      const key = path.basename(f, '.png');
      try {
        const assetId = await uploadDecal(apiKey, userId, key, path.join(DIR, f));
        ids[key] = assetId;
        done++;
        fs.writeFileSync(IDS_PATH, JSON.stringify(ids, null, 2), 'utf8');
        console.log(`[${done}/${pending.length}] OK ${key} -> decal://${assetId}`);
      } catch (e) {
        failed++;
        console.error(`[FAIL] ${key}: ${e.message}`);
      }
      await sleep(300);
    }
  }
  await Promise.all(Array.from({ length: 4 }, () => worker()));
  console.log(`FINISHED: uploaded=${done}, failed=${failed}, total=${Object.keys(ids).length}`);
  if (failed > 0) process.exitCode = 1;
}

main().catch((e) => { console.error(e); process.exit(1); });
