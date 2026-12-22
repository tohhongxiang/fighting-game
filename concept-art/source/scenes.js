import { THREE, V, rng, lam, glow, add, fx, box, cyl, blob, limb, chain, plate, group, tag, tris, arc, leaves, stage, cam, render, quiet, measure } from './kit.js';
import { hero, car } from './cast.js';
import { talos, hydra, medusa, minotaur, scylla, charybdis, typhon, weak, wedge } from './titans.js';
const HOT = 0xffa008, CORE = 0xfff7d6, RED = 0xf0183c, HS = 1.3;
const view = (p = [0, 22.5, 33], t = [0, 6.2, -4], f = 40) => cam(p, t, f);
const flat = (p, w, d, c, pos, ry = 0) => add(p, new THREE.PlaneGeometry(w, d).rotateX(-Math.PI / 2), c, pos, [0, ry, 0]);
function floor(s, c, y = 0, sd = 1, size = 110, n = 60, bump = 0.1, hole) { const g = new THREE.PlaneGeometry(size, size, n, n).rotateX(-Math.PI / 2), a = g.attributes.position, r = rng(sd); for (let i = 0; i < a.count; i++) { const X = a.getX(i), Z = a.getZ(i); a.setXYZ(i, X + (r() - 0.5) * 1.2, y + (r() - 0.5) * bump - (hole && Math.hypot(X - hole[0], Z - hole[1]) < hole[2] ? 14 : 0), Z + (r() - 0.5) * 1.2); } return add(s, g, c); }
function building(s, x, z, w, d, h, c, sd = 1, y = 0, broken = 0) { const g = group(s, [x, y, z]), r = rng(sd * 31 + 7), win = lam(0x5a6684); box(g, [w, h, d], c, [0, h / 2, 0]); if (broken) for (let i = 0; i < 9; i++) blob(g, 0.7 + r() * 1.1, c, [(r() - 0.5) * w, h + r() * 0.5, (r() - 0.5) * d], [1, 0.8, 1], 0, 0.4, i); else { box(g, [w + 0.3, 0.4, d + 0.3], c, [0, h, 0]); box(g, [w * 0.3, 1, d * 0.3], c, [w * 0.15, h + 0.6, 0]); } for (let f = 1.7; f < h - 0.8; f += 1.7) { for (let i = 0.9; i < w - 0.3; i += 1.3) if (r() < 0.92) box(g, [0.75, 0.95, 0.08], win, [-w / 2 + i, f, d / 2]); for (let i = 0.9; i < d - 0.3; i += 1.3) for (const k of [-1, 1]) box(g, [0.08, 0.95, 0.75], win, [(k * w) / 2, f, -d / 2 + i]); } return g; }
const lampPost = (s, x, z, ry = 0) => { const g = group(s, [x, 0, z], ry); limb(g, [0, 0, 0], [0, 4, 0], 0.1, 0.07, 0x7d8698, 5); limb(g, [0, 4, 0], [1.1, 4.2, 0], 0.06, 0.05, 0x7d8698, 4); box(g, [0.5, 0.12, 0.25], 0xe8eef6, [1.2, 4.15, 0]); };
const rubble = (s, x, z, n, R, c, sd, y = 0) => { const r = rng(sd); for (let i = 0; i < n; i++) { const a = r() * 6.28, q = Math.sqrt(r()) * R, k = 0.25 + r() * 0.65; blob(s, k, c, [x + Math.cos(a) * q, y + k * 0.35, z + Math.sin(a) * q], [1, 0.8, 1], 0, 0.5, i + sd); } };
const debris = (s, x, y, z, n, R, c, sd) => { const r = rng(sd); for (let i = 0; i < n; i++) { const a = r() * 6.28, e = r() * 1.2 + 0.2, q = R * (0.5 + r() * 0.6); blob(s, 0.2 + r() * 0.45, c, [x + Math.cos(a) * Math.cos(e) * q, y + Math.sin(e) * q * 0.8, z + Math.sin(a) * Math.cos(e) * q], [1, 0.8, 1], 0, 0.5, i); } };
function spot(s, x, z, R, y = 0.12, rings = [0.55]) { const g = group(s, [x, y, z]); add(g, new THREE.CircleGeometry(R, 40).rotateX(-Math.PI / 2), glow(HOT, 0.93)); add(g, new THREE.RingGeometry(R - 0.22, R + 0.08, 40).rotateX(-Math.PI / 2), glow(CORE), [0, 0.03, 0]); for (const k of rings) add(g, new THREE.RingGeometry(R * k, R * k + 0.18, 36).rotateX(-Math.PI / 2), glow(CORE), [0, 0.03, 0]); return fx(g); }
function lane(s, a, b, w, y = 0.12) { const A = V(...a), d = V(...b).sub(A), L = d.length(), g = group(s, [a[0], y, a[2]], Math.atan2(d.x, d.z)); const q = (x0, x1, m, h) => flat(g, x1 - x0, L, m, [(x0 + x1) / 2, h, L / 2]); q(-w, w, glow(HOT, 0.93), 0); for (const k of [-1, 1]) q(k * w - 0.13, k * w + 0.13, glow(CORE), 0.03); for (let z = 2; z < L - 1; z += 3) for (const k of [-1, 1]) flat(g, 0.36, w * 1.05, glow(CORE), [k * w * 0.32, 0.04, z], k * -0.9); return fx(g); }
function cone(s, o, to, half, L, y = 0.12, r0 = 0) { const a = Math.atan2(to[0] - o[0], to[2] - o[2]), g = group(s, [o[0], y, o[2]], a), t = [], N = 18, P = (i, r) => { const b = -half + (2 * half * i) / N; return [Math.sin(b) * r, 0, Math.cos(b) * r]; }; for (let i = 0; i < N; i++) t.push(...P(i, r0), ...P(i, L), ...P(i + 1, L), ...P(i, r0), ...P(i + 1, L), ...P(i + 1, r0)); tris(g, t, glow(HOT, 0.93)); for (const k of [-1, 1]) flat(g, 0.24, L - r0, glow(CORE), [Math.sin(half * k) * (L + r0) / 2, 0.03, Math.cos(half * k) * (L + r0) / 2], half * k); const e = []; for (let i = 0; i < N; i++) e.push(...P(i, L - 0.12), ...P(i, L + 0.12), ...P(i + 1, L + 0.12), ...P(i, L - 0.12), ...P(i + 1, L + 0.12), ...P(i + 1, L - 0.12)); tris(g, e, glow(CORE)).position.y = 0.03; return fx(g); }
const beam = (s, a, b, w, c = HOT, o = 0.85) => { const A = V(...a), B = V(...b), g = group(s); limb(g, A, B, w, w * 1.15, glow(c, o), 10); limb(g, A, B, w * 0.5, w * 0.6, glow(CORE), 8); return fx(g); };
const orb = (s, p, r) => { const g = group(s, p); add(g, new THREE.IcosahedronGeometry(r * 1.35, 1), glow(HOT)); add(g, new THREE.IcosahedronGeometry(r * 0.8, 1), glow(CORE), [0, r * 0.35, r * 0.75]); g.children.forEach((c) => { c.userData.solid = true; }); return fx(g); };
const POSE = {
  slash: { footL: [0.16, 0.0, 0.62], footR: [-0.16, 0.42, -0.62], hip: [0, 0.8, 0], chest: [0.02, 1.2, 0.26], head: [0.02, 1.46, 0.44], look: [-0.15, 0.2, 0], handR: [-0.62, 1.05, 0.42], handL: [0.5, 0.95, -0.15], dir: [-0.86, 0.12, 0.45], side: [0.4, 0, 0.9], cloak: { wind: [0.15, 0.55, -1.15], len: 0.95, spread: 0.42 } },
  run: { footL: [0.14, 0.0, 0.7], footR: [-0.14, 0.5, -0.7], hip: [0, 0.84, 0], chest: [0, 1.24, 0.28], head: [0, 1.5, 0.46], look: [-0.2, 0, 0], handR: [-0.5, 1.0, -0.3], handL: [0.4, 1.15, 0.5], dir: [-0.6, -0.1, -0.85], side: [-0.5, 0.8, 0], cloak: { wind: [0.1, 0.6, -1.35], len: 0.95, spread: 0.42 } },
  shoot: { weapon: 'scythe', footL: [0.22, 0.42, 0.45], footR: [-0.2, 0.22, -0.55], hip: [0, 1.15, -0.08], chest: [0, 1.58, -0.2], head: [0, 1.88, -0.12], handR: [-0.3, 1.42, 0.18], handL: [0.12, 1.45, 0.72], dir: [0.02, 0.35, 1], side: [0.55, 0.8, 0], slide: 0.1, cloak: { wind: [0.1, 0.75, 0.55], len: 0.9, spread: 0.75, seed: 4 } },
  scythe: { weapon: 'scythe', footL: [0.3, 0, 0.5], footR: [-0.3, 0.2, -0.55], hip: [0, 0.82, 0], chest: [0, 1.22, 0.2], head: [0, 1.5, 0.34], look: [-0.25, 0, 0], handR: [-0.5, 1.1, 0.35], handL: [0.05, 1.1, 0.6], dir: [-0.95, 0.15, -0.1], side: [0.1, 0.2, 1], slide: 0.1, cloak: { wind: [0.2, 0.5, -1.2], len: 1, spread: 0.45, seed: 5 } },
};
const put = (s, pose, x, y, z, ry, k = HS) => { const h = group(s, [x, y, z], ry, k); h.add(hero(POSE[pose])); return h; };
const trail = (s, from, dir, n = 34, L = 5, sd = 5) => leaves(s, n, glow(RED), (q, t) => [from[0] - dir[0] * t * L + (q() - 0.5) * 1.1, from[1] + 0.4 + q() * 1.4 - (dir[1] ?? 0) * t * L, from[2] - dir[1 + 1] * t * L + (q() - 0.5) * 1.1], 0.26, sd);
const slash = (s, x, y, z, tilt = [0.1, -0.35, 0.08], k = 1) => { arc(s, 1.6 * k, 2.8 * k, 1.2, 4.5, glow(RED, 0.95), [x, y, z], tilt); arc(s, 2.48 * k, 2.86 * k, 1.35, 4.4, glow(0xffffff), [x, y + 0.03, z], tilt); };
const usable = (o) => tag(o, 0.66);
const done = (s, camera, tint, ...q) => { quiet(s, tint, ...q); s.fog ??= new THREE.Fog(tint, 38, 82); return { scene: s, camera }; };

