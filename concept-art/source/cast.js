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
export function car(col, wheels = true) { const g = new THREE.Group(); box(g, [1.7, 0.55, 3.7], col, [0, 0.62, 0]); add(g, new THREE.CylinderGeometry(0.98, 1.28, 0.62, 4), 0x31405e, [0, 1.18, -0.15], [0, Math.PI / 4, 0], [0.92, 1, 1.35]); box(g, [1.22, 0.08, 1.75], col, [0, 1.52, -0.15]); for (const s of [-1, 1]) { box(g, [0.36, 0.17, 0.06], 0xf2fbff, [0.55 * s, 0.68, 1.86]); if (wheels) for (const z of [-1.15, 1.15]) cyl(g, 0.36, 0.36, 0.26, 8, 0x26222f, [0.82 * s, 0.36, z], [0, 0, Math.PI / 2]); } box(g, [1.75, 0.13, 0.12], 0xcfd6e2, [0, 0.42, 1.86]); return g; }
