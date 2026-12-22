import * as THREE from 'three';
export { THREE };
export const V = (x, y, z) => new THREE.Vector3(x, y, z);
export const rng = (s) => () => { s |= 0; s = (s + 0x6d2b79f5) | 0; let t = Math.imul(s ^ (s >>> 15), 1 | s); t = (t + Math.imul(t ^ (t >>> 7), 61 | t)) ^ t; return ((t ^ (t >>> 14)) >>> 0) / 4294967296; };
export const lam = (c, side = THREE.FrontSide) => new THREE.MeshLambertMaterial({ color: c, flatShading: true, side });
export const glow = (c, o = 1) => new THREE.MeshBasicMaterial({ color: c, transparent: o < 1, opacity: o, side: THREE.DoubleSide });
const asMat = (m) => (m.isMaterial ? m : lam(m));
export function add(p, geo, m, pos = [0, 0, 0], rot = [0, 0, 0], scl = [1, 1, 1]) {
  const o = new THREE.Mesh(geo, asMat(m));
  o.position.set(...pos); o.rotation.set(...rot); o.scale.set(...scl);
  o.castShadow = o.receiveShadow = !o.material.isMeshBasicMaterial;
  p.add(o); return o;
}
export const fx = (o) => { o.traverse((c) => { c.userData.fx = true; c.castShadow = c.receiveShadow = false; }); return o; };
export const box = (p, s, m, pos, rot) => add(p, new THREE.BoxGeometry(...s), m, pos, rot);
export const cyl = (p, rt, rb, h, n, m, pos, rot) => add(p, new THREE.CylinderGeometry(rt, rb, h, n), m, pos, rot);
export function jitter(geo, amt, seed = 1) {
  const g = geo.index ? geo.toNonIndexed() : geo, a = g.attributes.position, map = new Map(), r = rng(seed);
  for (let i = 0; i < a.count; i++) {
    const k = [a.getX(i), a.getY(i), a.getZ(i)].map((n) => n.toFixed(3)).join();
    if (!map.has(k)) map.set(k, [r() - 0.5, r() - 0.5, r() - 0.5]);
    const d = map.get(k); a.setXYZ(i, a.getX(i) + d[0] * amt, a.getY(i) + d[1] * amt, a.getZ(i) + d[2] * amt);
  }
  g.computeVertexNormals(); return g;
}
export const blob = (p, r, m, pos, scl = [1, 1, 1], det = 1, amt = 0.25, seed = 1, rot) => add(p, jitter(new THREE.IcosahedronGeometry(r, det), amt * r, seed), m, pos, rot, scl);
export function limb(p, a, b, ra, rb, m, n = 6) {
  a = Array.isArray(a) ? V(...a) : a; b = Array.isArray(b) ? V(...b) : b;
  const d = b.clone().sub(a), o = add(p, new THREE.CylinderGeometry(rb, ra, d.length(), n), m);
  o.position.copy(a).addScaledVector(d, 0.5); o.quaternion.setFromUnitVectors(V(0, 1, 0), d.normalize()); return o;
}
export const chain = (p, pts, r0, r1, m, n = 6) => { for (let i = 0; i < pts.length - 1; i++) { const f = (k) => r0 + (r1 - r0) * (k / (pts.length - 1)); limb(p, pts[i], pts[i + 1], f(i), f(i + 1), m, n); } };
export const plate = (p, pts, depth, m, pos, rot) => { const s = new THREE.Shape(pts.map((q) => new THREE.Vector2(...q))); return add(p, new THREE.ExtrudeGeometry(s, { depth, bevelEnabled: false }).translate(0, 0, -depth / 2), m, pos, rot); };
export const group = (p, pos = [0, 0, 0], ry = 0, s = 1) => { const g = new THREE.Group(); g.position.set(...pos); g.rotation.y = ry; g.scale.setScalar(s); p?.add(g); return g; };
export const tag = (o, id) => { o.traverse((c) => { c.userData.id = id; }); return o; };
export function tris(p, arr, m) { const g = new THREE.BufferGeometry(); g.setAttribute('position', new THREE.Float32BufferAttribute(arr, 3)); g.computeVertexNormals(); return add(p, g, m); }
export function truss(p, a, b, w, m, n) {
  const A = V(...a), B = V(...b), d = B.clone().sub(A), u = V(0, 1, 0).cross(d).normalize().multiplyScalar(w), v = d.clone().cross(u).normalize().multiplyScalar(w);
  const c = [[1, 1], [1, -1], [-1, -1], [-1, 1]].map(([i, j]) => u.clone().multiplyScalar(i).add(v.clone().multiplyScalar(j)));
  c.forEach((q) => limb(p, A.clone().add(q), B.clone().add(q), w * 0.17, w * 0.17, m, 4));
  for (let i = 0; i < n; i++) for (let k = 0; k < 4; k++) limb(p, A.clone().addScaledVector(d, i / n).add(c[k]), A.clone().addScaledVector(d, (i + 1) / n).add(c[(k + 1) % 4]), w * 0.1, w * 0.1, m, 4);
}
export function arc(p, r0, r1, a0, a1, m, pos, rot = [0, 0, 0], n = 22) {
  const t = [];
  for (let i = 0; i < n; i++) { const f = (k) => { const u = k / n, a = a0 + (a1 - a0) * u, w = Math.sin(Math.PI * Math.min(1, u * 0.93 + 0.04)), mid = r1; return [[Math.sin(a) * (mid - (r1 - r0) * w), 0, Math.cos(a) * (mid - (r1 - r0) * w)], [Math.sin(a) * mid, 0, Math.cos(a) * mid]]; };
    const [a, b] = f(i), [c, d] = f(i + 1); t.push(...a, ...b, ...c, ...b, ...d, ...c); }
  const o = tris(p, t, m); o.position.set(...pos); o.rotation.set(...rot); return fx(o);
}
export function leaves(p, n, m, fn, size, seed) { const r = rng(seed); for (let i = 0; i < n; i++) { const [x, y, z] = fn(r, i / n), s = size * (0.5 + r()); const o = tris(p, [0, 0, -s, s * 0.45, 0, 0, 0, 0, s, 0, 0, s, -s * 0.45, 0, 0, 0, 0, -s], m); o.position.set(x, y, z); o.rotation.set(r() * 6, r() * 6, r() * 6); fx(o); } }

