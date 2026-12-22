import puppeteer from 'puppeteer-core'; import fs from 'node:fs'; import path from 'node:path';
const DL = '../dl', OUT = process.argv[2]; for (const d of ['hero', 'city', 'talos', 'audio', 'fx', 'fonts']) fs.mkdirSync(`${OUT}/${d}`, { recursive: true });
const b = await puppeteer.launch({ executablePath: 'C:/Program Files/Google/Chrome/Application/chrome.exe', headless: true }); const p = await b.newPage(); p.on('pageerror', (e) => console.log('ERR', e.message)); await p.setContent('<body></body>'); await p.addScriptTag({ content: fs.readFileSync('audio.js', 'utf8') });
const find = {}; const walk = (d) => fs.readdirSync(d, { withFileTypes: true }).forEach((e) => (e.isDirectory() ? walk(d + '/' + e.name) : (find[path.parse(e.name).name] = d + '/' + e.name))); ['x_sfx1', 'x_sfx2', 'x_metalwood', 'x_kimpact'].forEach((d) => walk(`${DL}/${d}`)); for (const n of ['bong1', 'thud2', 'distant']) find[n] = `${DL}/raw/${n}.wav`;
const S = {
  heavy: [2.0, [['impactPunch_heavy_000', 0.42, 1.5], ['impactMetal_heavy_001', 0.38, 1.1], ['impactBell_heavy_001', 0.4, 0.8], ['metal_slam_01', 0.5, 0.9], ['distant', 1.05, 1.1], ['impactMining_001', 0.45, 0.9, 0.01], ['sfx100v2_stones_01', 0.75, 0.6, 0.18]], [[150, 27, 0.95, 1.7]], 3.0],
  ground: [1.4, [['impactMining_003', 0.55, 1.1], ['impactSoft_heavy_001', 0.55, 1.2], ['sfx100v2_stones_02', 0.8, 0.8, 0.08], ['distant', 1.5, 0.6]], [[110, 32, 0.55, 1.2]], 2.3],
  charge: [1.1, [['sfx100v2_air_01', 0.7, 0.35, 0, 1400, 200]], [[70, 260, 1.7, 0.5, 0, 'sawtooth'], [140, 520, 1.7, 0.22, 0]], 1.3, 0.2],
  charged: [0.9, [['impactBell_heavy_002', 1.15, 0.9], ['metal_hit_03', 1.2, 0.5, 0, 6000]], [[660, 656, 0.6, 0.3], [990, 985, 0.5, 0.2]], 1.4, 0.2],
  glint: [0.8, [['metal_hit_01', 1.25, 0.5, 0, 9000, 900], ['impactBell_heavy_000', 1.9, 0.6, 0, 0, 500]], [[1760, 1750, 0.5, 0.22], [2640, 2620, 0.4, 0.14]], 1.2, 0.2],
  whistle: [1.05, [['sfx100v2_air_01', 0.9, 0.5, 0, 2600, 500]], [[1150, 240, 1.7, 0.42]], 1.2, 0.05],
  crumble: [1.2, [['sfx100v2_stones_01', 0.6, 1.0], ['sfx100v2_stones_03', 0.65, 0.9, 0.2], ['impactMining_002', 0.5, 0.5]], [], 1.4, 0.3],
  scrape: [0.9, [['metal_sheet_02', 0.5, 0.9, 0, 2500], ['sfx100v2_stones_02', 0.7, 0.7], ['impactMining_004', 0.4, 0.6]], [[60, 45, 0.8, 0.5, 0, 'sawtooth']], 1.8, 0.2],
};
const used = [...new Set(Object.values(S).flatMap((s) => s[1].map((l) => l[0])))], miss = used.filter((u) => !find[u]); if (miss.length) console.log('MISSING', miss); await Promise.all(used.map(async (u) => p.evaluate((n, x) => window.load(n, x), u, fs.readFileSync(find[u]).toString('base64'))));
for (const [n, s] of Object.entries(S)) { const r = await p.evaluate((a) => window.mix(...a), s); fs.writeFileSync(`${OUT}/audio/${n}.wav`, Buffer.from(r.wav, 'base64')); process.stdout.write(`${n} rms ${r.rms.toFixed(0)}dB low ${r.low.toFixed(0)}% | `); }
await b.close();
