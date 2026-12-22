import { THREE, V, rng, lam, glow, add, fx, box, cyl, jitter, blob, limb, chain, plate, group, tag, tris, truss } from './kit.js';
const C = { red: 0xd8122f, redIn: 0x7d0b26, dark: 0x2a2433, dark2: 0x3b3347, skin: 0xb8764f, hair: 0xf4f0ea, brass: 0xc9973f, steel: 0xdfe6ee, steelD: 0x8c97a8, wood: 0x7a4a34 };
const INK = { ...C, red: 0x2b3b8f, redIn: 0x161d4d, hair: 0x20203a, skin: 0x3a3752, brass: 0x7f8cc4, steel: 0x9fb0e0, steelD: 0x56619a, wood: 0x2c2b4d };

export function gunblade(c = C) {
  const g = new THREE.Group();
  box(g, [0.07, 0.3, 0.09], c.wood, [0, -0.05, 0]); box(g, [0.1, 0.05, 0.12], c.brass, [0, -0.21, 0]);
  box(g, [0.24, 0.2, 0.11], c.dark2, [0.02, 0.18, 0]); cyl(g, 0.1, 0.1, 0.17, 6, c.brass, [-0.03, 0.2, 0]);
  cyl(g, 0.04, 0.045, 0.85, 6, c.steelD, [-0.06, 0.68, 0]); box(g, [0.11, 0.09, 0.11], c.dark2, [-0.06, 1.08, 0]);
  plate(g, [[0, 0.24], [0.2, 0.3], [0.24, 1.0], [0.05, 1.55], [0, 1.2]], 0.035, c.steel); plate(g, [[0.2, 0.3], [0.27, 0.36], [0.3, 1.0], [0.05, 1.6], [0.24, 1.0]], 0.02, glow(0xffffff));
  box(g, [0.05, 0.42, 0.1], c.red, [0.02, 0.52, 0]); return g;
}
export function scythe(c = C) {
  const g = new THREE.Group();
  limb(g, [0, -0.95, 0], [0, 1.35, 0], 0.045, 0.045, c.dark2); plate(g, [[-0.05, -0.75], [0.05, -0.75], [0.16, -1.3], [-0.1, -1.36]], 0.09, c.wood); box(g, [0.3, 0.05, 0.11], c.brass, [0.03, -1.33, 0], [0, 0, 0.1]);
  box(g, [0.16, 0.5, 0.13], c.dark, [0, 0.35, 0]); box(g, [0.18, 0.2, 0.15], c.red, [0, 0.36, 0]); cyl(g, 0.05, 0.05, 0.42, 6, c.brass, [-0.14, 0.42, 0]);
  box(g, [0.13, 0.55, 0.12], c.red, [0, 0.98, 0]); limb(g, [0, 1.3, 0], [0, 2.0, 0], 0.035, 0.032, c.steelD); box(g, [0.1, 0.13, 0.1], c.dark, [0, 2.0, 0]);
  cyl(g, 0.17, 0.17, 0.14, 8, c.brass, [0, 1.32, 0], [Math.PI / 2, 0, 0]); cyl(g, 0.07, 0.07, 0.18, 6, c.dark, [0, 1.32, 0], [Math.PI / 2, 0, 0]);
  const q = (a, b, d, n = 9) => Array.from({ length: n + 1 }, (_, i) => { const t = i / n, u = 1 - t; return [u * u * a[0] + 2 * u * t * b[0] + t * t * d[0], u * u * a[1] + 2 * u * t * b[1] + t * t * d[1]]; });
  const tip = [1.72, 0.42], out = q([-0.1, 1.55], [1.2, 1.75], tip), inn = q([0, 1.14], [1.02, 1.36], tip), edge = q([0.06, 1.06], [0.98, 1.27], tip);
  plate(g, [...out, ...inn.slice(0, -1).reverse()], 0.055, c.steel); plate(g, [...inn, ...edge.slice(0, -1).reverse()], 0.022, glow(0xffffff));
  const o2 = q([-0.06, 1.58], [1.17, 1.79], [1.6, 0.66]), i2 = q([0, 1.44], [1.1, 1.62], [1.6, 0.66]); plate(g, [...o2, ...i2.slice(0, -1).reverse()], 0.085, c.red);
  plate(g, [[-0.08, 1.5], [-0.5, 1.62], [-0.62, 1.38], [-0.08, 1.2]], 0.07, c.dark2); return g;
}
function cloak(p, neck, { len = 1.15, spread = 0.5, wind = [0, 0, 0], a = 2.15, seed = 1, cols = 16, rows = 6 }, c) {
  const pt = (i, j) => { let v = j / rows; const th = -a + (2 * a * i) / cols; if (j === rows) v += i % 2 ? 0.17 : -0.05; const r = 0.15 + spread * Math.pow(v, 0.75) * (1 + 0.2 * Math.sin(th * 5 + seed)); const w = Math.pow(v, 1.5); const wob = 0.09 * Math.sin(v * 6 + i * 0.9 + seed) * v; return [neck[0] + Math.sin(th) * r + wind[0] * w + wob, neck[1] - len * v + wind[1] * w + wob * 0.6, neck[2] - Math.cos(th) * r + wind[2] * w]; };
  const t = []; for (let j = 0; j < rows; j++) for (let i = 0; i < cols; i++) { const A = pt(i, j), B = pt(i + 1, j), D = pt(i, j + 1), E = pt(i + 1, j + 1); t.push(...A, ...D, ...B, ...B, ...D, ...E); }
  tris(p, t, lam(c.red, THREE.FrontSide)); tris(p, t, lam(c.redIn, THREE.BackSide));
}
export function hero(o = {}) {
  const c = o.ink ? INK : C, g = new THREE.Group(), k = { footL: [0.24, 0, 0.18], footR: [-0.24, 0, -0.16], hip: [0, 0.9, 0], chest: [0, 1.36, 0], head: [0, 1.68, 0.04], handR: [-0.46, 0.98, 0.28], handL: [0.42, 0.95, 0.2], dir: [-0.5, -0.65, 0.6], side: [0, 0, 1], cloak: {}, ...o };
  const mid = (a, b, d) => a.map((n, i) => (n + b[i]) / 2 + d[i]);
  for (const [f, s] of [[k.footL, 1], [k.footR, -1]]) {
    const h = [k.hip[0] + 0.1 * s, k.hip[1], k.hip[2]], ft = [f[0], f[1] + 0.1, f[2]], kn = mid(h, ft, [0.03 * s, 0.02, 0.13]);
    limb(g, h, kn, 0.115, 0.085, c.dark); limb(g, kn, ft, 0.1, 0.085, c.dark2); box(g, [0.15, 0.13, 0.33], c.dark, [f[0], f[1] + 0.065, f[2] + 0.06]); blob(g, 0.095, c.brass, kn, [1, 1, 0.9], 0, 0);
  }
  limb(g, k.hip, k.chest, 0.17, 0.2, c.dark2, 7); limb(g, [k.hip[0], k.hip[1] - 0.24, k.hip[2] - 0.02], [k.hip[0], k.hip[1] + 0.1, k.hip[2]], 0.31, 0.17, c.dark, 8); limb(g, [k.hip[0], k.hip[1] + 0.05, k.hip[2]], [k.hip[0], k.hip[1] + 0.13, k.hip[2]], 0.195, 0.19, c.brass, 8);
  for (const [h, s] of [[k.handR, -1], [k.handL, 1]]) { const sh = [k.chest[0] + 0.21 * s, k.chest[1] - 0.02, k.chest[2]], el = mid(sh, h, [0.09 * s, -0.08, -0.05]); limb(g, sh, el, 0.085, 0.07, c.dark2); limb(g, el, h, 0.075, 0.065, c.dark); blob(g, 0.085, c.wood, h, [1, 1, 1], 1, 0); limb(g, V(...h).lerp(V(...el), 0.22), V(...h).lerp(V(...el), 0.42), 0.09, 0.09, c.brass, 6); }
  const H = group(g, k.head); if (k.look) H.rotation.set(...k.look);
  blob(H, 0.185, c.skin, [0, 0, 0.03], [0.95, 1.08, 0.95], 2, 0.03);
  for (const s of [-1, 1]) box(H, [0.045, 0.07, 0.02], o.ink ? glow(0xffc21a) : 0x231a2c, [0.075 * s, 0.0, 0.2]);
  for (const [x, y, z, r] of [[-0.12, 0.13, 0.16, 0.5], [-0.03, 0.16, 0.18, 0.2], [0.07, 0.15, 0.18, -0.25], [0.15, 0.1, 0.13, -0.6]]) add(H, new THREE.ConeGeometry(0.075, 0.24, 4), c.hair, [x, y, z], [Math.PI - 0.25, 0, r]);
  chain(H, [[0.17, 0.03, 0.1], [0.23, -0.18, 0.14], [0.2, -0.4, 0.2], [0.17, -0.6, 0.2]], 0.075, 0.04, c.hair, 5); cyl(H, 0.06, 0.06, 0.06, 6, c.brass, [0.18, -0.56, 0.2]); add(H, new THREE.ConeGeometry(0.06, 0.16, 5), c.hair, [0.165, -0.67, 0.2], [Math.PI, 0, 0]);
  const hood = new THREE.SphereGeometry(0.285, 9, 7, Math.PI / 2 + 0.62, Math.PI * 2 - 1.24, 0, Math.PI * 0.78).toNonIndexed(), a = hood.attributes.position;
  for (let i = 0; i < a.count; i++) if (a.getZ(i) < 0) { const y = Math.max(0, a.getY(i)); a.setZ(i, a.getZ(i) * (1.15 + y * 3.4)); if (a.getZ(i) < -0.12) a.setY(i, a.getY(i) + y * 0.35); }
  hood.computeVertexNormals(); add(H, hood, lam(c.red, THREE.DoubleSide), [0, 0.04, -0.02]);
  cyl(g, 0.17, 0.27, 0.17, 9, c.red, [k.chest[0], k.chest[1] + 0.08, k.chest[2]]); cloak(g, [k.chest[0], k.chest[1] + 0.12, k.chest[2] - 0.02], k.cloak, c);
  plate(g, [[0, 0.09], [0.055, 0.02], [0.03, -0.06], [0, -0.1], [-0.03, -0.06], [-0.055, 0.02]], 0.03, c.brass, [k.chest[0], k.chest[1] + 0.04, k.chest[2] + 0.25]);
  const w = k.weapon === 'scythe' ? scythe(c) : gunblade(c), y = V(...k.dir).normalize(), x = V(...k.side); x.addScaledVector(y, -x.dot(y)).normalize(); w.quaternion.setFromRotationMatrix(new THREE.Matrix4().makeBasis(x, y, x.clone().cross(y))); w.position.set(...k.handR).addScaledVector(y, k.slide ?? 0); g.add(w);
  return tag(g, o.ink ? 0.33 : 1);
}
const EYE = 0xffd21f;
export function rootback() {
  const g = new THREE.Group(), hide = 0x5c2f63, hide2 = 0x74407a, iron = 0x3f4a63, rust = 0x6d5a78, bone = 0xf3e6c8, moss = [0x2f8f4e, 0x3fae52, 0x1f7a5a];
  blob(g, 1, hide, [0, 2.15, -0.7], [1.55, 1.5, 2.3], 2, 0.2, 3); blob(g, 1, hide2, [0, 2.75, 0.5], [1.45, 1.35, 1.45], 2, 0.22, 5); blob(g, 1, hide, [0, 1.95, 2.0], [0.95, 0.95, 1.25], 2, 0.16, 7);
  limb(g, [0, 1.7, 2.8], [0, 1.45, 3.55], 0.55, 0.42, hide2, 7); limb(g, [0, 1.45, 3.5], [0, 1.4, 3.68], 0.46, 0.46, 0xa86a94, 7); for (const s of [-1, 1]) box(g, [0.13, 0.2, 0.05], 0x35183a, [0.17 * s, 1.42, 3.69]);
  for (const s of [-1, 1]) {
    chain(g, [[0.42 * s, 1.35, 3.0], [0.95 * s, 1.2, 3.5], [1.15 * s, 1.6, 4.05], [0.98 * s, 2.25, 4.3]], 0.2, 0.03, bone); box(g, [0.24, 0.17, 0.08], glow(EYE), [0.56 * s, 2.3, 2.93], [0, 0.5 * s, -0.35 * s]); box(g, [0.46, 0.13, 0.2], hide2, [0.55 * s, 2.48, 2.9], [0, 0.4 * s, -0.4 * s]);
    add(g, new THREE.ConeGeometry(0.3, 0.75, 4), hide2, [0.75 * s, 2.95, 1.9], [0.2, 0, -0.7 * s]);
    for (const [z, y] of [[1.0, 1.7], [-1.9, 1.6]]) { limb(g, [0.95 * s, y, z], [1.15 * s, 0.75, z + 0.25], 0.55, 0.33, hide, 7); limb(g, [1.15 * s, 0.8, z + 0.25], [1.12 * s, 0.2, z + 0.1], 0.32, 0.28, hide2, 6); cyl(g, 0.32, 0.4, 0.34, 6, 0x2b1c30, [1.12 * s, 0.17, z + 0.12]); }
    limb(g, [0.9 * s, 2.0, 1.2], [0.5 * s, 0.75, 3.9], 0.12, 0.12, iron, 5);
    plate(g, [[0, 0], [1.75, 0.3], [2.05, 1.15], [1.1, 1.05], [0.05, 0.85]], 0.12, 0x8fa0bd, [0, 0.08, 4.75], [0.18, s > 0 ? 0.78 : Math.PI - 0.78, 0]);
    plate(g, [[0, 0], [1.75, 0.3], [1.72, 0.44], [0, 0.17]], 0.15, 0xe6eefa, [0, 0.07, 4.76], [0.18, s > 0 ? 0.78 : Math.PI - 0.78, 0]);
    for (const z of [-0.4, 0.5]) chain(g, [[1.5 * s, 2.0, z], [2.15 * s, 1.75, z - 0.1], [2.35 * s, 0.9, z + 0.05], [2.15 * s, 0.25, z + 0.5]], 0.13, 0.05, z > 0 ? iron : rust, 5);
  }
  const ring = add(g, new THREE.TorusGeometry(1.27, 0.17, 5, 12), iron, [0, 2.2, 1.25], [0.15, 0, 0]); ring.scale.set(1, 1.05, 1.4); for (let i = 0; i < 8; i++) { const a = i * 0.785; blob(g, 0.13, 0xb9c6dc, [Math.cos(a) * 1.4, 2.2 + Math.sin(a) * 1.45, 1.35], [1, 1, 1], 0, 0); }
  const r = rng(9); for (let i = 0; i < 16; i++) { const z = -2.3 + r() * 3.4, x = (r() - 0.5) * 2.0; blob(g, 0.42 + r() * 0.32, moss[i % 3], [x, 3.55 + 0.35 * Math.exp(-((z - 0.4) ** 2)) - x * x * 0.42 - Math.max(0, -z - 1) * 0.45, z], [1.15, 0.5, 1.15], 1, 0.3, i); }
  for (const [x, z, s] of [[-0.35, -0.5, 1], [0.5, 0.3, 0.75], [0.1, -1.6, 0.8]]) { limb(g, [x, 3.6, z], [x + 0.1, 3.75 + 0.85 * s, z - 0.1], 0.08, 0.05, 0x7a4a34, 5); blob(g, 0.55 * s, 0x8ad44b, [x + 0.1, 4.0 + 1.0 * s, z - 0.1], [1, 0.8, 1], 1, 0.3, x * 10); }
  const sack = group(g, [-1.65, 2.2, -1.1]); blob(sack, 0.62, 0xc9a56a, [0, 0, 0], [0.75, 1.05, 1], 1, 0.15, 4); cyl(sack, 0.2, 0.26, 0.2, 6, 0x8a6a3e, [0, 0.62, 0]); for (let i = 0; i < 5; i++) limb(sack, [0, 0.7, 0], [(r() - 0.6) * 0.8, 1.15 + r() * 0.3, (r() - 0.5) * 0.9], 0.05, 0.015, 0x5fc24a, 4);
  chain(g, [[0, 2.5, -2.9], [0.15, 2.9, -3.4], [0.3, 2.6, -3.8]], 0.12, 0.03, hide2, 5); return tag(g, 0.33);
}
export function seedling() { const g = new THREE.Group(); blob(g, 0.36, 0x7a4488, [0, 0.42, 0], [1, 1.1, 1], 1, 0.12, 2); for (const s of [-1, 1]) { box(g, [0.09, 0.13, 0.04], glow(EYE), [0.13 * s, 0.48, 0.35]); limb(g, [0.16 * s, 0.2, 0], [0.24 * s, 0, 0.12 * s], 0.06, 0.05, 0x3f2147, 5); } for (const a of [-0.7, 0, 0.7]) add(g, new THREE.ConeGeometry(0.1, 0.5, 4), 0x55c24f, [Math.sin(a) * 0.2, 0.95, 0], [0, 0, -a]); return tag(g, 0.33); }
export function car(col, wheels = true) { const g = new THREE.Group(); box(g, [1.7, 0.55, 3.7], col, [0, 0.62, 0]); add(g, new THREE.CylinderGeometry(0.98, 1.28, 0.62, 4), 0x31405e, [0, 1.18, -0.15], [0, Math.PI / 4, 0], [0.92, 1, 1.35]); box(g, [1.22, 0.08, 1.75], col, [0, 1.52, -0.15]); for (const s of [-1, 1]) { box(g, [0.36, 0.17, 0.06], 0xf2fbff, [0.55 * s, 0.68, 1.86]); if (wheels) for (const z of [-1.15, 1.15]) cyl(g, 0.36, 0.36, 0.26, 8, 0x26222f, [0.82 * s, 0.36, z], [0, 0, Math.PI / 2]); } box(g, [1.75, 0.13, 0.12], 0xcfd6e2, [0, 0.42, 1.86]); return g; }
export function craneKing() {
  const g = new THREE.Group(), body = 0x1f4f7a, body2 = 0x2f74a3, iron = 0x29334d, pale = 0xcfe0ee;
  for (const [x, z] of [[1, 1], [1, -1], [-1, -1], [-1, 1]]) { const k = [2.7 * x, 3.1, 2.0 * z], f = [3.4 * x, 0.25, 2.8 * z]; limb(g, [1.1 * x, 2.4, 0.9 * z], k, 0.42, 0.34, body2, 6); blob(g, 0.5, pale, k, [1, 1, 1], 1, 0.05); limb(g, k, f, 0.3, 0.42, iron, 6); limb(g, [1.9 * x, 2.4, 1.4 * z], [3.05 * x, 1.6, 2.4 * z], 0.1, 0.1, pale, 5); cyl(g, 0.62, 0.8, 0.4, 7, body, [f[0], 0.2, f[2]]); }
  cyl(g, 1.6, 1.8, 0.6, 9, iron, [0, 2.4, 0]); cyl(g, 1.35, 1.35, 0.35, 9, pale, [0, 2.85, 0]); box(g, [2.5, 1.7, 3.0], body, [0, 3.8, -0.4]); box(g, [2.6, 0.3, 3.1], body2, [0, 4.1, -0.4]); for (let i = 0; i < 5; i++) box(g, [0.26, 0.5, 0.05], i % 2 ? pale : iron, [-1.0 + i * 0.5, 3.3, 1.12]);
  box(g, [2.3, 1.2, 1.2], iron, [0, 3.7, -2.3]);
  const cab = group(g, [0, 4.9, 0.95]); box(cab, [1.75, 1.35, 1.35], body2); box(cab, [1.9, 0.18, 1.5], body, [0, 0.72, 0]); box(cab, [1.5, 0.75, 0.1], 0x141a2e, [0, 0.1, 0.68]); for (const s of [-1, 1]) box(cab, [0.42, 0.24, 0.06], glow(EYE), [0.38 * s, 0.14, 0.75], [0, 0, -0.28 * s]); box(cab, [1.3, 0.2, 0.2], pale, [0, -0.5, 0.72]);
  for (let i = 0; i < 5; i++) { const a = (i - 2) * 0.42; add(cab, new THREE.ConeGeometry(0.17, 0.75 + 0.3 * (i % 2 ? 0 : 1), 4), 0xe8edf5, [a * 1.0, 1.15 + (i % 2 ? 0 : 0.12), 0]); } box(cab, [2.0, 0.16, 0.5], 0xe8edf5, [0, 0.85, 0]);
  truss(g, [0, 4.7, -1.2], [4.2, 9.2, 3.4], 0.42, body2, 9); truss(g, [0, 4.7, -1.4], [-1.6, 7.6, -3.2], 0.3, iron, 4); limb(g, [-1.6, 7.6, -3.2], [4.2, 9.4, 3.4], 0.05, 0.05, pale, 4);
  limb(g, [4.2, 9.1, 3.4], [4.6, 6.0, 4.2], 0.05, 0.05, 0x26222f, 4); const m = group(g, [4.6, 5.7, 4.2]); cyl(m, 0.3, 0.5, 0.5, 8, iron, [0, 0.1, 0]); cyl(m, 1.35, 1.5, 0.55, 12, body, [0, -0.3, 0]); cyl(m, 1.25, 1.25, 0.14, 12, 0xdfe6ee, [0, -0.62, 0]);
  chain(g, [[-1.2, 3.9, 0.6], [-2.9, 4.6, 1.8], [-3.6, 3.1, 3.2]], 0.32, 0.22, body2, 6); chain(g, [[-3.6, 3.1, 3.2], [-3.6, 2.3, 3.5], [-3.2, 1.8, 3.9], [-2.7, 2.1, 4.1], [-2.8, 2.6, 4.0]], 0.2, 0.05, pale, 6); return tag(g, 0.33);
}
export function ferryman() {
  const g = new THREE.Group(), iron = 0x1f4d55, iron2 = 0x2f6f73, wood = 0x8a5f43; for (const s of [-1, 1]) chain(g, [[0.4 * s, 2.0, 0], [0.75 * s, 1.1, 0.35], [0.6 * s, 0.1, 0.1]], 0.16, 0.12, iron, 5);
  cyl(g, 0.95, 0.75, 0.35, 6, iron, [0, 2.1, 0]); for (let i = 0; i < 6; i++) { const a = i * 1.047 + 0.52; limb(g, [Math.sin(a) * 0.88, 2.2, Math.cos(a) * 0.88], [Math.sin(a) * 1.02, 4.0, Math.cos(a) * 1.02], 0.085, 0.085, iron2, 4); } add(g, new THREE.ConeGeometry(0.58, 1.75, 6), glow(0xff9a1a), [0, 3.05, 0]); add(g, new THREE.ConeGeometry(0.4, 1.15, 6), glow(0xffd24a), [0, 2.78, 0.28]); add(g, new THREE.ConeGeometry(0.24, 0.6, 6), glow(0xfff6d0), [0, 2.52, 0.5]);
  for (const s of [-1, 1]) box(g, [0.15, 0.32, 0.06], 0x14232c, [0.2 * s, 2.98, 0.82]);
  cyl(g, 1.05, 1.2, 0.2, 6, iron, [0, 4.05, 0]); cyl(g, 0.25, 1.5, 0.95, 6, iron2, [0, 4.6, 0]); cyl(g, 0.12, 0.25, 0.3, 6, iron, [0, 5.2, 0]); add(g, new THREE.TorusGeometry(0.28, 0.07, 5, 8), iron, [0, 5.55, 0]);
  for (let i = 0; i < 9; i++) { const a = Math.PI * 0.55 + i * 0.32; plate(g, [[-0.28, 0], [0.28, 0], [0.2, -1.5 - (i % 2) * 0.4], [0, -1.9 - (i % 2) * 0.4], [-0.2, -1.5]], 0.05, i % 2 ? 0x2d8c82 : 0x236f70, [Math.sin(a) * 1.05, 3.9, Math.cos(a) * 1.05], [0, a, 0]); }
  chain(g, [[-0.95, 3.6, 0.1], [-1.75, 3.0, 0.5], [-1.9, 2.5, 1.2]], 0.15, 0.12, iron2, 5); limb(g, [-1.5, 0.2, 1.9], [-2.4, 5.4, 0.3], 0.09, 0.09, wood, 5); box(g, [0.75, 1.5, 0.1], wood, [-1.37, 0.05, 2.1], [0.3, 0, -0.17]);
  chain(g, [[0.95, 3.6, 0.1], [1.8, 3.2, 0.5], [2.1, 2.7, 1.1]], 0.15, 0.12, iron2, 5); for (let i = 0; i < 6; i++) add(g, new THREE.TorusGeometry(0.13, 0.045, 4, 6), 0xaebccc, [2.1, 2.5 - i * 0.2, 1.12], [0, i % 2 ? 1.57 : 0, 0]); const an = group(g, [2.1, 0.75, 1.12]); limb(an, [0, 0.55, 0], [0, -0.35, 0], 0.08, 0.08, 0x8fa0bd, 5); box(an, [0.7, 0.1, 0.1], 0x8fa0bd, [0, 0.36, 0]); for (const s of [-1, 1]) chain(an, [[0, -0.35, 0], [0.38 * s, -0.22, 0], [0.55 * s, 0.1, 0]], 0.09, 0.03, 0x8fa0bd, 5);
  return tag(g, 0.33);
}
export function longClock() {
  const g = new THREE.Group(), w = 0x4b2f86, w2 = 0x6844ad, gold = 0xb9a2f0, cream = 0xf4ecff; for (const [x, z] of [[1, 1], [1, -1], [-1, 1], [-1, -1]]) chain(g, [[0.7 * x, 1.1, 0.4 * z], [1.25 * x, 0.85, 0.8 * z], [1.05 * x, 0, 0.95 * z]], 0.2, 0.1, w2, 5);
  box(g, [2.1, 0.55, 1.4], w2, [0, 1.25, 0]); box(g, [1.65, 2.7, 1.05], w, [0, 2.8, 0]); box(g, [1.15, 2.1, 0.12], 0x1d1238, [0, 2.8, 0.52]); limb(g, [0, 3.8, 0.66], [0.32, 2.3, 0.72], 0.045, 0.045, cream, 4); cyl(g, 0.32, 0.32, 0.12, 10, gold, [0.34, 2.15, 0.72], [Math.PI / 2, 0, 0]);
  box(g, [2.3, 1.95, 1.25], w2, [0, 5.0, 0]); cyl(g, 0.88, 0.88, 0.14, 12, cream, [0, 5.05, 0.66], [Math.PI / 2, 0, 0]); for (let i = 0; i < 12; i++) { const a = (i * Math.PI) / 6; box(g, [0.07, 0.17, 0.04], w, [Math.sin(a) * 0.72, 5.05 + Math.cos(a) * 0.72, 0.75], [0, 0, -a]); } for (const s of [-1, 1]) box(g, [0.26, 0.13, 0.05], glow(0xffb81f), [0.3 * s, 5.28, 0.77], [0, 0, -0.3 * s]);
  plate(g, [[-1.25, 0], [0, 0.95], [1.25, 0], [0.8, -0.1], [-0.8, -0.1]], 1.4, w, [0, 6.05, 0]); blob(g, 0.24, gold, [0, 7.15, 0], [1, 1.2, 1], 0, 0);
  for (const s of [-1, 1]) { for (let i = 0; i < 3; i++) cyl(g, 0.13, 0.13, 1.1 + i * 0.35, 6, gold, [s * (1.35 + i * 0.3), 4.5 + i * 0.17, -0.25]); }
  const blade = (l) => [[-0.09, 0], [0.09, 0], [0.24, l * 0.6], [0, l], [-0.24, l * 0.6]]; plate(g, blade(3.4), 0.07, 0xe9e4ff, [0.9, 3.9, 0.9], [0, 0, -1.05]); plate(g, blade(2.4), 0.07, 0xe9e4ff, [-0.9, 3.9, 0.9], [0, 0, 1.35]); blob(g, 0.24, gold, [0.9, 3.9, 0.9], [1, 1, 1], 0, 0); blob(g, 0.24, gold, [-0.9, 3.9, 0.9], [1, 1, 1], 0, 0); return tag(g, 0.33);
}
export function stormhorn() {
  const g = new THREE.Group(), wool = [0x4a63c9, 0x3c50ad, 0x5f7ae0], face = 0x27306b, horn = 0xe9e2f5, r = rng(4); blob(g, 1.1, wool[1], [0, 2.3, -0.4], [1.15, 1.05, 1.6], 1, 0.1);
  for (let i = 0; i < 30; i++) { const a = r() * 6.28, b = (r() - 0.35) * 1.9, y = Math.sin(b) * 1.15; blob(g, 0.48 + r() * 0.25, wool[i % 3], [Math.cos(a) * Math.cos(b) * 1.25, 2.35 + y, -0.4 + Math.sin(a) * Math.cos(b) * 1.75], [1, 1, 1], 1, 0.25, i); }
  for (const s of [-1, 1]) for (const z of [0.6, -1.4]) { limb(g, [0.65 * s, 1.6, z], [0.75 * s, 0.75, z + 0.1], 0.3, 0.17, face, 6); limb(g, [0.75 * s, 0.8, z + 0.1], [0.72 * s, 0.2, z], 0.17, 0.15, face, 5); cyl(g, 0.2, 0.28, 0.28, 6, 0x9fb0e0, [0.72 * s, 0.14, z + 0.03]); }
  blob(g, 0.62, face, [0, 3.05, 1.65], [0.85, 0.95, 1.05], 1, 0.12, 2); limb(g, [0, 2.95, 2.0], [0, 2.5, 2.65], 0.42, 0.28, 0x35408a, 6); for (const s of [-1, 1]) { box(g, [0.2, 0.13, 0.07], glow(EYE), [0.33 * s, 3.18, 2.17], [0, 0.45 * s, -0.3 * s]); const p = []; for (let i = 0; i < 12; i++) { const a = 1.7 - i * 0.52, R = 1.05 - i * 0.062; p.push([s * (0.45 + i * 0.1), 3.1 + Math.sin(a) * R, 1.15 + Math.cos(a) * R]); } chain(g, p, 0.36, 0.07, horn, 6); }
  add(g, new THREE.TorusGeometry(0.72, 0.1, 5, 10), 0x7b4d8f, [0, 2.45, 1.05], [0.5, 0, 0]); const b = group(g, [0, 1.55, 1.65]); cyl(b, 0.22, 0.55, 0.75, 8, 0xb8c4e6, [0, 0.1, 0]); cyl(b, 0.6, 0.6, 0.12, 8, 0xe4eafc, [0, -0.3, 0]); blob(b, 0.16, face, [0, -0.45, 0], [1, 1, 1], 0, 0);
  return tag(g, 0.33);
}
export function bolt(p, a, b, w, seed) { const r = rng(seed), A = V(...a), B = V(...b), q = [A]; for (let i = 1; i < 6; i++) q.push(A.clone().lerp(B, i / 6).add(V((r() - 0.5) * 0.9, 0, (r() - 0.5) * 0.5))); q.push(B); const g = group(p); for (let i = 0; i < q.length - 1; i++) { limb(g, q[i], q[i + 1], w * 0.5, w * 0.5, glow(0xffffff), 4); limb(g, q[i], q[i + 1], w, w, glow(0xffc21a, 0.55), 4); } return fx(g); }