const post = (w, h, thick) => new THREE.ShaderMaterial({
  uniforms: { c: { value: null }, d: { value: null }, px: { value: new THREE.Vector2(1 / w, 1 / h) }, t: { value: thick } },
  vertexShader: 'varying vec2 u;void main(){u=uv;gl_Position=vec4(position.xy,0.,1.);}',
  fragmentShader: `varying vec2 u;uniform sampler2D c,d;uniform vec2 px;uniform float t;
  void main(){float s=texture2D(d,u).r,m=0.;
  for(int i=0;i<16;i++){float a=float(i)*.3927;vec2 o=vec2(cos(a),sin(a))*px*t;m=max(m,texture2D(d,u+o).r);m=max(m,texture2D(d,u+o*.5).r);}
  vec3 k=texture2D(c,u).rgb;
  if(m>s+.1){k=m>.9?vec3(1.):m>.55?mix(k,vec3(.0,.6,.72),.75):vec3(.012,.008,.03);}
  gl_FragColor=vec4(k,1.);
  #include <colorspace_fragment>
  }` });
let R, lastId;
export function render({ scene, camera }, w, h, { ss = 2, line = 2.2, pixel = 0 } = {}) {
  R ??= new THREE.WebGLRenderer({ antialias: false, preserveDrawingBuffer: true });
  const W = pixel ? Math.round(w / pixel) : w * ss, H = pixel ? Math.round(h / pixel) : h * ss;
  R.setPixelRatio(1); R.setSize(W, H, false); R.shadowMap.enabled = true; R.shadowMap.type = THREE.PCFShadowMap;
  camera.aspect = w / h; camera.updateProjectionMatrix();
  const A = new THREE.WebGLRenderTarget(W, H, { type: THREE.HalfFloatType, samples: pixel ? 0 : 4 }), B = new THREE.WebGLRenderTarget(W, H, { minFilter: THREE.NearestFilter, magFilter: THREE.NearestFilter });
  R.setRenderTarget(A); R.render(scene, camera);
  const saved = [], bg = scene.background, fog = scene.fog, ids = {};
  scene.background = new THREE.Color(0); scene.fog = null;
  scene.traverse((o) => { if (!o.isMesh) return; saved.push([o, o.material, o.visible]); if (o.userData.fx && !o.userData.solid) { o.visible = false; return; } const id = o.userData.solid ? 0.12 : o.userData.id ?? 0; o.material = ids[id] ??= new THREE.MeshBasicMaterial({ color: new THREE.Color().setRGB(id, 0, 0), side: THREE.DoubleSide }); });
  R.setRenderTarget(B); R.render(scene, camera);
  saved.forEach(([o, m, v]) => { o.material = m; o.visible = v; }); scene.background = bg; scene.fog = fog;
  const q = post(W, H, pixel ? 1 : line * ss); q.uniforms.c.value = A.texture; q.uniforms.d.value = B.texture;
  const s2 = new THREE.Scene(); s2.add(new THREE.Mesh(new THREE.PlaneGeometry(2, 2), q)); s2.children[0].frustumCulled = false;
  R.setRenderTarget(null); R.render(s2, new THREE.Camera());
  const cv = document.createElement('canvas'); cv.width = w; cv.height = h; const x = cv.getContext('2d');
  x.imageSmoothingEnabled = !pixel; x.imageSmoothingQuality = 'high'; x.drawImage(R.domElement, 0, 0, w, h);
  A.dispose(); lastId?.dispose(); lastId = B; return cv.toDataURL('image/png');
}
export function stage(bg, sun = [-9, 17, 7], ext = 20, warm = 0xfff0d2, sky = 0xcfe0ff, gnd = 0x7a62a8, di = 2.7, hi = 1.55) {
  const s = new THREE.Scene(); s.background = new THREE.Color(bg);
  const d = new THREE.DirectionalLight(warm, di); d.position.set(...sun); d.castShadow = true; d.shadow.mapSize.set(4096, 4096); d.shadow.bias = -0.0004; d.shadow.normalBias = 0.03; d.shadow.radius = 2;
  Object.assign(d.shadow.camera, { left: -ext, right: ext, top: ext, bottom: -ext, near: 0.5, far: 80 }); s.add(d, new THREE.HemisphereLight(sky, gnd, hi)); return s;
}
export function quiet(scene, tint, sat = 0.32, flat = 0.5, mid = 0.6, mix = 0.28) {
  const T = new THREE.Color(tint), seen = new Set(), h = {}, q = (c, k) => { c.getHSL(h); c.setHSL(h.h, h.s * (k ? 0.75 : sat), k ? h.l : h.l + (mid - h.l) * flat); return c.lerp(T, k ? 0.08 : mix); };
  scene.traverse((o) => { if (!o.isMesh) return; const id = o.userData.id ?? 0, m = o.material; if (id === 1 || id === 0.33) { m.fog = false; return; } if (o.userData.fx || seen.has(m)) { if (o.userData.fx) m.fog = false; return; } seen.add(m); const a = o.geometry.attributes.color; if (a) { const c = new THREE.Color(); for (let i = 0; i < a.count; i++) q(c.fromBufferAttribute(a, i), 0).toArray(a.array, i * 3); } else q(m.color, id === 0.66); });
}
export function measure({ scene, camera }, w, h) {
  const url = render({ scene, camera }, w, h, { ss: 1 }), px = document.createElement('canvas'); px.width = w; px.height = h; const x = px.getContext('2d'); x.drawImage(R.domElement, 0, 0); const d = x.getImageData(0, 0, w, h).data, id = new Uint8Array(w * h * 4); R.readRenderTargetPixels(lastId, 0, 0, w, h, id);
  const o = {}; for (let i = 0; i < w * h; i++) { const j = (h - 1 - Math.floor(i / w)) * w + (i % w), v = id[j * 4], n = v > 240 ? 'hero' : v > 140 ? 'usable' : v > 60 ? 'boss' : v > 10 ? 'danger' : 'world', [a, b, c] = [d[i * 4], d[i * 4 + 1], d[i * 4 + 2]], M = Math.max(a, b, c), S = M ? (M - Math.min(a, b, c)) / M : 0; (o[n] ??= [0, 0, 0]); o[n][0]++; o[n][1] += S; o[n][2] += (0.2126 * a + 0.7152 * b + 0.0722 * c) / 255; }
  return Object.fromEntries(Object.entries(o).map(([n, [c, s, l]]) => [n, { area: +((c / w / h) * 100).toFixed(1), sat: +(s / c).toFixed(2), light: +(l / c).toFixed(2) }]));
}
export const cam = (pos, at, fov) => { const c = new THREE.PerspectiveCamera(fov, 1, 0.1, 200); c.position.set(...pos); c.lookAt(...at); return c; };
