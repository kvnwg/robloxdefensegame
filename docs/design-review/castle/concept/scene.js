import * as THREE from 'three';
import { EffectComposer } from 'three/addons/postprocessing/EffectComposer.js';
import { RenderPass } from 'three/addons/postprocessing/RenderPass.js';
import { GTAOPass } from 'three/addons/postprocessing/GTAOPass.js';
import { UnrealBloomPass } from 'three/addons/postprocessing/UnrealBloomPass.js';
import { OutputPass } from 'three/addons/postprocessing/OutputPass.js';
import { SMAAPass } from 'three/addons/postprocessing/SMAAPass.js';

const Q = new URLSearchParams(location.search);
const MODE = Q.get('mode') || 'combo';
const W = +(Q.get('w') || 1600), H = +(Q.get('h') || 900);
let seed = 7; const R = () => { seed = (seed * 16807) % 2147483647; return (seed - 1) / 2147483646; };
const rr = (a, b) => a + (b - a) * R();
const C = h => new THREE.Color(h);

const scene = new THREE.Scene();
const sky = document.createElement('canvas'); sky.width = 4; sky.height = 512;
{ const g = sky.getContext('2d'), l = g.createLinearGradient(0, 0, 0, 512);
  l.addColorStop(0, '#2f6fc4'); l.addColorStop(.45, '#8cc3ee'); l.addColorStop(.62, '#d6e9f5'); l.addColorStop(1, '#f3e6cc');
  g.fillStyle = l; g.fillRect(0, 0, 4, 512); }
const skyT = new THREE.CanvasTexture(sky); skyT.colorSpace = THREE.SRGBColorSpace; scene.background = skyT;
scene.fog = new THREE.Fog(0xbdd8ea, 90, 330);
scene.add(new THREE.HemisphereLight(0xbfdcff, 0x7a8a4a, 1.25));
const sun = new THREE.DirectionalLight(0xffdfae, 3.6); sun.position.set(-46, 58, 40); sun.castShadow = true;
sun.shadow.mapSize.set(4096, 4096); Object.assign(sun.shadow.camera, { left: -70, right: 70, top: 60, bottom: -60, near: 1, far: 190 });
sun.shadow.bias = -0.0004; sun.shadow.normalBias = 0.05; scene.add(sun);

