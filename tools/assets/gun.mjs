import puppeteer from 'puppeteer-core'; import fs from 'node:fs';
const [, , OUT] = process.argv;
const b = await puppeteer.launch({ executablePath: 'C:/Program Files/Google/Chrome/Application/chrome.exe', headless: true }); const p = await b.newPage(); await p.setContent('<body></body>'); await p.addScriptTag({ content: fs.readFileSync('audio.js', 'utf8') });
const S = {
  gun_1: [1.1, [['shot_1', 0.62, 1.3], ['shot_2', 1.25, 0.7, 0, 0, 1800, 0.12], ['slam_1', 1.9, 1.0, 0, 0, 0, 0.22], ['wreck', 1.5, 0.45, 0.02, 1500, 0, 0.5], ['break', 1.4, 0.35, 0.06, 0, 2500, 0.2]], [[210, 34, 0.34, 1.9], [95, 40, 0.5, 0.8]], 4.2, 0.4],
  gun_2: [1.1, [['shot_2', 0.6, 1.3], ['shot_1', 1.2, 0.7, 0, 0, 1800, 0.12], ['slam_2', 1.9, 1.0, 0, 0, 0, 0.22], ['wreck', 1.4, 0.45, 0.02, 1400, 0, 0.5], ['break', 1.3, 0.35, 0.06, 0, 2500, 0.2]], [[195, 32, 0.34, 1.9], [90, 38, 0.5, 0.8]], 4.2, 0.4],
  thud: [0.5, [['cut_1', 1.3, 0.8, 0, 0, 0, 0.2], ['slam_2', 1.7, 1.0, 0, 3000, 0, 0.25], ['rock', 1.3, 0.5, 0.03, 0, 600, 0.2]], [[170, 42, 0.24, 1.5]], 3.0, 0.15],
};
for (const u of new Set(Object.values(S).flatMap((s) => s[1].map((l) => l[0])))) await p.evaluate((n, x) => window.load(n, x), u, fs.readFileSync(`${OUT}/${u}.wav`).toString('base64'));
for (const [n, s] of Object.entries(S)) { const r = await p.evaluate((a) => window.mix(...a), s); fs.writeFileSync(`${OUT}/${n}.wav`, Buffer.from(r.wav, 'base64')); console.log(`${n} rms ${r.rms.toFixed(0)}dB low ${r.low.toFixed(0)}%`); }
await b.close();
