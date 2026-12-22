import puppeteer from 'puppeteer-core'; import fs from 'node:fs'; import path from 'node:path';
const [, , DL, OUT] = process.argv;
const b = await puppeteer.launch({ executablePath: 'C:/Program Files/Google/Chrome/Application/chrome.exe', headless: true }); const p = await b.newPage(); p.on('pageerror', (e) => console.log('ERR', e.message)); await p.setContent('<body></body>'); await p.addScriptTag({ content: fs.readFileSync('audio.js', 'utf8') });
const find = {}; const walk = (d, pre = '') => fs.readdirSync(d, { withFileTypes: true }).forEach((e) => (e.isDirectory() ? walk(d + '/' + e.name, pre) : /\.(ogg|wav)$/.test(e.name) && (find[pre + path.parse(e.name).name] = d + '/' + e.name))); ['x_s1', 'x_s2', 'x_mw'].forEach((d) => walk(`${DL}/${d}`)); walk(OUT, 'g_');
const S = {
  cut_1: [0.95, [['g_slam_1', 1.7, 1.0, 0, 0, 0, 0.3], ['metal_hit_02', 0.6, 0.9, 0, 5200], ['sfx100v2_metal_hit_01', 0.55, 0.9], ['hit_01', 0.6, 1.3], ['slam_04', 0.9, 0.9], ['metal_sheet_03', 0.55, 0.35, 0.03, 3000]], [[170, 38, 0.32, 1.7], [1240, 1180, 0.35, 0.1]], 3.2],
  cut_2: [0.95, [['g_slam_2', 1.8, 1.0, 0, 0, 0, 0.3], ['metal_hit_05', 0.58, 0.9, 0, 5200], ['sfx100v2_metal_hit_02', 0.55, 0.9], ['hit_03', 0.55, 1.3], ['slam_02', 0.9, 0.9], ['metal_sheet_05', 0.5, 0.35, 0.03, 3000]], [[160, 36, 0.32, 1.7], [1100, 1050, 0.35, 0.1]], 3.2],
  smash: [1.5, [['g_slam_1', 1.15, 1.2], ['metal_slam_01', 0.6, 1.0], ['gong_01', 0.8, 0.5, 0, 2600], ['hit_04', 0.45, 1.4], ['slam_06', 0.7, 1.0], ['sfx100v2_stones_01', 0.8, 0.5, 0.12]], [[190, 30, 0.55, 1.9]], 3.4],
  swing_1: [0.42, [['sfx100v2_air_03', 0.52, 1.3, 0, 2400, 90], ['sfx100v2_air_03', 0.95, 0.6, 0.03, 5000, 700]], [[120, 60, 0.22, 0.5]], 1.8], swing_2: [0.42, [['sfx100v2_air_03', 0.6, 1.3, 0, 2600, 90], ['sfx100v2_air_03', 1.1, 0.6, 0.03, 5200, 700]], [[130, 62, 0.22, 0.5]], 1.8],
  beam: [1.5, [['g_fire', 0.55, 1.2], ['sfx100v2_thunder_01', 1.3, 0.8, 0, 1600], ['g_roar', 0.7, 0.5, 0, 500], ['metal_sheet_01', 0.4, 0.5, 0, 1400]], [[92, 70, 1.4, 1.0, 0, 'sawtooth'], [185, 138, 1.3, 0.4, 0, 'sawtooth'], [46, 40, 1.4, 1.2]], 3.0, 0.3],
  erupt: [1.1, [['g_slam_2', 1.25, 1.2], ['explosion', 0.7, 1.1], ['g_fire', 0.8, 0.8]], [[140, 30, 0.5, 1.5]], 2.8],
  heart: [0.7, [], [[62, 40, 0.2, 1.6], [58, 36, 0.24, 1.2, 0.22]], 1.6, 0.1],
  arrow: [2.4, [['sfx100v2_air_01', 0.45, 0.6, 0, 3000, 300], ['sfx100v2_air_03', 0.3, 0.8, 0, 2200, 100], ['g_shot_1', 0.5, 1.1]], [[392, 396, 2.2, 0.3], [588, 592, 2.2, 0.22], [784, 790, 2.2, 0.14]], 1.4, 0.5],
  toll: [6.0, [['gong_01', 0.5, 1.0], ['gong_02', 0.42, 0.9], ['bell_01', 0.35, 0.6], ['g_land', 0.8, 0.9], ['g_slam_1', 0.6, 0.8]], [[98, 97, 5.4, 0.8], [147, 146, 5.0, 0.4], [196, 195, 4.4, 0.25], [120, 24, 1.4, 1.5]], 2.0, 2.0],
  last: [4.6, [['g_groan', 0.55, 1.0, 0, 700], ['g_roar', 0.5, 0.6, 0.1, 420], ['metal_sheet_02', 0.25, 0.5, 0.6, 600]], [[73, 49, 4.4, 0.5, 0, 'triangle'], [110, 73, 4.0, 0.3, 0.2, 'triangle']], 1.6, 1.6],
  fallen: [4.2, [['gong_02', 0.55, 0.9, 0, 1800], ['g_hurt', 0.6, 1.1], ['g_slam_2', 0.7, 0.7]], [[110, 27, 1.6, 1.6], [87, 86, 3.8, 0.5], [104, 103, 3.4, 0.35]], 2.2, 1.6],
  wail: [2.2, [['wood_squeak_01', 0.75, 0.5, 0, 2600, 500], ['sfx100v2_air_01', 0.8, 0.5, 0, 2200, 400], ['metal_sheet_04', 0.6, 0.25, 0.1, 2600, 500]], [[620, 430, 2.0, 0.28], [655, 452, 1.9, 0.24, 0.08], [930, 640, 1.7, 0.12, 0.15]], 1.5, 0.7],
  steam: [2.2, [['splash_01', 0.5, 1.0], ['splash_02', 0.4, 1.0, 0.12], ['noise_01', 0.8, 0.7, 0.1, 6000, 900, 1.6], ['g_slam_1', 0.9, 0.8]], [[110, 34, 0.6, 1.0]], 1.9, 0.8],
  wreck: [1.8, [['explosion', 0.6, 1.3], ['g_land', 1.3, 0.9], ['metal_falling_01', 0.8, 0.7, 0.18], ['glass_03', 0.8, 0.5, 0.04], ['metal_slam_01', 0.7, 0.8]], [[150, 26, 0.8, 1.7]], 3.0],
};
const used = [...new Set(Object.values(S).flatMap((s) => s[1].map((l) => l[0])))], miss = used.filter((u) => !find[u]); if (miss.length) throw new Error('missing ' + miss);
const load = Object.fromEntries(used.map((u) => [u, fs.readFileSync(find[u]).toString('base64')]));
for (const u of used) await p.evaluate((n, x) => window.load(n, x), u, load[u]);
for (const [n, s] of Object.entries(S)) { const r = await p.evaluate((a) => window.mix(...a), s); fs.writeFileSync(`${OUT}/${n}.wav`, Buffer.from(r.wav, 'base64')); console.log(`${n} rms ${r.rms.toFixed(0)}dB low ${r.low.toFixed(0)}%`); }
await b.close();