// boxes are collected and drawn as instances, one mesh per material kind
const bins = {}; const M4 = new THREE.Matrix4(), QT = new THREE.Quaternion(), V = new THREE.Vector3();
const KIND = {
  matte: () => new THREE.MeshStandardMaterial({ roughness: .88 }),
  metal: () => new THREE.MeshStandardMaterial({ roughness: .42, metalness: .55 }),
  gloss: () => new THREE.MeshStandardMaterial({ roughness: .22, metalness: .1 }),
  glow: () => new THREE.MeshBasicMaterial({ toneMapped: false }),
};
const base = new THREE.Matrix4(); const stack = [];
const push = (x, y, z, ry = 0, s = 1) => { stack.push(base.clone()); base.multiply(new THREE.Matrix4().compose(new THREE.Vector3(x, y, z), new THREE.Quaternion().setFromEuler(new THREE.Euler(0, ry, 0)), new THREE.Vector3(s, s, s))); };
const pop = () => base.copy(stack.pop());
const at = (x, y, z, ry, f, s) => { push(x, y, z, ry, s); f(); pop(); };
function box(x, y, z, w, h, d, col, kind = 'matte', rx = 0, ry = 0, rz = 0, jit = 0.05) {
  const c = col instanceof THREE.Color ? col.clone() : C(col);
  if (jit) c.multiplyScalar(1 + rr(-jit, jit));
  M4.compose(V.set(x, y, z), QT.setFromEuler(new THREE.Euler(rx, ry, rz)), new THREE.Vector3(w, h, d)).premultiply(base);
  (bins[kind] ||= []).push([M4.clone(), c]);
}
function mesh(geo, col, kind, x, y, z, o = {}) {
  const m = KIND[kind](); m.color = C(col); if (o.flat) m.flatShading = true; if (o.op) { m.transparent = true; m.opacity = o.op; m.depthWrite = false; }
  if (o.mul) m.color.multiplyScalar(o.mul);
  const me = new THREE.Mesh(geo, m); me.position.set(x, y, z); me.rotation.set(o.rx || 0, o.ry || 0, o.rz || 0); if (o.s) me.scale.set(...o.s);
  me.updateMatrix(); me.matrix.premultiply(base); me.matrixAutoUpdate = false; me.castShadow = kind !== 'glow' && !o.op; me.receiveShadow = kind !== 'glow'; scene.add(me); return me;
}
// ---- materials of a castle
const MAT = {
  timber: { wall: '#9a6a3c', alt: ['#8a5c32', '#a87646', '#93643a'], trim: '#5f3f22', roof: '#c4683a', roof2: '#a9532c', cloth: '#d23c32', glow: '#ffb14a', kind: 'matte', plank: true },
  stone: { wall: '#a9a6a0', alt: ['#b6b2aa', '#97948f', '#a29c92', '#bdb7ab'], trim: '#d9d2c2', roof: '#3f6fb0', roof2: '#345d96', cloth: '#2f63c0', glow: '#ffc766', kind: 'matte' },
  obsidian: { wall: '#3a3448', alt: ['#453d57', '#322c40', '#4d4461'], trim: '#6b5a86', roof: '#a8281f', roof2: '#84201b', cloth: '#ff5a1f', glow: '#ff7a24', kind: 'gloss', seam: '#ff5a12' },
  astral: { wall: '#e9e3f7', alt: ['#f4f0ff', '#d9d0f0', '#e2dcf6'], trim: '#f1c052', roof: '#6b46d6', roof2: '#5534b8', cloth: '#8f5cff', glow: '#9fe8ff', kind: 'gloss', seam: '#7fd8ff' },
};
const pick = a => a[Math.floor(R() * a.length)];
// a block of masonry: a core and jittered bricks on its four faces
function masonry(cx, y0, cz, w, h, d, m) {
  box(cx, y0 + h / 2, cz, w - .16, h, d - .16, C(m.wall).multiplyScalar(.72), m.kind, 0, 0, 0, 0);
  const ch = m.plank ? h : .62, n = Math.max(1, Math.round(h / ch)), hh = h / n;
  for (const [len, off, ax] of [[w, d / 2, 0], [w, -d / 2, 0], [d, w / 2, 1], [d, -w / 2, 1]]) {
    for (let i = 0; i < n; i++) {
      const L = m.plank ? .46 : 1.15, k = Math.max(1, Math.round(len / L)), ll = len / k, sh = m.plank ? 0 : (i % 2) * ll / 2;
      for (let j = 0; j <= k; j++) {
        let a = -len / 2 + j * ll - ll / 2 + sh, b = a + ll; a = Math.max(a, -len / 2); b = Math.min(b, len / 2); if (b - a < .08) continue;
        const t = .2 + R() * .09, u = (a + b) / 2, yy = y0 + (i + .5) * hh + (m.plank ? rr(-.05, .05) : 0);
        const seam = m.seam && R() < .035;
        const p = off + Math.sign(off) * (t / 2 - .1);
        if (ax === 0) box(cx + u, yy, cz + p, b - a - .055, hh - .055, t, seam ? m.seam : pick(m.alt), seam ? 'glow' : m.kind);
        else box(cx + p, yy, cz + u, t, hh - .055, b - a - .055, seam ? m.seam : pick(m.alt), seam ? 'glow' : m.kind);
      }
    }
  }
}
function crenels(cx, y, cz, w, d, m, s = .72) {
  const go = (len, f) => { const n = Math.max(2, Math.round(len / 1.45)); for (let i = 0; i < n; i++) f(-len / 2 + (i + .5) * len / n, len / n * .58); };
  for (const sgn of [-1, 1]) {
    go(w, (u, l) => { box(cx + u, y + s / 2, cz + sgn * (d / 2 - .22), l, s, .44, m.wall, m.kind); box(cx + u, y + s + .06, cz + sgn * (d / 2 - .22), l + .12, .14, .56, m.trim, m.kind); });
    go(d, (u, l) => { box(cx + sgn * (w / 2 - .22), y + s / 2, cz + u, .44, s, l, m.wall, m.kind); box(cx + sgn * (w / 2 - .22), y + s + .06, cz + u, .56, .14, l + .12, m.trim, m.kind); });
  }
}
function wall(x0, z0, x1, z1, m, h = 3.6) {
  const L = Math.hypot(x1 - x0, z1 - z0), a = Math.atan2(-(z1 - z0), x1 - x0);
  at((x0 + x1) / 2, 0, (z0 + z1) / 2, a, () => {
    masonry(0, 0, 0, L, h, 1.7, m); box(0, h + .1, 0, L, .22, 2.15, m.trim, m.kind); 
    const n = Math.round(L / 1.45);
    for (const s of [-1, 1]) for (let i = 0; i < n; i++) { const u = -L / 2 + (i + .5) * L / n; box(u, h + .55, s * .87, L / n * .58, .72, .4, m.wall, m.kind); box(u, h + .95, s * .87, L / n * .58 + .12, .13, .52, m.trim, m.kind); }
    const k = Math.max(1, Math.round(L / 4)); for (let i = 0; i < k; i++) { const u = -L / 2 + (i + .5) * L / k; for (const s of [-1, 1]) { box(u, h * .36, s * 1.05, .8, h * .72, .55, m.alt[0], m.kind); box(u, h * .74, s * 1.0, .92, .2, .65, m.trim, m.kind); } }
  });
}
function flag(x, y, z, m, s = 1) {
  box(x, y + 1.1 * s, z, .1, 2.2 * s, .1, '#5b432b');
  const g = new THREE.PlaneGeometry(1.7 * s, .95 * s, 8, 1), p = g.attributes.position;
  for (let i = 0; i < p.count; i++) { const u = p.getX(i) + .85 * s; p.setZ(i, Math.sin(u * 2.6) * .16 * s); p.setY(i, p.getY(i) * (1 - u * .16)); }
  g.computeVertexNormals(); const f = mesh(g, m.cloth, 'matte', x + .9 * s, y + 1.72 * s, z); f.material.side = THREE.DoubleSide;
  mesh(new THREE.SphereGeometry(.12 * s, 8, 6), '#ffd45a', 'metal', x, y + 2.25 * s, z);
}
function roof(x, y, z, w, h, m) { // stepped tiles
  const n = Math.round(h / .42);
  for (let i = 0; i < n; i++) { const t = i / n, ww = w * (1 - t) ** 1.12; if (ww < .15) break; box(x, y + (i + .5) * h / n, z, ww, h / n * 1.06, ww, i % 2 ? m.roof : m.roof2, m.kind === 'gloss' ? 'gloss' : 'matte'); }
}
function win(x, y, z, face, m, w = .42, h = 1.05) { // face: [nx,nz]
  const [nx, nz] = face, d = .12; const W = nx ? d : w, D = nx ? w : d;
  box(x + nx * .2, y, z + nz * .2, W + (nx ? 0 : .34), h + .34, D + (nx ? .34 : 0), m.trim, m.kind); box(x + nx * .24, y, z + nz * .24, W, h, D, m.glow, 'glow', 0, 0, 0, .1);
}
function banner(x, y, z, face, m, h = 2.4) { const [nx, nz] = face; box(x + nx * .3, y, z + nz * .3, nx ? .07 : .95, h, nx ? .95 : .07, m.cloth); box(x + nx * .33, y + .1, z + nz * .33, nx ? .07 : .34, .5, nx ? .34 : .07, '#ffd45a', 'metal', 0, 0, 0); box(x + nx * .3, y + h / 2, z + nz * .3, nx ? .16 : 1.2, .14, nx ? 1.2 : .16, m.trim); box(x + nx * .3, y - h / 2 - .1, z + nz * .3, nx ? .07 : .5, .3, nx ? .5 : .07, m.cloth); }
function tower(x, z, floors, m, o = {}) {
  const w = o.w || 3.7, fh = 3.1; let y = 0;
  box(x, .25, z, w + .9, .5, w + .9, m.trim, m.kind);
  for (let f = 0; f < floors; f++) {
    masonry(x, y, z, w, fh, w, m); y += fh; box(x, y, z, w + .42, .26, w + .42, m.trim, m.kind);
    for (const sx of [-1, 1]) for (const sz of [-1, 1]) for (let i = 0; i < 4; i++) box(x + sx * (w / 2 - .12), y - fh + (i + .5) * fh / 4, z + sz * (w / 2 - .12), .62 + (i % 2) * .2, fh / 4 - .07, .62 + ((i + 1) % 2) * .2, m.trim, m.kind);
    if (!(f === 0 && o.noLow)) { win(x, y - fh * .42, z + w / 2, [0, 1], m); win(x + w / 2, y - fh * .42, z, [1, 0], m); win(x - w / 2, y - fh * .42, z, [-1, 0], m); }
  }
  // corbels and an overhanging top
  for (const s of [-1, 1]) for (let i = 0; i < 4; i++) { const u = -w / 2 + (i + .5) * w / 4; box(x + u, y + .2, z + s * (w / 2 + .22), .32, .5, .5, m.trim, m.kind); box(x + s * (w / 2 + .22), y + .2, z + u, .5, .5, .32, m.trim, m.kind); }
  const W2 = w + 1.05; box(x, y + .62, z, W2, .44, W2, m.wall, m.kind); y += .84;
  if (o.top === 'roof') { box(x, y + .55, z, w - .3, 1.1, w - .3, m.wall, m.kind); for (const f of [[0, 1], [1, 0], [-1, 0]]) win(x + f[0] * (w / 2 - .2), y + .55, z + f[1] * (w / 2 - .2), f, m, .7, .6); crenels(x, y, z, W2, W2, m, .5); roof(x, y + 1.1, z, w + 1.2, o.rh || 4.2, m); flag(x, y + 1.1 + (o.rh || 4.2) - .5, z, m, .9); y += 1.1 + (o.rh || 4.2); }
  else crenels(x, y, z, W2, W2, m);
  return y;
}
function gate(x, z, m, big) {
  const w = 2.6, h = big ? 6.4 : 5; for (const s of [-1, 1]) tower(x + s * 3.5, z, big ? 2 : 1, m, { w, top: big ? 'roof' : '', rh: 3.2, noLow: true });
  masonry(x, 3.4, z, 4.6, 1.9, 2.4, m); box(x, 5.42, z, 5, .3, 2.9, m.trim, m.kind); crenels(x, 5.5, z, 4.8, 2.8, m, .6);
  for (let i = -3; i <= 3; i++) box(x + i * .62, 1.9 + .9, z + .5, .17, 2.3, .17, '#3a3d45', 'metal'); for (const y of [2.1, 2.9, 3.4]) box(x, y, z + .5, 4.4, .16, .2, '#3a3d45', 'metal');
  for (let i = -3; i <= 3; i++) box(x + i * .62, 1.56, z + .5, .1, .26, .1, '#7b818d', 'metal', 0, .78);
  box(x, .06, z + 3, 4.2, .12, 5, '#8a5f36'); banner(x - 1.55, 4.3, z + 1.2, [0, 1], m, 1.6); banner(x + 1.55, 4.3, z + 1.2, [0, 1], m, 1.6);
  box(x, 1.6, z - 1, 4.4, 3.4, .2, '#120e14', 'matte', 0, 0, 0, 0);
}
function keep(x, z, m, floors, spire) {
  const w = 7.4; const y = tower(x, z, floors, m, { w });
  for (const sx of [-1, 1]) for (const sz of [-1, 1]) at(x + sx * w / 2, y - 3.6, z + sz * w / 2, 0, () => { masonry(0, 0, 0, 1.9, 4.6, 1.9, m); box(0, 4.7, 0, 2.5, .3, 2.5, m.trim, m.kind); roof(0, 4.85, 0, 2.7, 2.9, m); mesh(new THREE.SphereGeometry(.16, 8, 6), '#ffd45a', 'metal', 0, 7.7, 0); });
  for (let f = 0; f < floors; f++) for (const s of [-1, 1]) win(x + s * 2.1, f * 3.1 + 1.8, z + w / 2, [0, 1], m, .5, 1.2);
  banner(x, 3.1 * floors - 3.6, z + w / 2 + .05, [0, 1], m, 3.6);
  masonry(x, y - .1, z, 4.3, 2.6, 4.3, m); box(x, y + 2.6, z, 4.9, .3, 4.9, m.trim, m.kind); for (const f of [[0, 1], [1, 0], [-1, 0]]) for (const s of [-1, 1]) win(x + f[0] * 2.15 + (f[1] ? s : 0), y + 1.3, z + f[1] * 2.15 + (f[0] ? s : 0), f, m, .5, 1.1);
  if (!spire) { roof(x, y + 2.75, z, 5.4, 5.2, m); flag(x, y + 7.4, z, m, 1.4); }
  return y + 2.75;
}
// ---- landscape
function tree(x, z, s) { at(x, 0, z, rr(0, 6), () => { box(0, .8, 0, .5, 1.7, .5, '#6b4a2a'); const g = pick(['#4f8f3a', '#5a9d41', '#457f35']); for (let i = 0; i < 4; i++) box(0, 1.9 + i * .95, 0, 2.7 - i * .65, 1, 2.7 - i * .65, g, 'matte', 0, i * .5); }, s); }
function land(R0 = 60) {
  const g = new THREE.PlaneGeometry(420, 420, 210, 210); g.rotateX(-Math.PI / 2); const p = g.attributes.position, col = [];
  const n = (x, z) => Math.sin(x * .07 + 1) * Math.cos(z * .06) + .5 * Math.sin(x * .17 + z * .13);
  for (let i = 0; i < p.count; i++) { const x = p.getX(i), z = p.getZ(i), r = Math.hypot(x, z), k = Math.min(1, Math.max(0, (r - R0) / 60)); const y = k * k * (7 + 9 * n(x, z)) - .02; p.setY(i, y);
    const path = z > 8 ? Math.max(0, 1 - Math.abs(x - Math.sin(z * .09) * 2.2) / 3.6) : 0; const c = C('#7fb24a').lerp(C('#94c25a'), .5 + .5 * Math.sin(x * .6) * Math.cos(z * .5)).multiplyScalar(1 + rr(-.04, .04)).lerp(C('#c9a56b'), Math.min(1, path * 1.7)); col.push(c.r, c.g, c.b); }
  g.setAttribute('color', new THREE.Float32BufferAttribute(col, 3)); g.computeVertexNormals();
  const m = new THREE.Mesh(g, new THREE.MeshStandardMaterial({ vertexColors: true, roughness: 1, flatShading: true })); m.receiveShadow = true; scene.add(m);
  for (let i = 0; i < 500; i++) { const a = rr(0, 6.28), r = rr(R0 * .55, 150), x = Math.cos(a) * r, z = Math.sin(a) * r; if (Math.abs(x) < 16 && z > 0 && z < 60) continue; const k = Math.min(1, Math.max(0, (r - R0) / 60)); if (R() < .55 && r > R0 * .8) at(0, k * k * (7 + 9 * n(x, z)), 0, 0, () => tree(x, z, rr(.8, 1.5))); }
  for (let i = 0; i < 900; i++) { const x = rr(-55, 55), z = rr(-40, 55); if (Math.abs(x) < 4 && z > 8) continue; box(x, .12, z, .1, rr(.2, .45), .1, pick(['#6aa03c', '#8cc552', '#a5d468']), 'matte', rr(-.2, .2), rr(0, 3)); }
  for (let i = 0; i < 60; i++) { const x = rr(-50, 50), z = rr(10, 50); box(x, .15, z, rr(.3, .9), rr(.3, .6), rr(.3, .8), '#a7a297', 'matte', rr(0, .4), rr(0, 3)); }
}
function goblin(x, z, ry, o = {}) {
  const g = o.col || pick(['#6fae3c', '#5f9c35', '#7dbb48']);
  at(x, o.y || 0, z, ry, () => { const t = o.tilt || 0, sw = rr(-.6, .6);
    box(-.22, .28, sw * .4, .28, .56, .3, '#4b3524', 'matte', sw); box(.22, .28, -sw * .4, .28, .56, .3, '#4b3524', 'matte', -sw); box(0, .86, 0, .84, .7, .56, o.armor || '#7a4f2c'); box(0, .62, 0, .9, .14, .62, '#3c2a1a');
    box(0, 1.52, .05, .92, .74, .78, g); box(-.62, 1.6, 0, .42, .2, .16, g, 'matte', 0, 0, .3); box(.62, 1.6, 0, .42, .2, .16, g, 'matte', 0, 0, -.3); for (const s of [-1, 1]) { box(s * .21, 1.6, .45, .18, .18, .04, '#fff3a8', 'glow', 0, 0, 0, 0); box(s * .15, 1.3, .46, .08, .14, .06, '#ffffff'); } box(0, 1.48, .5, .16, .16, .16, g);
    box(-.56, .92, .25, .22, .22, .62, g, 'matte', -.5); box(.56, .92, .25, .22, .22, .62, g, 'matte', -.7); box(.56, 1.35, .6, .1, 1.3, .1, '#6b4a2a', 'matte', .35); box(.56, 1.95, .82, .5, .42, .1, '#b9c0cb', 'metal', .35);
    if (o.wet) for (let i = 0; i < 9; i++) box(rr(-.6, .6), rr(.3, 2.1), rr(-.4, .6), .1, .2, .1, '#6fc8ff', 'glow');
    if (o.fire) for (let i = 0; i < 9; i++) box(rr(-.5, .5), rr(1.2, 2.7), rr(-.4, .4), rr(.14, .36), rr(.2, .5), rr(.14, .36), pick(['#ff7a1a', '#ffb52e', '#ff4a12']), 'glow', rr(0, 2), rr(0, 2));
  }, o.s || 1.05);
}
const bolt = (a, b, col, r = .07, amp = .5, n = 9, mul = 2.2) => { const A = new THREE.Vector3(...a), B = new THREE.Vector3(...b), pts = [A]; for (let i = 1; i < n; i++) { const p = A.clone().lerp(B, i / n); p.x += rr(-amp, amp); p.y += rr(-amp, amp); p.z += rr(-amp, amp); pts.push(p); } pts.push(B);
  for (let i = 0; i < pts.length - 1; i++) { const d = pts[i + 1].clone().sub(pts[i]), c = new THREE.Mesh(new THREE.CylinderGeometry(r, r, d.length() + r, 6), new THREE.MeshBasicMaterial({ color: C(col).multiplyScalar(mul), toneMapped: false, fog: false })); c.position.copy(pts[i]).addScaledVector(d, .5); c.quaternion.setFromUnitVectors(new THREE.Vector3(0, 1, 0), d.normalize()); scene.add(c); } };
