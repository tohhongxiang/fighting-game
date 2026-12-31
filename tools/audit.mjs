import { spawn } from 'node:child_process'
import fs from 'node:fs'
import os from 'node:os'

const [, , godot, project, out, known, count = '100', first = '1'] = process.argv
const { ONLY, ACCEPT, PICTURES = 'Infinity' } = process.env
const WORKERS = Math.max(2, os.cpus().length - 4)
const CAMERAS = 3
const TIME_LIMIT = 1200000
const VIEWS = ['play', 'before', 'close', 'side']
const SIGMAS = 4
const NEW_GAMES = 5
const MOST = process.env.BOSS === 'talos' ? { 'wrist comes off | arm': 0, 'elbow in his chest | arm': 10, 'in his own body | arm in torso': 15, 'in his own body | arm in head': 8, 'elbow points the wrong way | arm': 80, 'in his own body | leg in arm': 160 } : {}
const errors = new Set()

function run(args) {
  return new Promise((done) => {
    const child = spawn(godot, ['--path', project, '-s', 'tests/audit.gd', ...args], { timeout: TIME_LIMIT })
    let text = ''
    const read = (data) => {
      text += data
      if (/Failed to load script|Parse Error|Compile Error/.test(text)) child.kill()
    }
    child.stdout.on('data', read)
    child.stderr.on('data', read)
    child.on('close', () => {
      for (const [, line, at] of text.matchAll(/SCRIPT ERROR: (.*)\r?\n\s+(at: .*)/g)) errors.add(`SCRIPT ERROR: ${line} ${at}`)
      for (const [line] of text.matchAll(/REPLAY DIFFERS.*/g)) errors.add(line)
      done()
    })
  })
}

fs.rmSync(out, { recursive: true, force: true })
fs.mkdirSync(out, { recursive: true })
const started = Date.now()
const chunk = Math.ceil(count / WORKERS)
const files = Array.from({ length: Math.ceil(count / chunk) }, (_, i) => `${out}/games_${i}.json`)
await Promise.all(files.map((file, i) => run(['--headless', '--', 'play', String(+first + i * chunk), String(Math.min(chunk, count - i * chunk)), file])))
const made = files.filter((f) => fs.existsSync(f))
if (made.length < files.length) errors.add(`${files.length - made.length} workers gave no result`)

const parts = made.map((f) => JSON.parse(fs.readFileSync(f)))
const games = parts.flatMap((p) => p.games)
const minutes = games.reduce((n, g) => n + g.steps, 0) / 3600
const seen = {}
for (const p of parts) for (const [k, n] of Object.entries(p.seen)) seen[k] = (seen[k] ?? 0) + n
console.log(`${games.length} games, ${Math.round(minutes)} minutes of play, in ${Math.round((Date.now() - started) / 1000)} s`)

const all = {}
for (const g of games) for (const [key, f] of Object.entries(g.found)) {
  const row = (all[key] ??= { key, value: -Infinity, values: [], frames: [] })
  row.values.push(f.value)
  row.frames.push(f.frames)
  if (f.value > row.value) Object.assign(row, { value: f.value, step: f.step, part: f.part, at: f.at, game: g.game })
}
const spread = (list) => {
  const mean = list.reduce((a, b) => a + b, 0) / games.length
  const squares = list.reduce((a, b) => a + (b - mean) ** 2, 0) + (games.length - list.length) * mean ** 2
  return [mean, Math.sqrt(squares / games.length)].map((n) => +n.toFixed(3))
}
const now = {}
for (const f of Object.values(all)) now[f.key] = { worst: +f.value.toFixed(1), value: spread(f.values), frames: spread(f.frames) }

