// Usage: bun build scenes.js --outdir bundle --target browser --format iife && node shoot.mjs [name...]
import puppeteer from 'puppeteer-core'; import fs from 'node:fs';
const want = process.argv.slice(2), names = ['talos', 'climb', 'hydra', 'medusa', 'minotaur', 'scylla', 'typhon'];
fs.mkdirSync('out', { recursive: true });
const b = await puppeteer.launch({ executablePath: 'C:/Program Files/Google/Chrome/Application/chrome.exe', headless: true, args: ['--use-angle=d3d11', '--ignore-gpu-blocklist', '--enable-gpu'] });
const p = await b.newPage(); p.on('console', (m) => console.log('page:', m.text().slice(0, 300))); p.on('pageerror', (e) => console.log('ERR', e.message)); await p.setContent('<body></body>'); await p.addScriptTag({ content: fs.readFileSync('bundle/scenes.js', 'utf8') });
for (const [i, n] of names.entries()) { if (want.length && !want.includes(n)) continue; try { const u = await p.evaluate((x) => window.shot(x, 1600, 900, { line: 2.6 }), n); fs.writeFileSync(`out/0${i + 1}-${n}.png`, Buffer.from(u.split(',')[1], 'base64')); console.log(n, JSON.stringify(await p.evaluate((x) => window.stat(x, 800, 450), n))); } catch (e) { console.log(n, 'FAILED', e.message.slice(0, 500)); } }
await b.close();