const glowLight = (x, y, z, col, i = 40, d = 14) => { const l = new THREE.PointLight(col, i, d, 1.8); l.position.set(x, y, z).applyMatrix4(base); scene.add(l); };
const smoke = (x, y, z, n, col = '#d8d2cc', s = 1) => { for (let i = 0; i < n; i++) { const t = i / n; mesh(new THREE.IcosahedronGeometry((.35 + t * .9) * s, 1), col, 'matte', x + Math.sin(i * 1.3) * .3 + t * 1.6, y + t * 5 * s, z + rr(-.3, .3), { op: .62 * (1 - t) + .08, flat: true }).castShadow = false; } };
function log(x, y, z, len, r, ry, spin, fire) {
  const ax = new THREE.Euler(0, ry, 0); const g = new THREE.CylinderGeometry(r, r, len, 10); g.rotateZ(Math.PI / 2);
  mesh(g, '#8b5a2f', 'matte', x, y, z, { ry, flat: true }); for (const s of [-1, 1]) { const e = new THREE.CylinderGeometry(r * .86, r * .86, .06, 10); e.rotateZ(Math.PI / 2); e.translate(s * (len / 2 + .02), 0, 0); mesh(e, '#e0b478', 'matte', x, y, z, { ry }); const b = new THREE.CylinderGeometry(r * 1.07, r * 1.07, .2, 10); b.rotateZ(Math.PI / 2); b.translate(s * len * .32, 0, 0); mesh(b, '#4a4d55', 'metal', x, y, z, { ry, flat: true }); }
  if (fire) at(x, y, z, ry, () => { for (let i = 0; i < 15; i++) { const t = rr(-len / 2, len / 2), a = rr(.5, 3.4); box(t, Math.sin(a) * r * 1.15 + rr(0, .5), Math.cos(a) * r - rr(0, .5), rr(.12, .3), rr(.18, .5), rr(.12, .3), pick(['#ff6a10', '#ff9a1e', '#ff3a08', '#ffb52e']), 'glow', rr(0, 2), rr(0, 2)); } });
}
const cam = new THREE.PerspectiveCamera(32, W / H, .5, 700);
const labels = [];
// ---- picture 1: the same castle growing
function castleTimber(m) { // about 10 parts
  tower(-5, 0, 2, m, { top: 'roof', rh: 3.4 }); wall(-3.2, 0, -.6, 0, m, 3); gateSmall(2.1, 0, m); wall(4.8, 0, 7.2, 0, m, 3); tower(9, 0, 1, m); 
}
function gateSmall(x, z, m) { for (const s of [-1, 1]) { masonry(x + s * 2.1, 0, z, 1.1, 4.4, 1.6, m); box(x + s * 2.1, 4.5, z, 1.5, .25, 2, m.trim); } box(x, 4.2, z, 5.6, .7, 1.3, m.trim); box(x, 4.8, z, 4.6, .5, 1.6, m.wall); for (let i = -2; i <= 2; i++) box(x + i * .6, 1.75, z, .5, 3.5, .22, m.alt[0]); box(x, 1, z + .15, 3.1, .22, .2, '#3a3d45', 'metal'); box(x, 2.6, z + .15, 3.1, .22, .2, '#3a3d45', 'metal'); flag(x, 5, z, m, .9); }
function ringCastle(m, half, tall, big, spire) {
  const h = half; for (const [sx, sz] of [[-1, 1], [1, 1], [-1, -1], [1, -1]]) tower(sx * h, sz * h, sz > 0 ? tall : tall + 1, m, { top: 'roof', rh: big ? 5 : 3.8 });
  wall(-h + 1.7, h, -4.7, h, m); wall(4.7, h, h - 1.7, h, m); gate(0, h, m, big); wall(-h, h - 1.7, -h, -h + 1.7, m); wall(h, h - 1.7, h, -h + 1.7, m); wall(-h + 1.7, -h, h - 1.7, -h, m);
  return keep(0, -1.5, m, big ? 5 : 3, spire);
}
if (MODE === 'grow') {
  land(75); const st = Q.get('stage');
  if (st === '1') { castleTimber(MAT.timber); cam.position.set(-13, 13, 43); cam.lookAt(1.6, 3.9, 0); for (let i = 0; i < 6; i++) goblin(rr(-6, 9), rr(9, 14), 3.14 + rr(-.3, .3)); }
  if (st === '2') { ringCastle(MAT.stone, 9.5, 2, false); cam.position.set(-26, 22, 57); cam.lookAt(.4, 6.6, 0); for (let i = 0; i < 14; i++) goblin(rr(-8, 8), rr(17, 25), 3.14 + rr(-.3, .3)); }
  if (st === '3') {
    const m = MAT.obsidian, a = MAT.astral; const y = ringCastle(m, 13, 3, true, true);
    for (const s of [-1, 1]) { tower(s * 6.2, -9.5, 6, m, { top: 'roof', rh: 6 }); wall(s * 5.6, -9.5, s * 3.4, -5, m, 9); tower(s * 13, 0, 3, m, { top: 'roof', rh: 4.6 }); at(0, 0, 0, 0, () => wall(s * 12.2, 0, s * 4.2, -1.4, m, 6.6)); }
    roof(0, y, -1.5, 5.6, 8.4, m); flag(0, y + 7.6, -1.5, m, 2); glowLight(0, 5, 22, 0xff6a20, 90, 30);
    for (const s of [-1, 1]) glowLight(s * 9, 6, 18, 0xff6a20, 90, 22);
    cam.position.set(-35, 30, 76); cam.lookAt(.4, 11.4, 0); for (let i = 0; i < 26; i++) goblin(rr(-11, 11), rr(21, 32), 3.14 + rr(-.3, .3));
  }
}
// ---- picture 3: the same kit, three players
Object.assign(MAT, {
  sand: { wall: '#dcb878', alt: ['#e6c68c', '#cfa866', '#d8b274', '#ecd09a'], trim: '#f6e7c4', roof: '#1f9d94', roof2: '#17837b', cloth: '#e8622c', glow: '#ffcf72', kind: 'matte' },
  ice: { wall: '#a9d8ee', alt: ['#bfe6f7', '#93c9e4', '#d3f0fb', '#a2d3ea'], trim: '#f4fbff', roof: '#4b7fd1', roof2: '#3c6bb8', cloth: '#ffffff', glow: '#e9fbff', kind: 'gloss' },
  marble: { wall: '#ece7dd', alt: ['#f5f1e8', '#ddd6c8', '#e8e2d5'], trim: '#e2b04a', roof: '#d9566f', roof2: '#bd4259', cloth: '#d9566f', glow: '#ffd98a', kind: 'matte' },
});
function ring(x, y0, z, r, h, m) {
  const cyl = new THREE.CylinderGeometry(r - .1, r - .1, h, 24); mesh(cyl, '#' + C(m.wall).multiplyScalar(.72).getHexString(), m.kind, x, y0 + h / 2, z);
  const n = Math.max(1, Math.round(h / .62)), hh = h / n, k = Math.max(10, Math.round(6.283 * r / 1.05));
  for (let i = 0; i < n; i++) for (let j = 0; j < k; j++) { const a = (j + (i % 2) / 2) / k * 6.283, t = .22 + R() * .09, seam = m.seam && R() < .03; box(x + Math.sin(a) * (r - .02), y0 + (i + .5) * hh, z + Math.cos(a) * (r - .02), 6.283 * r / k - .04, hh - .055, t, seam ? m.seam : pick(m.alt), seam ? 'glow' : m.kind, 0, a, 0); }
}
const disc = (x, y, z, r, h, col, kind) => mesh(new THREE.CylinderGeometry(r, r, h, 24), col, kind, x, y, z);
function rtower(x, z, r, floors, m, o = {}) {
  let y = o.y0 || 0; const fh = 3.1; if (!y) disc(x, .25, z, r + .4, .5, m.trim, m.kind); else mesh(new THREE.CylinderGeometry(r + .25, r * .25, 1.9, 24), m.trim, m.kind, x, y - .95, z);
  for (let f = 0; f < floors; f++) { ring(x, y, z, r, fh, m); y += fh; disc(x, y, z, r + .22, .26, m.trim, m.kind); for (const a of o.win || [-.55, .5, 1.5]) at(x, y - fh * .45, z, a, () => win(0, 0, r - .06, [0, 1], m, .44, 1.1)); }
  const R2 = r + .5; disc(x, y + .3, z, R2, .4, m.wall, m.kind); y += .5;
  if (o.top !== 'cone' || o.cren) { const k = Math.round(R2 * 3.6); for (let j = 0; j < k; j++) { const a = j / k * 6.283; box(x + Math.sin(a) * (R2 - .2), y + .3, z + Math.cos(a) * (R2 - .2), 6.283 * R2 / k * .56, .66, .4, m.wall, m.kind, 0, a); } }
  if (o.top === 'cone') { const h = o.rh || r * 3; const n = Math.round(h / .42); for (let i = 0; i < n; i++) { const t = i / n, rr0 = (r + .75) * (1 - t) ** 1.12; if (rr0 < .06) break; mesh(new THREE.CylinderGeometry(rr0 * .95, rr0, h / n * 1.05, 20), i % 2 ? m.roof : m.roof2, m.kind === 'gloss' ? 'gloss' : 'matte', x, y + (i + .5) * h / n, z, { flat: true }); } flag(x, y + h - .5, z, m, .9); y += h; }
  if (o.top === 'dome') { disc(x, y + .4, z, r * .82, .8, m.wall, m.kind); mesh(new THREE.SphereGeometry(r * .98, 24, 14, 0, 6.283, 0, 1.75), m.roof, 'gloss', x, y + .95, z, { s: [1, 1.16, 1] }); for (let j = 0; j < 8; j++) at(x, y + .95, z, j * .785, () => { const t = new THREE.TorusGeometry(r, .06, 6, 16, 1.57); mesh(t, m.trim, 'metal', 0, 0, 0, { s: [1, 1.17, 1] }); }); mesh(new THREE.ConeGeometry(.16, 1.5, 8), '#ffd45a', 'metal', x, y + .95 + r * 1.14 + .6, z); y += 1 + r * 1.2; }
  return y;
}
function bridge(x0, z0, x1, z1, y, m, roofed) {
  const L = Math.hypot(x1 - x0, z1 - z0), a = Math.atan2(-(z1 - z0), x1 - x0);
  at((x0 + x1) / 2, y, (z0 + z1) / 2, a, () => { box(0, 0, 0, L, .5, 2, m.trim, m.kind); for (const s of [-1, 1]) { box(0, .55, s * .85, L, .7, .28, m.wall, m.kind); const n = Math.max(2, Math.round(L / 1.3)); for (let i = 0; i < n; i++) box(-L / 2 + (i + .5) * L / n, 1.1, s * .85, L / n * .5, .5, .34, m.wall, m.kind); }
    const n = 12; for (let i = 0; i < n; i++) { const u = -1 + 2 * (i + .5) / n, d = .3 + 1.9 * (1 - Math.sqrt(1 - u * u * .98)) ; box(u * L / 2, -.2 - d / 2, 0, L / n * 1.02, d, 1.5, pick(m.alt), m.kind); }
    if (roofed) { for (const s of [-1, 1]) for (let i = 0; i <= 3; i++) box(-L / 2 + i * L / 3, 1.7, s * .8, .2, 2.4, .2, m.trim, m.kind); for (let i = 0; i < 4; i++) box(0, 3 + i * .3, 0, L, .32, 2.5 - i * .62, i % 2 ? m.roof : m.roof2); } });
}
function stair(x, z, ry, n, m) { at(x, 0, z, ry, () => { for (let i = 0; i < n; i++) box(0, (i + 1) * .19, -i * .5, 2.4, (i + 1) * .38, .52, i % 2 ? m.wall : m.alt[0], m.kind); }); }
if (MODE === 'free') {
  land(75); const st = Q.get('stage');
  if (st === '1') { // tall: a crooked bunch of spires joined high up
    const a = MAT.astral, b = MAT.obsidian, p = { ...a, wall: '#cfc3ee', alt: ['#dcd2f5', '#c0b2e6', '#d3c8f0'] };
    rtower(0, -3, 3, 8, a, { top: 'cone', rh: 11 }); rtower(-6.8, 1, 2, 6, p, { top: 'cone', rh: 7 }); rtower(6.4, 1.6, 1.9, 4, p, { top: 'cone', rh: 6.5 }); rtower(3.4, -8, 1.7, 9, p, { top: 'cone', rh: 6 }); rtower(-4, 6.4, 1.6, 2, a, { top: 'cone', rh: 5 }); 
    rtower(3.2, -1.2, 1.25, 2, a, { y0: 17, top: 'cone', rh: 5 }); rtower(-2.9, -1, 1.1, 1, p, { y0: 21, top: 'cone', rh: 4 }); rtower(-8.7, 2.4, .95, 1, a, { y0: 12.5, top: 'cone', rh: 3.6 });
    bridge(-5.2, .2, -2.6, -1.6, 14.2, a, true); bridge(4.9, .7, 2.6, -1, 9.4, a, true); bridge(-6, 2.8, -4.6, 5, 5.2, p); gate(2.6, 7, a, false); wall(-2.6, 6.6, -2.2, 6.8, p, 3.2);
    glowLight(0, 9, 7, 0x9f7cff, 90, 26); cam.position.set(-30, 23, 80); cam.lookAt(-.4, 17.4, 0); for (let i = 0; i < 12; i++) goblin(rr(-4, 9), rr(14, 21), 3.14 + rr(-.3, .3));
  }
  if (st === '2') { // wide: a low eight-sided fort with domes
    const m = MAT.sand, r = 14, P = [...Array(8)].map((_, i) => { const a = Math.PI / 8 + i * Math.PI / 4; return [Math.sin(a) * r, Math.cos(a) * r]; });
    P.forEach(([x, z], i) => { rtower(x, z, 1.9, i % 2 ? 1 : 2, m, { top: 'dome' }); const [x1, z1] = P[(i + 1) % 8], L = Math.hypot(x1 - x, z1 - z), ux = (x1 - x) / L, uz = (z1 - z) / L; if (i !== 7) wall(x + ux * 1.7, z + uz * 1.7, x1 - ux * 1.7, z1 - uz * 1.7, m, 3); });
    gate(0, 12.9, m, false); rtower(0, -1, 4.4, 2, m, { top: 'dome', win: [-1, -.35, .35, 1] }); for (const s of [-1, 1]) { rtower(s * 6.6, -2, 1.3, 4, m, { top: 'dome' }); bridge(s * 5.5, -1.7, s * 4, -1.3, 6, m); }
    stair(0, 6.4, 0, 6, m); cam.position.set(-27, 27, 62); cam.lookAt(.4, 4.4, 0); for (let i = 0; i < 14; i++) goblin(rr(-8, 8), rr(20, 28), 3.14 + rr(-.3, .3));
  }
  if (st === '3') { // lopsided: rooms piled on one another, every one from something else
    const t = MAT.timber, s = MAT.stone, i = MAT.ice, o = MAT.obsidian, q = MAT.marble; const room = (x, y, z, w, h, d, m, ws = 1, prop = false) => { masonry(x, y, z, w, h, d, m); box(x, y + h, z, w + .4, .28, d + .4, m.trim, m.kind); box(x, y + .1, z, w + .3, .24, d + .3, m.trim, m.kind); for (let k = 0; k < ws; k++) win(x - w / 2 + (k + .5) * w / ws, y + h * .52, z + d / 2, [0, 1], m, .5, 1.1); win(x - w / 2, y + h * .52, z, [-1, 0], m, .5, 1.1); win(x + w / 2, y + h * .52, z, [1, 0], m, .5, 1.1); if (prop) for (const k of [-1, 1]) box(x + k * (w / 2 - .5), y - .9, z + d / 2 - .8, .34, 2.3, .34, MAT.timber.trim, 'matte', .7); };
    room(-2, 0, 0, 9, 4, 7.4, s, 3); room(-4, 4.1, .8, 6.4, 3.6, 7, t, 2, true); room(-2.4, 7.8, .2, 7.6, 3.2, 5.6, q, 3); room(-5.4, 11.1, .6, 4.4, 3.4, 4.6, i, 1, true); room(-5, 14.6, .4, 5.4, 3, 5, t, 2); roof(-5, 17.7, .4, 6.4, 5.4, t); flag(-5, 22.4, .4, t, 1.4);
    rtower(1.6, 0, 1.7, 2, o, { y0: 11.2, top: 'cone', rh: 5.4 }); rtower(7.6, 1, 2.2, 5, i, { top: 'cone', rh: 6.4 }); bridge(5.8, .8, 1.6, .4, 9.4, t, true); rtower(1.8, 3, 1, 1, q, { y0: 5.6, top: 'cone', rh: 3.4 });
    wall(9.4, 1.8, 14.4, 5, o, 3.6); tower(16, 6.2, 1, o, { top: 'roof', rh: 3.4 }); wall(-6.7, 1.6, -11, 5, s, 3.2); rtower(-12.6, 6, 1.7, 1, q, { top: 'dome' }); at(0, 0, 0, 0, () => gate(4.2, 9, s, false)); wall(-.6, 9, -11, 7, t, 3); wall(9, 8.8, 14.4, 7, q, 3);
    glowLight(12, 4, 9, 0xff6a20, 50, 14); cam.position.set(-26, 21, 60); cam.lookAt(1.6, 9.8, 0); for (let k = 0; k < 13; k++) goblin(rr(-6, 13), rr(16, 23), 3.14 + rr(-.3, .3));
  }
}
// ---- picture 2: the combos
if (MODE === 'combo') {
  land(80); const m = MAT.stone, h = 12;
  const iron = { ...m, wall: '#7d8794', alt: ['#8b95a3', '#6f7986', '#7a8492'], trim: '#c2cad6', kind: 'metal' };
  // front: log tower left, tar gate, storm-iron wall right
  const ly = tower(-h, h, 3, m, {}); wall(-h + 1.7, h, -4.7, h, m); gate(0, h, m, false); wall(4.7, h, h - 1.7, h, iron, 3.8); tower(h, h, 2, iron, {}); const lt = tower(h, .6, 2, m, {});
  wall(-h, h - 1.7, -h, -h + 1.7, m); wall(h, h - 1.7, h, -h + 1.7, iron, 3.8); wall(-h + 1.7, -h, h - 1.7, -h, m); tower(-h, -h, 3, m, { top: 'roof' }); 
  const cy = tower(h, -h, 4, m, {}); keep(0, -5, m, 4, false);
  // the storm spire stands on the front right iron tower's neighbour
  // forge under the log tower
  at(-h, 0, h, 0, () => { box(0, 1.35, 2.02, 2.1, 2.3, .3, '#3a2a24'); box(0, 1.15, 2.14, 1.6, 1.8, .2, '#ff8a2a', 'glow', 0, 0, 0, 0); for (let i = 0; i < 16; i++) box(rr(-.7, .7), rr(.35, .8), 2.3, .3, .26, .26, pick(['#ffcf5a', '#ff6a18', '#ff9a30']), 'glow', rr(0, 1), rr(0, 1)); box(0, 2.65, 2.15, 2.7, .4, .6, m.trim); glowLight(0, 1.6, 4, 0xff7a20, 38, 12);
    masonry(-2.7, 0, .2, 1.5, 11.6, 1.5, { ...m, wall: '#8b5a48', alt: ['#9a6450', '#7d4f3f', '#a56c56'] }); box(-2.7, 11.7, .2, 1.9, .35, 1.9, m.trim); box(-2.7, 11.95, .2, 1, .2, 1, '#ff8a2a', 'glow'); smoke(-2.7, 12.6, .2, 9); });
  // log roller on top
  at(-h, ly, h, 0, () => { box(0, .35, 0, 3.2, .7, 3, '#6b4a2a'); for (const s of [-1, 1]) { box(s * 1.45, 1.2, -.2, .3, 2.2, 3, '#7d5732'); box(s * 1.45, 1.5, 1.9, .34, .4, 2.6, '#5f3f22', 'matte', .38); } box(0, 1.15, 1.9, 2.7, .18, 2.8, '#9a6a3c', 'matte', .38); 
    log(0, 1.6, -.9, 2.5, .48, 0); log(0, 1.62, .1, 2.5, .48, 0); log(0, 2.42, -.4, 2.5, .48, 0); log(0, 1.65, 1.7, 2.5, .48, 0); });
  // the logs' run
  log(-h, 7.2, h + 5.2, 2.6, .55, .12, 0, true); log(-h + .4, .58, h + 9.5, 2.8, .58, .1, 0, true); log(-h + .8, .58, h + 15.5, 2.8, .58, .05, 0, true);
  for (let i = 0; i < 60; i++) { const t = R(); box(-h + rr(-1.1, 1.1) + t * .8, .12, h + 5 + t * 10, rr(.2, .6), rr(.1, .7), rr(.2, .6), pick(['#ff7a1a', '#ffb52e', '#ff4a12']), 'glow', 0, rr(0, 3)); } glowLight(-h, 1.6, h + 12, 0xff7a20, 34, 13);
  goblin(-h - .8, h + 17.6, 2.4, { y: 1.5, fire: 1 }); goblin(-h + 2.2, h + 17.2, 4, { y: 2.3, fire: 1 }); goblin(-h + 1, h + 18.8, 3.3, { y: .7, fire: 1 }); for (let i = 0; i < 6; i++) goblin(-h + rr(-2.6, 3), h + rr(20, 24.5), 3.1 + rr(-.3, .3));
  // tar kettle over the gate
  at(0, 5.6, h + 1.5, 0, () => { for (const s of [-1, 1]) { box(s * 1.5, .8, 0, .26, 2, .26, '#5f3f22'); } box(0, 1.8, 0, 3.3, .24, .26, '#5f3f22'); mesh(new THREE.SphereGeometry(1.05, 14, 10, 0, 6.29, 1.35, 1.8), '#33353c', 'metal', 0, 1.55, .1, { rx: .7 }).material.side = THREE.DoubleSide; });
  { const pts = [[0, 6.5, h + 2.5], [0, 6.2, h + 3.2], [.05, 4.6, h + 3.6], [0, 2.2, h + 3.75], [0, .1, h + 3.8]].map(p => new THREE.Vector3(...p)); mesh(new THREE.TubeGeometry(new THREE.CatmullRomCurve3(pts), 30, .42, 8), '#17131a', 'gloss', 0, 0, 0); }
  { const s = new THREE.Shape(); for (let i = 0; i <= 28; i++) { const a = i / 28 * 6.283, r = 3.5 + Math.sin(a * 3) * .55 + Math.sin(a * 5 + 1) * .35; s[i ? 'lineTo' : 'moveTo'](Math.cos(a) * r * 1.15, Math.sin(a) * r * .95); } mesh(new THREE.ExtrudeGeometry(s, { depth: .1, bevelEnabled: true, bevelSize: .12, bevelThickness: .08 }), '#17131a', 'gloss', 0, .14, h + 6.2, { rx: -Math.PI / 2 }); }
  for (const [x, z] of [[-2.2, 5], [-.6, 6.9], [1.5, 5.4], [2.6, 7.4], [-2.6, 8]]) goblin(x, h + z, 3.14 + rr(-.4, .4), { y: -.12 }); for (let i = 0; i < 7; i++) goblin(rr(-3.6, 3.4), h + rr(12, 19), 3.14 + rr(-.3, .3));
  // storm spire on the iron tower and iron wall live
  const sx = h, sz = h, sy = 7.2; at(sx, sy, sz, 0, () => { box(0, 1.6, 0, .28, 5, .28, '#cfd8e6', 'metal'); for (let i = 0; i < 4; i++) mesh(new THREE.TorusGeometry(.95 - i * .2, .11, 8, 20), '#d88a45', 'metal', 0, .8 + i * .75, 0, { rx: Math.PI / 2, s: [1.3, 1.3, 1.3] }); mesh(new THREE.SphereGeometry(.42, 14, 10), '#bfeaff', 'glow', 0, 4.3, 0, { mul: 1.6 }); });
  bolt([sx + 5, 36, sz - 8], [sx, sy + 4.4, sz], '#a9d8ff', .16, 1.4, 12); bolt([sx + 2.3, 25, sz - 4], [sx + 7, 20, sz - 2], '#a9d8ff', .07, .8, 7);
  for (let k = 0; k < 4; k++) bolt([sx - 1.9, rr(.8, 3.6), sz + 1.15], [5, rr(.8, 3.6), sz + 1.15], '#8fd0ff', .055, .3, 14); for (let k = 0; k < 3; k++) bolt([sx + rr(-1.5, 1.5), 6.6, sz + 2.3], [sx + rr(-1.9, 1.9), .5, sz + 2.3], '#8fd0ff', .055, .3, 10); glowLight(sx - 3, 2.6, sz + 5, 0x6fb8ff, 34, 14); glowLight(sx, sy + 4, sz + 2, 0x9fd4ff, 34, 14);
  const wet = [[6, 3], [7.7, 2.7], [9.4, 3.4], [6.9, 5], [9.2, 5.6], [11, 4.4], [12.6, 5]]; for (const [x, z] of wet) goblin(x, h + z, 3.14 + rr(-.3, .3), { wet: 1 }); for (let i = 0; i < wet.length - 1; i++) bolt([wet[i][0], 1.4, h + wet[i][1]], [wet[i + 1][0], 1.4, h + wet[i + 1][1]], '#c8ecff', .06, .28, 6);
  bolt([6, 2, h + 1.1], [6, 1.5, h + 3], '#c8ecff', .06, .2, 5);
  { const s = new THREE.CircleGeometry(4.3, 30); mesh(s, '#4aa8e8', 'gloss', 9.2, .07, h + 4.4, { rx: -Math.PI / 2, op: .72, s: [1.15, .72, 1] }); }
  at(7.7, 3, h + 1, 0, () => { box(0, 0, .5, 1.3, .5, 1.6, '#c2cad6', 'metal'); box(-.55, .3, .5, .2, .5, 1.6, '#c2cad6', 'metal'); box(.55, .3, .5, .2, .5, 1.6, '#c2cad6', 'metal'); }); mesh(new THREE.TubeGeometry(new THREE.CatmullRomCurve3([[7.7, 3.25, h + 1], [7.7, 3.25, h + 2.1], [7.7, 2.4, h + 2.8], [7.7, 0, h + 3.1]].map(p => new THREE.Vector3(...p))), 24, .4, 8), '#7cc9f5', 'gloss', 0, 0, 0, { op: .88 });
  for (let i = 0; i < 7; i++) goblin(rr(6, 13), h + rr(10, 18), 3.14 + rr(-.3, .3));
  // crystal tower at the back right, laser from the keep
  at(h, cy, -h, 0, () => { box(0, .4, 0, 2.4, .8, 2.4, '#e8e2f6', 'gloss'); mesh(new THREE.OctahedronGeometry(1.5), '#b48cff', 'gloss', 0, 3, 0, { flat: true, s: [1, 1.7, 1] }).material.emissive = C('#6a3cff'); for (const [x, z, s] of [[1, .8, .5], [-1, .6, .42], [.2, -1, .55]]) mesh(new THREE.OctahedronGeometry(s), '#caa9ff', 'gloss', x, 1.2, z, { flat: true, s: [1, 1.6, 1], ry: x }).material.emissive = C('#5a34d0'); glowLight(0, 3, 2, 0xa070ff, 90, 12); });
  const cr = [h, cy + 3, -h]; bolt([h, lt + 1.9, -.6], cr, '#ff5ad0', .13, 0, 2, 2); for (const t of [[31, 1, 10], [27, 1, 24], [38, 2, -4], [20, 1, 31]]) bolt(cr, t, '#ff5ad0', .09, 0, 2, 2); 
  at(h, lt - .1, .6, Math.PI, () => { box(0, .35, 0, 1.9, .7, 1.9, '#4b5160', 'metal'); box(0, 1.1, -.1, 1.3, 1, 1.5, '#dfe5f0', 'metal'); box(0, 1.75, 1.05, .5, .5, 2.2, '#8b94a6', 'metal', -.62); for (let i = 0; i < 3; i++) box(0, 1.45 + i * .42, .6 + i * .55, .74, .74, .14, '#ff5ad0', 'glow', -.62); });
  for (const [x, z] of [[31, 10], [27, 24], [20, 31]]) { goblin(x, z, 3.6, { fire: 0 }); goblin(x + 1.6, z + 1, 3.6); mesh(new THREE.SphereGeometry(.5, 10, 8), '#ff9ae4', 'glow', x, 1.2, z + .4, { mul: 1.5 }); }
  // archers (soldiers) on the left wall
  for (let i = 0; i < 4; i++) at(-10 + i * 1.5, 3.8, h, 0, () => { box(0, .3, 0, .5, .6, .36, '#39404f'); box(0, .95, 0, .68, .75, .44, '#2f63c0'); box(0, 1.6, 0, .52, .52, .5, '#e8b98c'); box(0, 1.84, 0, .62, .26, .6, '#b9c0cb', 'metal'); box(.1, 1.1, .5, .08, 1.3, .08, '#7d5732', 'matte', 0, 0, .15); });
  cam.position.set(-22, 27, 70); cam.lookAt(2.6, 6.2, 7);
}
// ---- build instances, render
const unit = new THREE.BoxGeometry(1, 1, 1);
for (const [k, list] of Object.entries(bins)) { const mt = KIND[k](); const im = new THREE.InstancedMesh(unit, mt, list.length); list.forEach(([m, c], i) => { im.setMatrixAt(i, m); im.setColorAt(i, k === 'glow' ? c.multiplyScalar(1.45) : c); }); im.castShadow = k !== 'glow'; im.receiveShadow = k !== 'glow'; im.frustumCulled = false; scene.add(im); }
const r = new THREE.WebGLRenderer({ antialias: false, preserveDrawingBuffer: true }); r.setPixelRatio(1); r.setSize(W, H); r.shadowMap.enabled = true; r.shadowMap.type = THREE.PCFSoftShadowMap; r.toneMapping = THREE.ACESFilmicToneMapping; r.toneMappingExposure = 1.02; document.body.appendChild(r.domElement);
cam.updateMatrixWorld(); cam.updateProjectionMatrix();
const comp = new EffectComposer(r); comp.addPass(new RenderPass(scene, cam));
const ao = new GTAOPass(scene, cam, W, H); ao.updateGtaoMaterial({ radius: 1.1, distanceExponent: 1.4, thickness: 1.5, scale: 1.25, samples: 16 }); comp.addPass(ao);
comp.addPass(new UnrealBloomPass(new THREE.Vector2(W, H), MODE === 'combo' ? .22 : .34, .4, 1)); comp.addPass(new OutputPass()); comp.addPass(new SMAAPass(W, H)); comp.render();
window.project = p => { const v = new THREE.Vector3(...p).project(cam); return [(v.x + 1) / 2 * W, (1 - v.y) / 2 * H]; };

