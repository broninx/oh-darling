const { chromium } = require('playwright'), http = require('http'), fs = require('fs'), path = require('path'); const site = process.argv[2] || 'site';
const type = { '.html': 'text/html', '.js': 'text/javascript', '.css': 'text/css', '.json': 'application/json' };
const blobs = {}; const s = http.createServer((q, r) => { const u = decodeURIComponent(q.url.split('?')[0]); if (u.startsWith('/_blob/')) { r.writeHead(200, { 'content-type': 'image/png' }); return r.end(fs.readFileSync('/tmp/ref.png')); } fs.readFile(path.join(site, u.replace(/\/$/, '/index.html')), (e, b) => { r.writeHead(e ? 404 : 200, { 'content-type': type[path.extname(u)] || 'text/html' }); r.end(b); }); });
const mock = () => { // a small copy of the claude capabilities
  const D = globalThis.D = {}, subs = [], snap = (c) => ({ metadata: { fromCache: false }, docs: Object.entries(D).filter(([k]) => k.startsWith(c + '/')).map(([k, v]) => ({ id: k.split('/')[1], data: () => Object.freeze(structuredClone(v)) })) }), fire = globalThis.fire = () => subs.forEach(([c, f]) => f(snap(c)));
  const db = { collection: (c) => ({ onSnapshot: (f) => { subs.push([c, f]); setTimeout(() => f(snap(c)), 50); } }), doc: (k) => ({ set: async (v) => { D[k] = structuredClone(v); setTimeout(fire, 20); }, delete: async () => { delete D[k]; setTimeout(fire, 20); } }) };
  globalThis.S = []; globalThis.claude = { use: async (n) => ({ db, assets: { upload: async (b) => ({ id: 'b' + b.size }), delete: async () => {} }, comments: { canSendToClaude: async () => globalThis.NOCLAUDE ? 'no_session' : 'available', anchorFor: async () => ({ path: 'x', x: 0, y: 0 }), sendToClaude: async (m) => { S.push(m); return {}; } } })[n] || null };
};
let n = 0, bad = 0; const ok = (t, v) => { n++; if (!v) { bad++; console.log('FAIL', t); } };
s.listen(0, async () => {
  const b = await chromium.launch({ args: ['--use-gl=angle', '--use-angle=swiftshader', '--enable-unsafe-swiftshader'] }), url = `http://localhost:${s.address().port}/`, errs = [];
  const c = await b.newContext({ viewport: { width: 1360, height: 820 } }); const p = await c.newPage(); p.on('pageerror', (e) => errs.push(e.message)); p.on('console', (m) => m.type() === 'error' && errs.push(m.text())); await p.addInitScript(mock); await p.goto(url); await p.waitForSelector('#grid .card');
  const idle = (t = 900) => p.waitForTimeout(t), shot = (f) => p.screenshot({ path: `/tmp/s_${f}.png` });


  await p.fill('#q','fountain'); await p.click('[data-id=fountain]'); await idle(2500); ok('play button', await p.locator('#tools button[title^="Play or stop"]').count()===1); const a=await p.locator('#canvas').screenshot(); await idle(400); const b2=await p.locator('#canvas').screenshot(); ok('moves', !a.equals(b2)); await shot('fount');
  await p.click('#tools button[title^="Play or stop"]'); await idle(500); const c1=await p.locator('#canvas').screenshot(); await idle(500); ok('stops', c1.equals(await p.locator('#canvas').screenshot()));
  await p.keyboard.press('b'); await p.click('#pop .it >> nth=0'); await idle(1500); await p.fill('#q','bench'); await p.click('[data-id=bench]'); await idle(1200); ok('no play button', await p.locator('#tools button[title^="Play or stop"]').count()===0);
  console.log(n,'checks',bad,'bad',errs); await b.close(); s.close(); });
