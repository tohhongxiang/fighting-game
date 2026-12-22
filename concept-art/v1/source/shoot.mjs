import puppeteer from 'puppeteer-core'; import fs from 'node:fs'; import path from 'node:path';
const want = process.argv.slice(2), out = path.resolve('out'); fs.mkdirSync(out, { recursive: true });
const js = fs.readFileSync('bundle/scenes.js', 'utf8');
const all = { '01-jungle-fight': ['jungle', 1600, 900], '02-city-fight': ['city', 1600, 900], '03-hero': ['heroes', 1600, 900], '05-jungle-pixel': ['jungle', 1600, 900, { pixel: 3 }], ...Object.fromEntries(['rootback', 'ferryman', 'crane', 'clock', 'storm', 'duelist'].map((n) => ['04-boss-' + n, [n, 800, 800]])) };
const b = await puppeteer.launch({ executablePath: 'C:/Program Files/Google/Chrome/Application/chrome.exe', headless: true, args: ['--use-angle=d3d11', '--ignore-gpu-blocklist', '--enable-gpu'] });
const p = await b.newPage(); p.on('console', (m) => console.log('page:', m.text().slice(0, 300))); p.on('pageerror', (e) => console.log('ERR', e.message)); await p.setContent('<body></body>'); await p.addScriptTag({ content: js });
for (const [k, a] of Object.entries(all)) { if (want.length && !want.some((w) => k.includes(w))) continue; const t = Date.now(); try { const u = await p.evaluate((x) => window.shot(...x), a); fs.writeFileSync(`${out}/${k}.png`, Buffer.from(u.split(',')[1], 'base64')); console.log(k, Date.now() - t, 'ms'); } catch (e) { console.log(k, 'FAILED', e.message.slice(0, 400)); } }
await b.close();
