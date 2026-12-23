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

  await p.fill('#q','town'); await p.click('[data-id=town_streets]'); await p.waitForFunction("document.querySelector('#empty').textContent===''"); await idle(2500); await shot('town');
  await p.click('#tools button[title^="Add a mark"]'); await p.mouse.click(700,420); await idle(400); await p.keyboard.type('line broken'); await p.mouse.click(620,460); await idle(600); await shot('town2');
  const m = await p.evaluate(()=>D['reviews/town_streets'].marks); console.log(JSON.stringify(m)); ok('two marks', m.length===2);
  await p.keyboard.press('Escape'); await p.keyboard.press('Escape');
  await p.fill('#q', 'armchair'); await p.click('[data-id=armchair_reading]'); await idle(1500);
  await p.check('#f-use'); await p.fill('#f-does','sit'); await idle(900); ok('use', await p.evaluate(()=>{const r=D['reviews/armchair_reading'];return r.use.range===6&&r.use.does==='sit'&&!r.status}));
  await p.fill('#q',''); await p.selectOption('#f-cat','*use'); await idle(200); ok('category', await p.locator('#grid .card').count()===1);
  await p.click('#f-tags'); await p.click('#pop .tick:has-text("Shape")'); await p.click('#pop .tick:has-text("Colour")'); await shot('tags'); await p.keyboard.press('Escape'); await p.fill('#f-change','abc'); await idle();
  ok('tags', await p.evaluate(()=>D['reviews/armchair_reading'].tags.length===2)); await p.click('#reset'); await idle(); ok('reset', await p.evaluate(()=>{const r=D['reviews/armchair_reading'];return !r.tags&&!r.change&&!r.status&&r.use.does==='sit'}));
  await p.click('text=Undo reset'); await idle(); ok('undo', await p.evaluate(()=>{const r=D['reviews/armchair_reading'];return r.tags.length===2&&r.change==='abc'&&r.status==='draft'})); 
  await p.click('[data-v=reqs]'); await idle(300); await shot('reqs2'); await p.click('text=Send the list'); await idle(); ok('sent list', await p.evaluate(()=>S.length===1));
  console.log(n, 'checks', bad, 'bad', errs); await b.close(); s.close(); });