const kind = (key) => key.split(' | ').slice(0, 2).join(' | ')
const old = fs.existsSync(known) ? JSON.parse(fs.readFileSync(known)) : { games: 1, faults: {} }
const rises = ({ key, values }) => !old.faults[key] ? values.length >= NEW_GAMES : ['value', 'frames'].some((what) => {
  const [mean, sd] = now[key][what]
  const [oldMean, oldSd] = old.faults[key][what]
  const n = games.length
  const m = old.games
  const both = (n * mean + m * oldMean) / (n + m)
  const variance = (n * (sd ** 2 + mean ** 2) + m * (oldSd ** 2 + oldMean ** 2)) / (n + m) - both ** 2
  return mean - oldMean > SIGMAS * Math.sqrt(variance * (1 / n + 1 / m))
})
const kinds = [...new Set(Object.keys(now).map(kind))].map((name) => {
  const faults = Object.values(all).filter((f) => kind(f.key) === name).sort((a, b) => b.value - a.value)
  const past = Object.keys(old.faults).filter((k) => kind(k) === name).map((k) => old.faults[k].worst)
  const up = faults.filter(rises)
  const rate = faults.flatMap((f) => f.frames).reduce((a, b) => a + b, 0) / minutes
  const verdict = rate > MOST[name] ? 'TOO MUCH' : !past.length ? 'NEW' : up.length ? 'WORSE' : 'same'
  return { name, faults, up, verdict, past: past.length ? Math.max(...past) : '-', rate }
}).sort((a, b) => (a.verdict === 'same') - (b.verdict === 'same') || b.rate - a.rate)

for (const k of kinds) {
  console.log(`${k.verdict.padEnd(8)} ${k.name}: worst ${k.faults[0].value.toFixed(1)} (${k.past}), ${k.rate.toFixed(1)} frames a minute`)
  for (const f of k.up) console.log(`         more in ${f.key.split(' | ')[2]}: ${f.values.length} games, ${now[f.key].frames[0]} frames a game (${old.faults[f.key]?.frames[0] ?? 0})`)
  console.log(`         ${k.faults.slice(0, 6).map((f) => `${f.key.split(' | ')[2]} ${f.value.toFixed(1)}`).join(', ')}`)
}
for (const name of new Set(Object.keys(old.faults).map(kind))) if (!kinds.some((k) => k.name === name)) console.log(`GONE   ${name}`)
console.log('Seen:', Object.entries(seen).sort((a, b) => a[1] - b[1]).map(([k, n]) => `${k} ${n}`).join(', '))

const shown = (ONLY ? Object.values(all).filter((f) => f.key.includes(ONLY)) : kinds.map((k) => k.up[0] ?? k.faults[0])).slice(0, +PICTURES).map((f, id) => ({ ...f, id }))
const groups = Array.from({ length: CAMERAS }, () => [])
for (const [i, game] of [...new Set(shown.map((f) => f.game))].entries()) groups[i % CAMERAS].push(...shown.filter((f) => f.game === game))
await Promise.all(groups.filter((g) => g.length).map((g, i) => {
  fs.writeFileSync(`${out}/shoot_${i}.json`, JSON.stringify(g))
  return run(['--audio-driver', 'Dummy', '--screen', '1', '--resolution', '800x450', '--', 'shoot', `${out}/shoot_${i}.json`, out])
}))
for (const f of shown) if (!fs.existsSync(`${out}/${f.id}_side.jpg`)) errors.add(`NO PICTURE: ${f.key}`)
const rows = shown.map((f) => `<h3>${f.id + 1}. ${f.key}, ${f.part} worst ${f.value.toFixed(2)}, ${f.values.length} games, game ${f.game} step ${f.step}</h3>` + VIEWS.map((v) => `<img src="${f.id}_${v}.jpg">`).join(''))
for (let i = 0; i < rows.length; i += 6) fs.writeFileSync(`${out}/page_${i / 6}.html`, `<meta charset="utf-8"><style>body{margin:0;font:18px sans-serif}h3{margin:4px}img{width:25%}</style>${rows.slice(i, i + 6).join('')}`)

for (const line of errors) console.log(line)
if (ACCEPT && !errors.size && !kinds.some((k) => k.verdict === 'TOO MUCH')) fs.writeFileSync(known, `{"games": ${games.length}, "faults": {\n${Object.keys(now).sort().map((k) => `\t${JSON.stringify(k)}: ${JSON.stringify(now[k])}`).join(',\n')}\n}}\n`)
process.exitCode = errors.size || kinds.some((k) => k.verdict !== 'same') ? 1 : 0