function harbour(s, sd = 3) {
  floor(s, 0xb9bdca, 0, 2); const r = rng(sd), P = [0xc9cdd8, 0xb8c0d0, 0xd2cfd6, 0xaeb8c8, 0xc4c6cf];
  for (const k of [-1, 1]) for (let i = 0; i < 6; i++) { const z = 10 - i * 8.4, h = 5 + r() * 5 + i * 1.6; building(s, k * (21.5 + r()), z, 9, 7.2, h, P[(i + (k > 0 ? 2 : 0)) % 5], i + k * 9 + 20); building(s, k * (33 + r()), z, 10, 7.4, h + 5, P[(i + 1) % 5], i + 40 + k); }
  for (let i = 0; i < 9; i++) building(s, -30 + i * 7.6, -31 - r() * 3, 6.6, 6, 8 + r() * 8, P[i % 5], i + 70);
  for (const x of [-15.6, 15.6]) flat(s, 3, 70, 0xd6d8e0, [x, 0.1, -14]); for (let i = 0; i < 12; i++) flat(s, 0.3, 2.2, 0xe6e8ee, [0, 0.08, 14 - i * 4.4]); for (let i = 0; i < 8; i++) flat(s, 0.9, 3.4, 0xe6e8ee, [-6.3 + i * 1.8, 0.08, 14.6]);
  for (let i = 0; i < 5; i++) for (const k of [-1, 1]) lampPost(s, k * 14.4, 11 - i * 7, k > 0 ? Math.PI : 0); return r;
}
export function s_talos() {
  const s = stage(0xc4cedd, [-14, 26, 20], 44, 0xfff4e0, 0xdfe8ff, 0x8f8fc0, 2.6, 1.6); harbour(s); s.add(talos());
  spot(s, 9.5, 2.4, 6.2, 0.13, [0.72]); rubble(s, 9.5, 2.4, 22, 4.2, 0x9aa0b0, 4); debris(s, 9.5, 0.6, 2.4, 26, 5.6, 0x9aa0b0, 6); spot(s, -10.5, 5.4, 2.7); orb(s, [-10.5, 5.2, 4.6], 0.85); spot(s, 0.8, 9.6, 2.3); orb(s, [1.6, 8.6, 7.6], 0.8);
  building(s, -15.4, -5.4, 6.4, 6.4, 7.4, 0xb8c0d0, 5, 0, 1);
  put(s, 'slash', -3.3, 0, 0.2, 3.5); slash(s, -3.3, 1.5, 0.0, [0.1, 1.1, 0.05]); trail(s, [-2.9, 0, 1.6], [-0.45, 0, -0.9], 36, 6);
  const c = car(0x3a9be0); c.position.set(-12.2, 0, 10.5); c.rotation.y = 0.4; s.add(usable(c)); const d = car(0xc9cdd8); d.position.set(12.8, 0.9, 9.4); d.rotation.set(0.4, 0.9, 2.7); s.add(d); const e = car(0xd2cfd6); e.position.set(4.6, 2.6, 5.4); e.rotation.set(0.9, 0.3, 0.8); s.add(e);
  return done(s, view(), 0xc4cedd);
}
export function s_climb() {
  const s = stage(0xc4cedd, [-14, 26, 20], 44, 0xfff4e0, 0xdfe8ff, 0x8f8fc0, 2.6, 1.6); harbour(s, 3);
  s.add(talos({ open: true, plug: false, neckWeak: true, hip: [-2, 2.2, -15], chest: [-1.4, 5.6, -10.4], head: [-0.6, 7.7, -5.8], look: [5, 1.5, 6], rf: [-13, 0, -14], rk: [-9, 2.2, -11], lf: [8, 0, -22], lk: [6, 2.2, -17], lh: [10.4, 1.3, 9.6], le: [10.6, 3.6, -0.6], rh: [-11.6, 1.2, 3.4], re: [-12.0, 5.0, -5.6] }));
  put(s, 'run', 10.5, 4.0, 2.0, 3.25); trail(s, [10.5, 3.7, 3.4], [0.02, 0, -1], 34, 5.5); rubble(s, 10, 11, 18, 4.4, 0x9aa0b0, 4); rubble(s, -11.6, 4.6, 16, 3.8, 0x9aa0b0, 9); debris(s, -11.6, 0.6, 4.4, 12, 4.4, 0x9aa0b0, 7);
  const orbs = [[7.4, 7.6, -2.6], [4.8, 9.6, -1.2], [12.8, 7.4, -3.4], [2.8, 7.4, 1.8]]; orbs.forEach((p) => orb(s, p, 0.62));
  return done(s, view([4.5, 17.5, 29], [1.4, 4.6, -4], 35), 0xc4cedd);
}
export function s_hydra() {
  const s = stage(0xb4c8c0, [-14, 26, 20], 44, 0xfff6e0, 0xdff2ee, 0x7f9aa0, 2.6, 1.6), r = rng(5); floor(s, 0xa9bcb0, 0, 3, 110, 60, 0.3);
  const pool = (x, z, R, sd) => { const t = [], p = (i) => { const a = (i / 22) * 6.283, k = R * (0.94 + 0.1 * Math.sin(a * 3 + sd)); return [x + Math.cos(a) * k * 1.35, 0.2, z + Math.sin(a) * k]; }; for (let i = 0; i < 22; i++) t.push(x, 0.2, z, ...p((i + 1) % 22), ...p(i)); tris(s, t, 0x7fa9bb); }; pool(0, -13, 13, 1); pool(-9.5, 4.5, 3.4, 2); pool(12.8, 9, 3.6, 4);
  for (let i = 0; i < 90; i++) { const x = (r() - 0.5) * 84, z = -40 + r() * 54, o = Math.hypot(x / 19, (z + 1) / 17); if (o < 1.02) continue; if (r() < 0.62) { const h = 5 + r() * 6, k = 1 + r() * 0.6; limb(s, [x, 0, z], [x + r(), h, z], 0.6 * k, 0.35 * k, 0x8a7d80, 6); for (let j = 0; j < 4; j++) blob(s, (1.7 + r()) * k, [0x6ea58a, 0x7fb38f, 0x5f9688][j % 3], [x + (r() - 0.5) * 3, h + r() * 1.4, z + (r() - 0.5) * 3], [1, 0.7, 1], 1, 0.28, i * 7 + j); } else blob(s, 0.9 + r() * 1.3, [0x7fb38f, 0x5f9688][i % 2], [x, 0.4, z], [1, 0.7, 1], 1, 0.35, i); }
  building(s, -20.5, 1.5, 7, 6.5, 6.2, 0xb8beb8, 3, 0, 1); building(s, 21.5, -5, 7, 7, 7.4, 0xb8beb8, 8, 0, 1); building(s, -23, -14, 8, 7, 10, 0xb8beb8, 11);
  s.add(hydra()); lane(s, [-7.4, 0, 1.2], [-2.6, 0, 12.6], 1.9, 0.3); cone(s, [6, 0, -3.4], [8.2, 0, 8], 0.34, 14, 0.3, 2.5); const fl = [[6.2, 12.2, -3.0, 0.5], [6.5, 9.6, -0.6, 0.8], [6.9, 6.8, 2.0, 1.1], [7.4, 3.6, 4.8, 1.45]]; for (const [x, y, z, k] of fl) orb(s, [x, y, z], k);
  put(s, 'scythe', 1.2, 0.05, 4.6, 3.3); slash(s, 1.2, 1.7, 4.2, [0.25, 1.3, 0.1], 1.1); trail(s, [1.0, 0, 6], [0.25, 0, -1], 34, 6);
  const tk = group(s, [14.8, 0, 3.4], -0.5); cyl(tk, 1.1, 1.1, 3.6, 10, 0xcfd6dc, [0, 1.2, 0], [0, 0, Math.PI / 2]); box(tk, [0.5, 0.9, 2.0], 0x8d97a6, [0, 0.4, 0]); usable(tk);
  return done(s, view(), 0xb4c8c0);
}
export function s_medusa() {
  const s = stage(0xcfc8dc, [-14, 26, 20], 44, 0xfff0e4, 0xe8e4ff, 0x9a88b8, 2.6, 1.6), r = rng(6); floor(s, 0xbcb7c8, 0, 6); const P = [0xc6c4d6, 0xb6b8cc, 0xd0c8d6, 0xaab0c6];
  for (let i = 0; i < 8; i++) { building(s, -31 + i * 9, -30, 8, 8, 14 + r() * 8, P[i % 4], i + 3); } for (const k of [-1, 1]) for (let i = 0; i < 4; i++) building(s, k * (24 + r() * 2), 8 - i * 9.2, 9, 8, 8 + i * 3 + r() * 3, P[(i + k + 1) % 4], i * 3 + k + 30);
  building(s, 12.4, -14, 5.6, 5.6, 19, 0xb6b8cc, 90); s.add(medusa());
  cone(s, [-3.2, 0, -0.4], [-8.6, 0, 12], 0.3, 13.5, 0.13); { const g = group(s), A = [-1.7, 14.3, -5.4]; const t = []; for (const k of [-1, 1]) t.push(...A, -3.2 + k * 2.2, 0.3, 2.6 + k, -8.2 + k * 4, 0.3, 11.2 + k * 1.4); tris(g, t, glow(HOT, 0.2)); fx(g); }
  const st = (o, x, z, ry) => { o.position.set(x, 0, z); o.rotation.y = ry; s.add(o); o.traverse((m) => { if (m.isMesh) m.material = lam(0xa7a4b0); }); }; st(car(0), -7.8, 6.2, 0.5); st(car(0), -12.6, 9.0, 1.5); for (const [x, z] of [[-5.6, 9.8], [-10.4, 4.0], [-4.4, 6.4]]) { const g = group(s, [x, 0, z], x); limb(g, [0, 0, 0], [0, 1.0, 0], 0.3, 0.26, 0xa7a4b0); limb(g, [0, 1, 0], [0, 1.6, 0], 0.3, 0.32, 0xa7a4b0); blob(g, 0.24, 0xa7a4b0, [0, 1.95, 0]); limb(g, [0.2, 1.5, 0], [0.6, 2.2, 0.2], 0.09, 0.08, 0xa7a4b0); }
  const mr = group(s, [6.9, 0, 6.8], -1.05); for (let i = 0; i < 3; i++) { box(mr, [2.3, 4.2, 0.22], 0xa9d9e6, [-2.45 + i * 2.45, 2.4, 0]); box(mr, [2.4, 0.3, 0.6], 0x8d97a6, [-2.45 + i * 2.45, 0.15, 0]); fx(plateGlint(mr, -2.45 + i * 2.45)); } usable(mr); for (const c of mr.children) c.children?.length && fx(c);
  put(s, 'run', 1.4, 0, 7.2, 1.75); trail(s, [-0.2, 0, 7.4], [1, 0, -0.1], 36, 6); spot(s, 11.8, -0.4, 2.5); spot(s, 3.4, 12.2, 2.2); orb(s, [3.8, 5.2, 9.6], 0.75); orb(s, [11.6, 5.8, -1.6], 0.8);
  return done(s, view(), 0xcfc8dc);
}
const plateGlint = (g, x) => { const q = group(g, [x, 0, 0]); for (const k of [-0.35, 0.25]) add(q, new THREE.PlaneGeometry(0.16, 3.4), glow(0xffffff, 0.8), [k, 2.4, 0.13], [0, 0, -0.4]); return q; };
export function s_minotaur() {
  const s = stage(0xcac2bb, [-12, 28, 18], 44, 0xfff0dc, 0xf2ece8, 0x9c8a9c, 2.6, 1.6), r = rng(7); floor(s, 0xb9b2ae, -0.1, 7, 110, 50, 0.05); for (let i = -7; i < 8; i++) for (let j = -7; j < 5; j++) if ((i + j) % 2) flat(s, 4, 4, 0xc6bfb9, [i * 4, 0.03, j * 4]);
  const w = 0xd2cac2; for (let i = 0; i < 9; i++) { box(s, [7.6, 11 + (i % 3) * 0.6, 3], w, [-31 + i * 7.8, 5, -25]); cyl(s, 1.0, 1.15, 11, 9, 0xddd6ce, [-27 + i * 7.8, 5.5, -22.4]); box(s, [2.8, 0.8, 2.8], 0xddd6ce, [-27 + i * 7.8, 11.2, -22.4]); } for (const k of [-1, 1]) { box(s, [3, 9, 60], w, [k * 25.5, 4.5, -4]); for (let i = 0; i < 4; i++) { box(s, [2.6, 0.7, 2.6], 0xddd6ce, [k * 20, 0.35, 10 - i * 8.2]); cyl(s, 0.95, 1.1, 9, 9, 0xddd6ce, [k * 20, 5, 10 - i * 8.2]); box(s, [2.7, 0.7, 2.7], 0xddd6ce, [k * 20, 9.6, 10 - i * 8.2]); } }
  for (const [x, z, l, ry] of [[-14.5, 12, 6, 0], [15.6, -1.8, 7, 1.57], [-16.5, 1.6, 5, 1.57]]) box(s, [l, 2.8, 1.1], 0xcfc6bf, [x, 1.4, z], [0, ry, 0]);
  s.add(minotaur()); lane(s, [1.6, 0, -4], [6.2, 0, 14.5], 3.4, 0.13);
  const pl = group(s, [7.4, 0, 9.0]); box(pl, [3, 0.7, 3], 0xddd6ce, [0, 0.35, 0]); cyl(pl, 1.1, 1.25, 6.4, 9, 0xe6dfd6, [0, 3.9, 0]); box(pl, [3, 0.8, 3], 0xddd6ce, [0, 7.3, 0]); usable(pl);
  rubble(s, -13.6, -0.6, 22, 3.6, 0xb5aca6, 3); debris(s, -13.4, 0.5, -0.4, 16, 4.4, 0xb5aca6, 8); spot(s, -13.4, 0.2, 4.4, 0.12, [0.75]);
  put(s, 'run', -1.2, 0, 7.6, -1.9); trail(s, [0.4, 0, 7.4], [-1, 0, 0.35], 36, 6); return done(s, view(), 0xcac2bb);
}
export function s_scylla() {
  const s = stage(0xb9cbd6, [-14, 26, 20], 46, 0xfff6e8, 0xe0f0ff, 0x7c98b0, 2.6, 1.6), r = rng(8); floor(s, 0x8fb0bf, -6.6, 9, 140, 70, 0.7, [17.6, 3.4, 8.6]);
  const g = group(s, [0, 0, 0], 0.16); box(g, [15, 1.4, 90], 0xb4bac6, [0, -0.7, -12]); for (const k of [-1, 1]) { box(g, [0.5, 0.9, 90], 0xc6ccd6, [k * 7.4, 0.35, -12]); limb(g, [k * 7.6, 0, -44], [k * 7.6, 26, -30], 0.2, 0.2, 0xa4adba, 5); box(g, [1.7, 34, 2.2], 0xa9b1be, [k * 8.4, 4, -30]); for (let i = 0; i < 9; i++) { const z = -28 + i * 4.6, y = Math.max(0.6, 20 - i * 4.4 + i * i * 0.27); limb(g, [k * 7.6, 0, z], [k * 7.6, y, z], 0.07, 0.07, 0xa4adba, 4); if (i < 8) { const i2 = i + 1; limb(g, [k * 7.6, y, z], [k * 7.6, Math.max(0.6, 20 - i2 * 4.4 + i2 * i2 * 0.27), z + 4.6], 0.2, 0.2, 0xa4adba, 5); } } } box(g, [18, 1.6, 2], 0xa9b1be, [0, 17, -30]); for (let i = 0; i < 12; i++) flat(g, 0.3, 2.2, 0xe2e6ec, [0, 0.05, 14 - i * 4.4]);
  s.add(scylla()); charybdis(s, [17.6, -6.1, 3.4], 10.4);
  lane(s, [-6.0, 0, 3.0], [4.4, 0, 4.6], 1.8, 0.12); spot(s, -2.6, -1.6, 2.6, 0.12); spot(s, 4.8, -5.6, 2.3, 0.12);
  for (const [x, z, ry, y, rx] of [[9.4, 5.2, 1.2, 0.2, 0.35], [13.2, 0.4, 2.0, -3.2, 0.8]]) { const c = car(0xb8c2cc); c.position.set(x, y, z); c.rotation.set(rx, ry, rx * 0.6); s.add(c); } const tk = group(s, [4.7, 0, 0.6], 0.5); box(tk, [2.0, 1.9, 1.7], 0xd6dde4, [0, 1.3, 2.9]); cyl(tk, 1.15, 1.15, 5, 10, 0xcfe3ea, [0, 1.75, -0.6], [Math.PI / 2, 0, 0]); for (const z of [2.8, -1.8, -0.4]) for (const k of [-1, 1]) cyl(tk, 0.45, 0.45, 0.3, 8, 0x4a4f5c, [k * 0.95, 0.45, z], [0, 0, Math.PI / 2]); usable(tk);
  put(s, 'shoot', 0.6, 0, 8.0, 3.6); const dr = V(Math.sin(3.6), 0.42, Math.cos(3.6)).normalize(), o = V(0.6, 2.4, 8.0).addScaledVector(dr, 3); const tr = group(s); limb(tr, o, o.clone().addScaledVector(dr, 11), 0.05, 0.26, glow(RED, 0.8), 6); limb(tr, o, o.clone().addScaledVector(dr, 11.2), 0.06, 0.11, glow(0xffffff), 5); fx(tr); trail(s, [1.3, 0.2, 9.2], [-0.5, 0, -0.9], 26, 4);
  return done(s, view([2.5, 24.5, 32], [2.0, 4.4, -3], 40), 0xb9cbd6);
}
export function s_typhon() {
  const s = stage(0x9a9db4, [-16, 26, 26], 60, 0xf4ecff, 0xd8dcff, 0x6a6796, 2.5, 1.55), r = rng(9); s.fog = new THREE.Fog(0x9a9db4, 44, 100); floor(s, 0x9ea2b4, -26, 4, 200, 40, 0.5); const P = [0xaeb2c4, 0xa2a8bc, 0xb6b4c4];
  for (let i = 0; i < 60; i++) { const x = (r() - 0.5) * 120, z = -52 + r() * 62, h = 12 + r() * 14; if (Math.abs(x) < 19 && z > -10) continue; if (Math.abs(x) < 15 && z > -40) continue; building(s, x, z, 7 + r() * 3, 7 + r() * 3, h, P[i % 3], i + 5, -26); }
  box(s, [34, 26, 24], 0xb0b4c4, [0, -13.05, 4]); for (const [w, d, x, z] of [[34.8, 0.8, 0, -8], [34.8, 0.8, 0, 16], [0.8, 24.8, -17, 4], [0.8, 24.8, 17, 4]]) box(s, [w, 1.1, d], 0xc2c5d2, [x, 0.5, z]); add(s, new THREE.RingGeometry(5.4, 5.9, 40).rotateX(-Math.PI / 2), 0xd4d7e2, [2, 0.06, 5]); for (const x of [-1.3, 1.3]) flat(s, 0.6, 4.4, 0xd4d7e2, [2 + x, 0.06, 5]); flat(s, 2.2, 0.6, 0xd4d7e2, [2, 0.06, 5]); box(s, [4, 2, 3], 0xb6bac8, [-12.6, 1, 12]);
  s.add(typhon());
  for (const [x, z] of [[-6.4, -3.4], [11.8, 10.2]]) { const g = group(s, [x, 0, z]); box(g, [1.5, 0.5, 1.5], 0xb0c2cc, [0, 0.25, 0]); limb(g, [0, 0.4, 0], [0, 6.2, 0], 0.2, 0.1, 0xbcd8e2, 6); blob(g, 0.36, 0xd8f4fa, [0, 6.4, 0], [1, 1, 1], 1, 0); for (let i = 0; i < 3; i++) add(g, new THREE.TorusGeometry(0.36, 0.08, 4, 8), 0xbcd8e2, [0, 2.6 + i * 0.9, 0], [Math.PI / 2, 0, 0]); usable(g); }
  const bolt = (a, b, w, sd) => { const q = rng(sd), A = V(...a), B = V(...b), pt = [A]; for (let i = 1; i < 7; i++) pt.push(A.clone().lerp(B, i / 7).add(V((q() - 0.5) * 2.6, (q() - 0.5) * 1.2, 0))); pt.push(B); const g = group(s); for (let i = 0; i < 7; i++) { limb(g, pt[i], pt[i + 1], w, w, glow(HOT), 5); limb(g, pt[i].clone().add(V(0, 0, w)), pt[i + 1].clone().add(V(0, 0, w)), w * 0.5, w * 0.5, glow(CORE), 4); } fx(g); };
  bolt([14, 27, -14], [-6.4, 6.6, -3.4], 0.24, 4); bolt([19, 24, -8], [9.4, 0.2, 1.6], 0.24, 6); spot(s, 9.4, 1.6, 3.0); spot(s, -10.8, 5.6, 2.7); bolt([-3, 28, -10], [-10.8, 0.2, 5.6], 0.24, 12); lane(s, [-9.4, 0, -6.6], [3.0, 0, 12.4], 1.7);
  bolt([-6.4, 6.4, -3.4], [0, 5.6, -24], 0.16, 9);
  put(s, 'slash', 0.6, 0.9, 2.2, 2.5); slash(s, 0.6, 2.3, 2.0, [0.1, 0.2, 0.05]); trail(s, [2.0, 0.6, 3.4], [-0.75, 0, -0.65], 34, 6); return done(s, view([0, 19.5, 34], [0, 7.6, -4], 44), 0x9a9db4, 0.3, 0.45, 0.58, 0.3);
}
const S = { talos: s_talos, climb: s_climb, hydra: s_hydra, medusa: s_medusa, minotaur: s_minotaur, scylla: s_scylla, typhon: s_typhon };
window.shot = (n, w, h, o) => render(S[n](), w, h, o); window.stat = (n, w, h) => measure(S[n](), w, h);