if (Q.get('labels')) {
  const L = [
    ['Log Roller', 'The higher it stands, the harder logs hit', [-12, 13.2, 12], [60, 196], 'r'],
    ['Forge', 'Sets the logs above it on fire', [-12, 1.6, 14.4], [46, 640], 'r'],
    ['Tar Kettle', 'Tar slows them, fire lights it up', [-1.4, .3, 20.6], [650, 806], 'd'],
    ['Storm Spire', 'Runs lightning through iron walls', [12, 11.6, 12], [1236, 246], 'l'],
    ['Water spout', 'Soaked monsters pass the shock on', [9.4, 1.6, 17], [1190, 760], 'u'],
    ['Crystal Tower', 'Splits one laser into four', [12, 16.6, -12], [1190, 60], 'l'],
  ];
  const svg = document.createElementNS('http://www.w3.org/2000/svg', 'svg'); svg.setAttribute('width', W); svg.setAttribute('height', H); svg.style.cssText = 'position:absolute;left:0;top:0'; document.body.appendChild(svg);
  const k = W / 1600;
  for (const [t, d, p, [x, y]] of L) { const e = document.createElement('div'); e.innerHTML = `<b>${t}</b><span>${d}</span>`; e.className = 'lab'; e.style.cssText = `left:${x * k}px;top:${y * k}px;font-size:${k}px`; document.body.appendChild(e);
    const [px, py] = window.project(p), b = e.getBoundingClientRect(); const cx = Math.max(b.left, Math.min(px, b.right)), cy = Math.max(b.top, Math.min(py, b.bottom));
    svg.innerHTML += `<line x1="${cx}" y1="${cy}" x2="${px}" y2="${py}" stroke="#1b1410" stroke-width="${7 * k}" stroke-linecap="round"/><line x1="${cx}" y1="${cy}" x2="${px}" y2="${py}" stroke="#fff6e0" stroke-width="${3 * k}" stroke-linecap="round"/><circle cx="${px}" cy="${py}" r="${7 * k}" fill="#fff6e0" stroke="#1b1410" stroke-width="${3 * k}"/>`; }
}
window.boxes = Object.values(bins).reduce((a, b) => a + b.length, 0); window.done = true;
