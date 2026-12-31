// Castle parts as cubes: ?mode=latch1|latch2|inside (stills) or mode=clip (window.frame(t) draws second t)
import * as THREE from 'three';
import { RoundedBoxGeometry } from 'three/addons/geometries/RoundedBoxGeometry.js';
import { EffectComposer } from 'three/addons/postprocessing/EffectComposer.js';
import { RenderPass } from 'three/addons/postprocessing/RenderPass.js';
import { GTAOPass } from 'three/addons/postprocessing/GTAOPass.js';
import { UnrealBloomPass } from 'three/addons/postprocessing/UnrealBloomPass.js';
import { OutputPass } from 'three/addons/postprocessing/OutputPass.js';
import { SMAAPass } from 'three/addons/postprocessing/SMAAPass.js';
const Q = new URLSearchParams(location.search), MODE = Q.get('mode'), W = +Q.get('w') || 1000, H = +Q.get('h') || 1000;
const rng = s => () => ((s = (s * 16807) % 2147483647) - 1) / 2147483646;
let R = rng(11); const rr = (a, b) => a + (b - a) * R(), pick = a => a[Math.floor(R() * a.length)], C = h => new THREE.Color(h);
const scene = new THREE.Scene(); scene.background = C('#9fd0f2'); scene.fog = new THREE.Fog(0xb9dcf0, 70, 200);
scene.add(new THREE.HemisphereLight(0xcfe4ff, 0x87954f, 1.35));
const sun = new THREE.DirectionalLight(0xffe2b4, 3.3); sun.position.set(-26, 44, 34); sun.castShadow = true; sun.shadow.mapSize.set(2048, 2048);
Object.assign(sun.shadow.camera, { left: -38, right: 38, top: 34, bottom: -34, near: 1, far: 130 }); sun.shadow.bias = -.0005; sun.shadow.normalBias = .05; scene.add(sun);
const unit = new RoundedBoxGeometry(1, 1, 1, 2, .07), plain = new THREE.BoxGeometry(1, 1, 1);
const mat = (glow) => glow ? new THREE.MeshBasicMaterial({ toneMapped: false }) : new THREE.MeshStandardMaterial({ roughness: .85 });
const STYLE = {
  stone: { a: ['#b3afa6', '#a5a199', '#bfbab0', '#99958e'], trim: ['#d8d0bf', '#cdc5b3'], roof: ['#3f70b4', '#36629f'], floor: ['#a87b4c', '#99703f'], cloth: '#2f63c0' },
  timber: { a: ['#a0703f', '#8f6236', '#ad7b47', '#97683a'], trim: ['#63431f', '#6e4b26'], roof: ['#c8693a', '#b45a2f'], floor: ['#b98a57', '#ab7d4b'], cloth: '#d23c32' },
  marble: { a: ['#ece7dc', '#e0d9ca', '#f4f0e7', '#e6dfd1'], trim: ['#e0ae49', '#d29f3c'], roof: ['#d9566f', '#c4475f'], floor: ['#b98a57', '#ab7d4b'], cloth: '#d9566f' },
};
const vox = new Map(), key = (x, y, z) => `${x},${y},${z}`;
const put = (x, y, z, col, o = {}) => vox.set(key(x, y, z), { x, y, z, col: typeof col === 'string' ? col : pick(col), s: o.s, glow: o.glow, part: o.part });
const cut = (x0, x1, y0, y1, z0, z1) => { for (let x = x0; x <= x1; x++) for (let y = y0; y <= y1; y++) for (let z = z0; z <= z1; z++) vox.delete(key(x, y, z)); };
// a hollow room of cubes: w x d, h high, wall one cube thick, a floor on top
function room(x0, y0, z0, w, h, d, st, o = {}) {
  for (let y = 0; y < h; y++) for (let x = 0; x < w; x++) for (let z = 0; z < d; z++) { const e = x === 0 || x === w - 1 || z === 0 || z === d - 1, corner = (x === 0 || x === w - 1) && (z === 0 || z === d - 1); if (e) put(x0 + x, y0 + y, z0 + z, corner || y === 0 ? st.trim : st.a, { part: o.part }); }
  for (let x = 0; x < w; x++) for (let z = 0; z < d; z++) put(x0 + x, y0 + h, z0 + z, x === 0 || x === w - 1 || z === 0 || z === d - 1 ? st.trim : st.floor, { part: o.part });
  const cx = x0 + Math.floor(w / 2) - 1; if (o.win !== false) for (const z of [z0, z0 + d - 1]) for (const dx of w > 8 ? [-3, 0, 1, 4] : [0, 1]) for (let y = 2; y < 4; y++) put(cx + dx, y0 + y, z, '#ffcf7a', { glow: 1, part: o.part });
}
const crown = (x0, y, z0, w, d, st, part) => { for (let x = 0; x < w; x++) for (let z = 0; z < d; z++) { const e = x === 0 || x === w - 1 || z === 0 || z === d - 1; if (e && (x + z) % 2 === 0) put(x0 + x, y, z0 + z, st.a, { part }); } };
const peak = (x0, y, z0, w, d, st, part) => { for (let i = 0; i * 2 < w + 2; i++) for (let k = 0; k < (i ? 1 : 1); k++) for (let x = i - 1; x <= w - i; x++) for (let z = i - 1; z <= d - i; z++) if (x === i - 1 || x === w - i || z === i - 1 || z === d - i) put(x0 + x, y + i, z0 + z, st.roof, { part }); };
function wall(x0, z0, len, h, st, part, dz = 3) {  // two faces, a walkway, battlements
  for (let x = 0; x < len; x++) for (let z = 0; z < dz; z++) { for (let y = 0; y < h; y++) put(x0 + x, y, z0 + z, y === 0 ? st.trim : st.a, { part }); if ((z === 0 || z === dz - 1) && x % 2 === 0) put(x0 + x, h, z0 + z, st.a, { part }); }
}
const extra = new THREE.Group(); scene.add(extra);
const B = (g, x, y, z, w, h, d, col, o = {}) => { const m = new THREE.Mesh(plain, o.glow ? new THREE.MeshBasicMaterial({ color: C(col).multiplyScalar(1.4), toneMapped: false }) : new THREE.MeshStandardMaterial({ color: col, roughness: .8, transparent: !!o.op, opacity: o.op || 1 })); m.position.set(x, y, z); m.scale.set(w, h, d); m.rotation.set(o.rx || 0, o.ry || 0, o.rz || 0); m.castShadow = !o.op && !o.glow; m.receiveShadow = !o.glow; g.add(m); return m; };
function hero(x, y, z, ry = 0) { const g = new THREE.Group(); B(g, -.25, .5, 0, .42, 1, .45, '#2b3a55'); B(g, .25, .5, 0, .42, 1, .45, '#2b3a55'); B(g, 0, 1.5, 0, 1, 1.05, .55, '#ff8a1f'); B(g, -.72, 1.55, .1, .38, 1, .42, '#f2c095', { rx: -.4 }); B(g, .72, 1.55, -.1, .38, 1, .42, '#f2c095', { rx: .4 }); B(g, 0, 2.45, 0, .78, .78, .78, '#f2c095'); B(g, 0, 2.86, -.04, .88, .3, .9, '#5b3416'); for (const s of [-1, 1]) B(g, s * .18, 2.48, .4, .12, .16, .04, '#20242c'); g.position.set(x, y, z); g.rotation.y = ry; extra.add(g); return g; }
function goblin(x, z, ry = Math.PI) { const g = new THREE.Group(), sk = pick(['#6fae3c', '#5f9c35', '#7dbb48']); g.legs = [B(g, -.24, .35, 0, .34, .7, .38, '#4b3524'), B(g, .24, .35, 0, .34, .7, .38, '#4b3524')]; B(g, 0, 1.05, 0, 1, .8, .7, '#7a4f2c'); B(g, 0, 1.85, .05, 1.1, .85, .92, sk); for (const s of [-1, 1]) { B(g, s * .74, 1.95, 0, .45, .22, .18, sk, { rz: -s * .3 }); B(g, s * .25, 1.95, .53, .2, .2, .04, '#fff3a8', { glow: 1 }); }
  const arm = new THREE.Group(); arm.position.set(.62, 1.35, 0); B(arm, 0, 0, .45, .26, .26, .9, sk); B(arm, 0, .55, .85, .14, 1.7, .14, '#6b4a2a'); B(arm, 0, 1.3, 1, .24, .7, .8, '#b9c0cb'); g.add(arm); g.arm = arm; B(g, -.62, 1.1, .3, .26, .26, .75, sk, { rx: -.3 }); g.position.set(x, 0, z); g.rotation.y = ry; extra.add(g); return g; }
const dots = pts => { for (let i = 0; i < pts.length - 1; i++) { const a = new THREE.Vector3(...pts[i]), b = new THREE.Vector3(...pts[i + 1]), n = Math.max(1, Math.round(a.distanceTo(b) / .95)); for (let k = 0; k < n; k++) { const p = a.clone().lerp(b, k / n); const m = new THREE.Mesh(new THREE.SphereGeometry(.2, 10, 8), new THREE.MeshBasicMaterial({ color: C('#ffe14a').multiplyScalar(1.5), toneMapped: false })); m.position.copy(p); extra.add(m); } } };
function ladder(x, y0, y1, z) { for (const s of [-.45, .45]) B(extra, x + s, (y0 + y1) / 2, z, .16, y1 - y0, .16, '#5f3f22'); for (let y = y0 + .4; y < y1; y += .6) B(extra, x, y, z, .9, .13, .13, '#8a5f36'); }
{ const g = new THREE.PlaneGeometry(300, 300, 100, 100); g.rotateX(-Math.PI / 2); const p = g.attributes.position, c = []; for (let i = 0; i < p.count; i++) { const k = C('#7fb24a').lerp(C('#97c65d'), R()); c.push(k.r, k.g, k.b); } g.setAttribute('color', new THREE.Float32BufferAttribute(c, 3)); const m = new THREE.Mesh(g, new THREE.MeshStandardMaterial({ vertexColors: true, roughness: 1 })); m.position.y = -.5; m.receiveShadow = true; scene.add(m); extra.position.y = -.5; }
// instanced cubes; each carries its own place, turn and size so the clip can move it
let meshes = [], list = [];
function build() {
  list = [...vox.values()]; const solid = list.filter(v => !v.glow), glow = list.filter(v => v.glow);
  for (const [l, g] of [[solid, 0], [glow, 1]]) { if (!l.length) continue; const m = new THREE.InstancedMesh(g ? plain : unit, mat(g), l.length); l.forEach((v, i) => { v.mesh = m; v.i = i; v.c = C(v.col).multiplyScalar(g ? 1.25 : rr(.95, 1.05)); m.setColorAt(i, v.c); place(v, v.x, v.low ? -.9 : v.y, v.z, 0, 0, 1); }); m.castShadow = !g; m.receiveShadow = !g; m.frustumCulled = false; scene.add(m); meshes.push(m); }
}
const M = new THREE.Matrix4(), q = new THREE.Quaternion(), e = new THREE.Euler();
function place(v, x, y, z, rx, rz, s) { v.mesh.setMatrixAt(v.i, M.compose(new THREE.Vector3(x, y, z), q.setFromEuler(e.set(rx, 0, rz)), new THREE.Vector3(s, s, s))); }
const cam = new THREE.PerspectiveCamera(30, W / H, .5, 400);
const S = STYLE.stone, T = STYLE.timber, K = STYLE.marble;
if (MODE === 'latch1' || MODE === 'latch2') {
  const near = MODE === 'latch2', ox = near ? 0 : 4, oy = near ? 0 : 4;
  room(-10, 0, -4, 8, 6, 8, S, { part: 'a' }); crown(-10, 7, -4, 8, 8, S, 'a');
  const G = new Map(); const keep = new Map(vox); vox.clear();
  room(-2 + ox, 0, -4, 8, 6, 8, T); crown(-2 + ox, 7, -4, 8, 8, T); if (near) { for (const [k, v] of vox) keep.set(k, v); cut2(keep); } else for (const [k, v] of vox) G.set(k, v);
  vox.clear(); room(-10, 7 + oy, -4, 8, 5, 8, K, {}); peak(-10, 13 + oy, -4, 8, 8, K); if (near) { for (let x = -10; x < -2; x++) for (let z = -4; z < 4; z++) if (keep.get(key(x, 7, z))) keep.delete(key(x, 7, z)); for (const [k, v] of vox) keep.set(k, v); } else for (const [k, v] of vox) G.set(k, v);
  vox.clear(); for (const [k, v] of keep) vox.set(k, v); build();
  function cut2() {}
  if (!near) { const m = new THREE.InstancedMesh(unit, new THREE.MeshStandardMaterial({ color: '#7dff8a', emissive: '#1e9c3a', transparent: true, opacity: .34, depthWrite: false }), G.size); let i = 0; for (const v of G.values()) m.setMatrixAt(i++, M.makeTranslation(v.x, v.y, v.z)); scene.add(m);
    const arrow = (x, y, z, rz) => { const g = new THREE.Group(), a = new THREE.MeshBasicMaterial({ color: C('#ffe14a').multiplyScalar(1.3), toneMapped: false }); const s = new THREE.Mesh(plain, a); s.scale.set(.8, 1.7, .8); s.position.y = .85; const h = new THREE.Mesh(new THREE.ConeGeometry(1.05, 1.4, 4), a); h.position.y = -.65; h.rotation.set(Math.PI, Math.PI / 4, 0); g.add(s, h); g.position.set(x, y, z); g.rotation.z = rz; scene.add(g); }; arrow(1.4, 3.4, 5.2, -Math.PI / 2); arrow(-6, 9.6, 4.6, 0); }
  else { const seam = (x, y, z, w, h, d) => { const m = new THREE.Mesh(plain, new THREE.MeshBasicMaterial({ color: C('#ffe14a').multiplyScalar(1.5), toneMapped: false })); m.position.set(x, y, z); m.scale.set(w, h, d); scene.add(m); }; seam(-2.5, 2.9, 3.56, .22, 7, .12); seam(-6.5, 6.5, 3.56, 8, .22, .12); }
  cam.position.set(-22, 25, 54); cam.lookAt(-.6, 9, 0);
}
if (MODE === 'inside') {
   // left tower of three floors, a hall, a right tower, a wall with a walkway; the front is cut away
  room(-17, 0, -4, 8, 6, 8, S); room(-17, 7, -4, 8, 6, 8, S); room(-17, 14, -4, 8, 5, 8, K); peak(-17, 20, -4, 8, 8, K);
  room(-9, 0, -4, 12, 6, 8, T); crown(-9, 7, -4, 12, 8, T); room(3, 0, -4, 8, 6, 8, S); room(3, 7, -4, 8, 6, 8, S); peak(3, 14, -4, 8, 8, S); wall(11, -1, 9, 6, S, null, 4);
  for (const x of [-10, -9, 2, 3]) cut(x, x, 1, 4, 0, 2); cut(-10, -10, 8, 11, 0, 2); cut(3, 3, 8, 11, 0, 2); cut(10, 10, 8, 11, 0, 2);  // doorways side by side, then out onto the roof and the wall
  for (const [x0, y] of [[-15, 6], [-15, 13], [8, 6]]) cut(x0, x0 + 1, y, y, -3, -2);
  for (const [x0, x1, t] of [[-17, -10, 21], [-9, 2, 8], [3, 10, 15]]) for (let x = x0 - 1; x <= x1 + 1; x++) for (let y = 1; y < 27; y++) for (const z of [3, 4]) { const v = vox.get(key(x, y, z)); if (!v) continue; if (y >= t - 1 && t !== 8) continue; if (x0 <= x && x <= x1 && ![6, 13, 19].includes(y)) vox.delete(key(x, y, z)); }
  for (let x = 3; x <= 10; x++) vox.delete(key(x, 13, 99));
  for (const [x0, w] of [[-16, 6], [-8, 10], [4, 6]]) for (let x = 0; x < w; x++) for (let z = -3; z < 3; z++) put(x0 + x, -1, z, S.floor); for (const v of vox.values()) if (v.y === -1) v.low = 1;
  build(); 
  ladder(-14, .5, 7.6, -2.5); ladder(-14, 7.5, 14.6, -2.5); ladder(9, .5, 7.6, -2.5);
  for (const [x, y] of [[-13, 4], [-13, 11], [-13, 17], [-3, 4], [7, 4], [7, 11]]) { const l = new THREE.PointLight(0xffb766, 26, 13, 1.7); l.position.set(x, y, 1.6); scene.add(l); }
  dots([[15.5, 6.4, 1], [11, 6.9, 1], [9.4, 7.7, 1], [4.5, 7.7, 1], [2, 7.7, 1], [-8.5, 7.7, 1], [-11.5, 7.7, 1], [-13.8, 7.8, -.8], [-13.8, 13.6, -1.7]]); dots([[5, .8, 1], [2, .8, 1], [-9.6, .8, 1], [-11.5, .8, 1], [-13.7, .8, -.8], [-13.7, 6.6, -1.7]]);
  hero(17, 6, 1, -1.2); hero(-4, .1, 1, -1.35); hero(-12, 14, 1.2, .3); for (const x of [6, 7]) B(extra, x, 1.6, -2, 1, 1.2, 1, '#8a5f36');
  for (let i = 0; i < 3; i++) goblin(14 + i * 2.4, 7 + (i % 2) * 1.6, Math.PI); 
  cam.position.set(-7, 22, 66); cam.lookAt(.8, 11.2, 0);
}
if (MODE === 'turrets') {
  // turrets on the sides, the wall walk, a tower top and the ground floor's roof
  room(-17, 0, -4, 8, 6, 8, S); room(-17, 7, -4, 8, 6, 8, S); crown(-17, 14, -4, 8, 8, S); wall(-9, -2, 14, 6, S, null, 4); room(5, 0, -4, 8, 6, 8, K); room(5, 7, -4, 8, 5, 8, K); peak(5, 13, -4, 8, 8, K); room(13, 0, -4, 7, 5, 8, T); crown(13, 6, -4, 7, 8, T); build();
  const G = (x, y, z, ry = 0, s = 1) => { const g = new THREE.Group(); g.position.set(x, y, z); g.rotation.y = ry; g.scale.setScalar(s); extra.add(g); return g; };
  const bracket = (x, y, z, w, d, c, c2) => { const g = G(x, y, z); B(g, 0, -.22, d / 2, w + .3, .44, d + .2, c); B(g, 0, -.52, d / 2 - .15, w - .1, .22, d - .3, c2); for (const s of [-1, 1]) { B(g, s * (w / 2 - .35), -1.05, .85, .42, .42, 2.1, c2, { rx: .72 }); B(g, s * (w / 2 - .35), -1.5, .2, .56, 1.7, .4, c); } return g; };
  const blaster = (x, y, z, ry, s, c) => { const g = G(x, y, z, ry, s); B(g, 0, .22, 0, 1.9, .44, 1.9, '#474f5e'); B(g, 0, .8, 0, .8, .8, .8, '#2f3540'); B(g, 0, 1.65, 0, 1.5, 1.1, 1.7, c); for (const k of [-.32, .32]) { B(g, k, 1.7, 1.35, .36, .36, 1.4, '#39404d'); B(g, k, 1.7, 2.05, .5, .5, .28, '#ffcf5a'); } B(g, 0, 2.3, -.2, .7, .3, .9, '#e9edf4'); };
  const ballista = (x, y, z, ry, s) => { const g = G(x, y, z, ry, s); B(g, 0, .22, 0, 2, .44, 2, '#5f3f22'); B(g, 0, .85, 0, .6, .95, .6, '#7d5732'); B(g, 0, 1.55, .3, .55, .45, 3.2, '#9a6a3c'); for (const k of [-1, 1]) { B(g, k * .9, 1.6, 1.25, 1.7, .3, .36, '#6b4726', { ry: k * .42 }); B(g, k * .8, 1.62, .45, .07, .07, 2, '#f0e6cf', { ry: k * -.85 }); } B(g, 0, 1.9, .9, .16, .16, 3, '#e8d9b5'); B(g, 0, 1.9, 2.5, .36, .3, .46, '#c9d0de'); };
  const tesla = (x, y, z, s) => { const g = G(x, y, z, 0, s); B(g, 0, .25, 0, 2.2, .5, 2.2, '#474f5e'); B(g, 0, 1.7, 0, .6, 2.6, .6, '#8b5a33'); for (let i = 0; i < 4; i++) B(g, 0, .95 + i * .58, 0, 1.6 - i * .22, .24, 1.6 - i * .22, '#d98b45'); B(g, 0, 3.5, 0, 1.05, 1.05, 1.05, '#8fe3ff', { glow: 1 }); };
  const frost = (x, y, z, ry, s) => { const g = G(x, y, z, ry, s); B(g, 0, .22, 0, 1.9, .44, 1.9, '#3f6f96'); B(g, 0, .8, 0, .8, .8, .8, '#2f567a'); B(g, 0, 1.65, .1, 1.4, 1.2, 1.5, '#a9e2f7'); B(g, 0, 1.7, 1.35, .7, .7, 1.3, '#e6fbff'); for (const k of [-.55, .55]) B(g, k, 2.5, -.2, .34, 1, .34, '#dff7ff', { rz: k * -.5 }); };
  const logs = (x, y, z, s) => { const g = G(x, y, z, 0, s); B(g, 0, .3, 0, 3.6, .6, 3.4, '#6b4a2a'); for (const k of [-1, 1]) B(g, k * 1.65, 1.2, -.2, .32, 1.9, 3, '#7d5732'); B(g, 0, 1, 1.7, 3, .22, 2.2, '#9a6a3c', { rx: .36 }); for (const [yy, zz] of [[1.15, -.9], [1.15, .1], [1.95, -.4], [1.4, 1.5]]) { B(g, 0, yy, zz, 2.9, .82, .82, '#8b5a2f', { rx: .4 }); for (const k of [-.9, .9]) B(g, k, yy, zz, .22, .92, .92, '#3f434c', { rx: .4 }); } };
  logs(-13, 14.6, .6, 1.25); bracket(-13, 9.4, 3.98, 3, 3, '#d0c7b5', '#8d877c'); blaster(-13, 9.4, 5.6, 0, 1.3, '#d9483b'); bracket(-14.9, 4.2, 3.98, 2.1, 2.1, '#d0c7b5', '#8d877c'); frost(-14.9, 4.2, 5, 0, .95);
  ballista(-1.6, 6, 0, 0, 1.35); bracket(-5.6, 4.1, 1.98, 2.2, 2.2, '#d0c7b5', '#8d877c'); blaster(-5.6, 4.1, 3.1, 0, 1, '#f0a52c'); bracket(2.4, 4.1, 1.98, 2.2, 2.2, '#d0c7b5', '#8d877c'); frost(2.4, 4.1, 3.1, 0, 1);
  bracket(9, 8.6, 3.98, 3.4, 3.4, '#e0ae49', '#b9b1a2'); ballista(9, 8.6, 5.7, 0, 1.5); tesla(16.5, 6.6, .4, 1.35); hero(-8, 6, 1, -.4);
  R = rng(5); for (const [x, z] of [[-7, 10], [-3.6, 11.4], [-.4, 9.6], [3, 11.8], [6.4, 10], [10, 12], [-10.6, 12]]) goblin(x, z, Math.PI);
  cam.position.set(-15, 22, 60); cam.lookAt(1.6, 8.8, 0);
}
if (MODE === 'idea') {
  // one small scene per turret idea (TURRET-IDEAS.md): ?mode=idea&n=<name>
  const G = (x, y, z, ry = 0, s = 1) => { const g = new THREE.Group(); g.position.set(x, y, z); g.rotation.y = ry; g.scale.setScalar(s); extra.add(g); return g; };
  const V = a => new THREE.Vector3(...a), UP = V([0, 1, 0]);
  const seg = (g, a, b, w, col, o = {}) => { const m = B(g, 0, 0, 0, 1, 1, 1, col, o) || g.children[g.children.length - 1], d = V(b).sub(V(a)); m.position.copy(V(a)).addScaledVector(d, .5); m.scale.set(w, d.length() + (o.over || 0), o.w2 || w); m.quaternion.setFromUnitVectors(UP, d.normalize()); return m; };
  const tower = (x, z, st, hs, w = 8, top = 1) => { let y = 0; for (const h of hs) { room(x, y, z, w, h, w, st); y += h + 1; } if (top) crown(x, y, z, w, w, st); return y; };
  const ballOf = (g, r, col, s = 1, hole) => { const n = Math.ceil(r / s); for (let x = -n; x <= n; x++) for (let y = -n; y <= n; y++) for (let z = -n; z <= n; z++) { const d = Math.hypot(x, y, z) * s; if (d > r || d < r - 1.75 * s) continue; const c = hole ? hole(x * s, y * s, z * s) : 0; B(g, x * s, y * s, z * s, s * .97, s * .97, s * .97, c || pick(col)); } };
  const fly = (x, y, z, rx, rz, ry = Math.PI) => { const g = goblin(x, z, ry); g.position.y = y; g.rotation.set(rx, ry, rz); return g; };
  const crowd = l => { for (const [x, z, r] of l) goblin(x, z, r ?? 0); };
  const boom = (x, y, z, s = 1) => { const g = G(x, y, z); for (let i = 0; i < 22; i++) { const a = R() * 6.28, h = R() * 1.5, d = s * rr(.3, 1.9), k = s * rr(.35, .95); B(g, Math.cos(a) * d, h * s, Math.sin(a) * d, k, k, k, pick(['#ffb02e', '#ff7a1c', '#ffd75e', '#ff5a1f']), { glow: 1, rx: R() * 3, rz: R() * 3 }); } for (let i = 0; i < 10; i++) { const a = R() * 6.28, d = s * rr(1.3, 2.6), k = s * rr(.4, .8); B(g, Math.cos(a) * d, rr(.6, 2.2) * s, Math.sin(a) * d, k, k, k, pick(['#6b6259', '#8a8078']), { rx: R() * 3, rz: R() * 3 }); } };
  const puff = (x, y, z, n, s, cols = ['#fff6e6', '#efe6d6']) => { const g = G(x, y, z); for (let i = 0; i < n; i++) { const k = s * rr(.35, .9); B(g, rr(-1, 1) * s, rr(0, .9) * s, rr(-1, 1) * s, k, k, k, pick(cols), { rx: R() * 3, rz: R() * 3 }); } };
  const disc = (g, x, y, z, r0, t, ax, col, o = {}) => { const m = B(g, x, y, z, 1, 1, 1, col, o); m.geometry = DISC; m.scale.set(r0, t, r0); if (ax === 'x') m.rotation.set(0, 0, 1.5708); if (ax === 'z') m.rotation.set(1.5708, 0, 0); return m; }, DISC = new THREE.CylinderGeometry(1, 1, 1, 20);
  const look = (p, t) => { cam.position.set(...p); cam.lookAt(...t); };
  const N = Q.get('n');
  const scenes = {
    titan() {
      tower(-4, -4, S, [7, 8]); for (const s of [-1, 1]) for (let y = 11; y < 13; y++) for (let x = 0; x < 2; x++) put(s > 0 ? 1 + x : -3 + x, y, 3, '#6ff0ff', { glow: 1 }); cut(-1, 0, 11, 12, 3, 3); for (let y = 11; y < 13; y++) for (const x of [-1, 0]) put(x, y, 3, S.a); for (const [x0, y0] of [[-1, 3], [0, 3], [-1, 2], [0, 2]]) vox.delete(key(x0, y0, 3)); build();
      const g = G(0, 0, 0); for (const s of [-1, 1]) B(g, s * 1.6 - .5, 13.6, 4, 3.1, .8, 1, '#7d7a73', { rz: s * .28 }); for (let x = -3; x < 3; x++) B(g, x, 8.6 - (x === -3 || x === 2 ? -.0 : 0), 4, .92, 1.1, .5, x % 2 ? '#f4efe2' : '#e4dcc9');
      const arm = (sh, el, fi, f) => { B(g, ...sh, 3.4, 3.8, 3.8, '#8d8a82'); B(g, sh[0], sh[1] + 2.1, sh[2], 3.8, .6, 4.2, '#e0ae49'); seg(g, sh, el, 2.3, '#a5a199'); B(g, ...el, 2.9, 2.9, 2.9, '#e0ae49'); seg(g, el, fi, 2.9, '#b3afa6'); const h = G(...fi); h.rotation.set(...f); B(h, 0, 0, 0, 4.4, 3.8, 4.2, '#bfbab0'); for (let i = 0; i < 4; i++) B(h, -1.6 + i * 1.08, -1.1, 2.1, .98, 1.9, 1.2, '#a5a199'); B(h, 2.3, -.2, 1, .9, 1.8, 2.4, '#99958e'); B(h, 0, 2, 0, 4.7, .6, 4.5, '#e0ae49'); };
      arm([5.4, 11, 0], [10, 9.4, 4], [7.6, 2.2, 9.5], [.15, -.2, 0]); arm([-6.6, 11, 0], [-11.4, 9.6, 2.4], [-11.6, 16.6, 4.4], [-.5, .3, .2]);
      puff(7.6, 0, 11.4, 16, 2.6); puff(4.4, 0, 10, 8, 1.6); fly(3.2, 4.6, 12.6, .9, .9); fly(12.6, 5.4, 11, -.7, -1.1); fly(9.4, 7.4, 13.6, 1.9, .4); crowd([[-1.6, 12, 3.3], [-5, 11, 3], [-8.4, 12.8, 2.9], [1.4, 15.4, 3.2]]); look([-13, 17, 54], [.2, 8.6, 1]);
    },
    junk() {
      tower(-10, -5, T, [7]); wall(-2, -3, 10, 5, T, null, 4); build(); const g = G(-6.4, 8.2, -1, .95, 1.25); B(g, 0, .5, 0, 4.6, 1, 4.2, '#3b414d'); for (const s of [-1, 1]) { B(g, s * 2.2, 2, 0, .7, 3, 2.6, '#59616f'); B(g, s * 2.65, 2.7, 0, .3, 1.3, 1.3, '#e0ae49'); }
      const b = new THREE.Group(); b.position.set(0, 2.8, 0); b.rotation.x = -.42; g.add(b); for (const [z, w, c] of [[-2, 3, '#7b3f2a'], [-.6, 3.4, '#a8552f'], [.8, 3.1, '#c0643a'], [2.2, 3.5, '#a8552f'], [3.3, 4.1, '#e0ae49']]) { B(b, 0, 0, z, w, w * .72, 1.45, c); B(b, 0, 0, z, w * .72, w, 1.45, c); } B(b, 0, 0, 4.08, 2.6, 2.6, .1, '#1b1410');
      B(g, 0, 4.2, -1.9, 1.7, 4, 1.7, '#59616f'); B(g, 0, 3.6, -1.9, 2.1, .4, 2.1, '#e0ae49'); for (const [x, z, a, c] of [[0, 1.4, .5, 0], [0, -1.4, -.5, 0], [1.4, 0, 0, -.5], [-1.4, 0, 0, .5]]) B(g, x, 7, -1.9 + z, x ? .3 : 3.4, 2, x ? 3.4 : .3, '#8a909c', { rx: a, rz: c }); for (let i = 0; i < 9; i++) B(g, rr(-1, 1), 7.4 + rr(0, 1.4), -1.9 + rr(-1, 1), rr(.6, 1.3), rr(.6, 1.1), rr(.6, 1.3), pick(['#9a6a3c', '#5aa9e6', '#d9483b', '#7dbb48', '#b9c0cb', '#a066d8']), { rx: R() * 3, rz: R() * 3 });
      const J = (x, y, z, f) => { const h = G(x, y, z); h.rotation.set(rr(-1, 1), rr(-2, 2), rr(-1, 1)); f(h); };
      J(1.6, 13.4, 5, h => { B(h, 0, 0, 0, 2.2, 1.7, 1.7, '#9a6a3c'); B(h, 0, .4, 0, 2.3, .3, 1.8, '#e0ae49'); B(h, 0, .1, .9, .5, .7, .2, '#ffe08a'); }); J(5, 13.4, 7.4, h => { B(h, 0, 0, 0, 1.4, 1.2, 1.4, '#d9483b'); B(h, 0, .1, 1.2, .4, .4, 1.4, '#39404d'); B(h, 0, -1, 0, 1.8, .5, 1.8, '#474f5e'); }); J(8.2, 11.6, 9, h => { B(h, 0, 0, 0, .5, 4, .16, '#dfe5ee'); B(h, 0, -2.1, 0, 1.7, .4, .5, '#e0ae49'); B(h, 0, -2.8, 0, .4, 1.1, .4, '#6b4a2a'); }); J(3.6, 10.4, 7, h => { B(h, 0, 0, 0, 1.5, 1.5, 1.5, '#8a909c'); B(h, 0, .8, 0, 1.8, .3, 1.8, '#b9c0cb'); }); J(9.6, 8, 10.6, h => { B(h, 0, 0, 0, 1.6, 1.6, 1.6, '#a066d8', { glow: 1 }); B(h, 0, 0, 0, 1.9, .3, 1.9, '#e9edf4'); });
      boom(9.6, 0, 13, 1.7); fly(6.2, 4, 14.4, .8, 1.1); fly(13, 5, 12.6, -.9, -1); crowd([[4, 12, 3.4], [2, 14.4, 3], [14.6, 15, 3.4], [-.6, 11, 3]]); look([-12, 20, 54], [2.6, 7.4, 2]);
    },
    dice() {
      tower(-12, -5, K, [6, 5]); build(); const pips = { 1: [[0, 0]], 2: [[-1, -1], [1, 1]], 3: [[-1, -1], [0, 0], [1, 1]], 4: [[-1, -1], [1, 1], [-1, 1], [1, -1]], 5: [[-1, -1], [1, 1], [-1, 1], [1, -1], [0, 0]], 6: [[-1, -1], [1, 1], [-1, 1], [1, -1], [-1, 0], [1, 0]] };
      const die = (x, y, z, s, rot, c, p) => { const g = G(x, y, z, 0, s); g.rotation.set(...rot); for (let a = -2; a < 3; a++) for (let b = -2; b < 3; b++) for (let d = -2; d < 3; d++) if (Math.max(Math.abs(a), Math.abs(b), Math.abs(d)) === 2) B(g, a, b, d, .97, .97, .97, pick(c)); const f = (n, m) => { for (const [u, v] of pips[n]) { const q = m(u * 1.35, v * 1.35); B(g, ...q[0], ...q[1], p, { glow: 0 }); } }; f(5, (u, v) => [[u, 2.55, v], [.95, .16, .95]]); f(6, (u, v) => [[u, v, 2.55], [.95, .95, .16]]); f(3, (u, v) => [[2.55, u, v], [.16, .95, .95]]); f(4, (u, v) => [[-2.55, u, v], [.16, .95, .95]]); return g; };
      const g = G(-8, 12.4, -1, .8, 1.15); B(g, 0, .4, 0, 5, .8, 5, '#5b3a78'); for (const s of [-1, 1]) B(g, s * 2.6, 2.2, 0, .6, 3.4, 1.4, '#e0ae49'); const cup = new THREE.Group(); cup.position.set(0, 3.6, 0); cup.rotation.x = 1.05; g.add(cup); for (let i = 0; i < 8; i++) { const a = i / 8 * 6.283; for (const [y, r, c] of [[-1.6, 1.7, '#7a4fa3'], [0, 1.95, '#8c5cba'], [1.6, 2.2, '#7a4fa3'], [2.7, 2.35, '#e0ae49']]) B(cup, Math.cos(a) * r, y, Math.sin(a) * r, 1.75, y > 2 ? .7 : 1.6, .6, c, { ry: -a + 1.571 }); } B(cup, 0, -2.4, 0, 3, .5, 3, '#5b3a78');
      const red = ['#d8443c', '#cc3c35', '#e04f46'], ivory = ['#f7f1e2', '#efe7d4', '#fffaf0']; die(-.6, 14.6, 5, .62, [.7, .5, .5], ivory, '#1b1410'); die(5.4, 3.1, 8, 1.22, [0, .42, 0], red, '#fff6e0');
      for (const [x, z] of [[-1.6, 10], [.8, 15.4], [6.6, 17], [11.6, 13], [12.4, 6.4]]) boom(x, 0, z, 1.15); fly(-.8, 4.6, 12.6, .9, .8); fly(10.6, 5.6, 14, -.8, -1); fly(3.6, 5, 17, 1.4, .3); crowd([[-5.4, 13, 2.7], [-3.6, 16.6, 2.9], [15.6, 10.6, -2.2]]); dots([[-5.4, 15.6, 1.2], [-3, 16.2, 3], [-1.8, 15.8, 4]]); dots([[1, 13.2, 5.8], [2.6, 10.6, 6.6], [3.6, 7.8, 7.2]]); look([-10, 22, 54], [.8, 7.4, 3]);
    },
    dragon() {
      tower(3, -5, S, [6, 5], 8); wall(-14, -3, 17, 4, S, null, 5); build(); const R1 = '#d9483b', R2 = '#b8362c', BE = '#f3c77a', H = '#fff0cf';
      const nest = G(-11.4, 4.6, -1); for (let i = 0; i < 12; i++) { const a = i / 12 * 6.28; B(nest, Math.cos(a) * 1.7, .3, Math.sin(a) * 1.7, 1.5, .55, .5, pick(['#9a6a3c', '#7d5732', '#b98a57']), { ry: -a + 1.4 + rr(-.3, .3) }); } for (const [y, w] of [[.7, 1.5], [1.35, 1.9], [2, 1.7], [2.6, 1.2], [3.05, .7]]) B(nest, 0, y, 0, w, .66, w, y === 1.35 ? '#e8604f' : R1); for (const [x, y, z] of [[.5, 1.5, .96], [-.5, 2.1, .86], [.2, 2.6, .6]]) B(nest, x, y, z, .45, .45, .1, BE);
      const drake = (x, y, z, ry, s, big) => { const g = G(x, y, z, ry, s); B(g, 0, 2, 0, 2.6, 2.4, 4, R1); B(g, 0, 1.4, .3, 2.1, 1.5, 3.6, BE); for (const a of [-1, 1]) for (const b of [-1, 1]) { B(g, a * 1.2, .7, b * 1.3, .9, 1.5, 1.1, R2); B(g, a * 1.2, .15, b * 1.3 + .35, 1, .3, 1.5, R2); } const T0 = [[0, 2, -2], [0, 1.6, -3.6], [.7, 1.1, -5], [1.9, .8, -6]]; for (let i = 0; i < 3; i++) seg(g, T0[i], T0[i + 1], 1.5 - i * .4, i % 2 ? R2 : R1, { over: .3 }); B(g, 2.3, .95, -6.4, 1.2, .3, 1.2, '#ffb02e', { ry: .8 });
        const nk = big ? [[0, 2.8, 1.7], [0, 4.6, 2.7], [0, 6, 3.4]] : [[0, 2.7, 1.6], [0, 3.6, 2.2], [0, 4.2, 2.5]]; seg(g, nk[0], nk[1], 1.6, R1, { over: .4 }); seg(g, nk[1], nk[2], 1.4, R1, { over: .4 }); const [hx, hy, hz] = nk[2], h = new THREE.Group(); h.position.set(hx, hy + .5, hz + .3); h.rotation.x = big ? .35 : .05; if (!big) h.scale.setScalar(1.35); g.add(h); B(h, 0, 0, 0, 2, 1.6, 1.9, R1); B(h, 0, -.15, 1.6, 1.5, .8, 1.7, R1); B(h, 0, big ? -1 : -.7, 1.3, 1.3, .35, 1.9, R2, { rx: big ? .4 : 0 }); for (const a of [-1, 1]) { B(h, a * .85, .25, .75, .35, .55, .5, '#ffe14a', { glow: 1 }); B(h, a * .95, .25, 1, .12, .5, .16, '#1b1410'); B(h, a * .65, 1.15, -.7, .38, 1.1, .38, H, { rx: -.6 }); B(h, a * .45, .4, 2.3, .25, .25, .25, R2); } for (let i = 0; i < 4; i++) B(g, 0, 3.4, 1.2 - i * 1.05, .3, .8, .7, '#ffb02e', { rx: -.4 });
        for (const a of [-1, 1]) { const w = new THREE.Group(); w.position.set(a * 1.2, 3, .4); w.rotation.set(1.05, 0, a * (big ? .5 : .3), 'ZXY'); g.add(w); const L = big ? 6.6 : 2.2; B(w, a * L / 2, .1, .7, L, .4, .45, R2); for (let i = 0; i < 4; i++) B(w, a * (L * (.17 + i * .22)), 0, (big ? 2.9 : 1.6) - i * (big ? .3 : .15), L * .22, .2, (big ? 5.2 : 2.6) - i * (big ? .95 : .45), i % 2 ? '#f0873f' : '#e8763a'); } return g; };
      drake(-4, 4.5, -.6, .1, .62, 0); drake(6.6, 12.4, -1, -.3, 1.25, 1); 
      const f = G(5.6, 18.2, 4.8); for (let i = 0; i < 64; i++) { const t = R(), s = .5 + t * 1.8; B(f, -5.4 * t + rr(-1, 1) * t * 1.9, -17 * t + rr(-1, 1) * t * 1.2, 10.6 * t + rr(-1, 1) * t * 1.9, s * rr(.4, 1), s * rr(.4, 1), s * rr(.4, 1), pick(['#ffb02e', '#ff7a1c', '#ffd75e', '#ff5a1f']), { glow: 1, rx: R() * 3, rz: R() * 3 }); }
      boom(0, 0, 16, 1.6); fly(-4, 3.8, 15, .9, .9); fly(4.6, 4.4, 17, -.8, -.9); crowd([[-8, 12, 3], [-5.4, 17, 2.8], [8.6, 14, -2.8], [-11, 14, 2.9]]); look([-15, 21, 56], [-.6, 9.8, 0]);
    },
    train() {
      tower(-15, -5, S, [8, 4], 9); for (let y = 0; y < 7; y++) for (let z = -3; z <= 2; z++) if (!(y > 4 && (z === -3 || z === 2))) vox.delete(key(-7, y, z)); for (let y = 0; y < 7; y++) for (const z of [-4, 3]) put(-7, y, z, S.trim); build();
      const g = G(0, 0, -.5), c1 = '#58e6cf', c2 = '#2ea79c', c3 = '#c9fff3'; B(g, -7.6, 3, 0, .3, 6.6, 5.4, '#16323a'); for (const z of [-1.5, 1.5]) B(g, 5, .1, z, 27, .25, .35, c1, { glow: 1 }); for (let x = -7; x < 19; x += 1.6) B(g, x, -.05, 0, .6, .2, 4.4, '#3d6f70');
      const O = { op: .86 }; for (const x of [-5.6]) { B(g, x, 2.9, 0, 5, 3.8, 3.6, c2, O); B(g, x, 5, 0, 5.4, .5, 4, c1, O); for (const k of [-1.3, 0, 1.3]) B(g, x + k, 3.4, 1.85, .9, 1.1, .12, '#fff3a8', { glow: 1 }); } B(g, -1, 3.4, 0, 3, 4.8, 3.7, c2, O); B(g, -1, 6.1, 0, 3.7, .6, 4.3, c1, O); B(g, -1, 4.2, 1.9, 1.5, 1.5, .12, '#fff3a8', { glow: 1 }); B(g, 3.4, 2.8, 0, 6, 2.9, 2.5, c1, O); B(g, 3.4, 2.8, 0, 6, 2.2, 3.2, c1, O); for (const x of [1.4, 3.4, 5.4]) B(g, x, 2.8, 0, .45, 3.2, 3.5, c2, O); B(g, 5, 5.2, 0, 1.1, 2.2, 1.1, c2, O); B(g, 5, 6.5, 0, 1.6, .5, 1.6, c1, O); B(g, 2.6, 4.7, 0, 1, 1, 1, '#ffd75e');
      B(g, 6.9, 3, 0, 1, 3.4, 3.3, c3); for (const z of [-.85, .85]) B(g, 7.4, 3.4, z, .2, 1, 1, '#10242b'); B(g, 7.42, 2.55, 0, .2, .5, .4, '#10242b'); for (let i = -2; i < 3; i++) B(g, 7.42, 1.6, i * .6, .22, .75, .4, i % 2 ? c3 : '#10242b'); B(g, 7.4, .7, 0, 1.6, .9, 3.6, '#ffd75e', { rz: -.5 }); for (const x of [-7, -4.4, -1.8, .4, 2.6, 4.8]) for (const z of [-1.75, 1.75]) { disc(g, x, .95, z, .92, .3, 'z', '#1f6f6d'); disc(g, x, .95, z * 1.06, .4, .3, 'z', c3); }
      for (let i = 0; i < 16; i++) { const t = i / 16; B(g, 4.6 - t * 11 + rr(-.6, .6), 7.6 + t * 4.4 + rr(-.6, .6), rr(-.8, .8), 1 + t * 1.6, 1 + t * 1.4, 1 + t * 1.6, c3, { op: .8 - t * .5, rx: R(), rz: R() }); } const l = new THREE.PointLight(0x5cffe0, 42, 26, 1.7); l.position.set(9, 6, 4); scene.add(l);
      fly(10.6, 6, 2.6, .8, -1); fly(12.4, 4, -2.4, -.8, -1.3); fly(9.6, 8.6, -.6, 1.5, .8); fly(10, 3.4, 5, .5, -.8); crowd([[15, -1.6, -1.6], [16.6, 1.2, -1.5], [14.4, 3.4, -1.7], [18.6, -.6, -1.5]]); look([27, 17, 43], [1.6, 5.4, 0]);
    },
    human() {
      tower(-14, -5, T, [6]); wall(-6, -3, 9, 4, T, null, 5); build(); const g = G(-10.4, 7.2, -1, 1.1, 1.2); for (const s of [-1, 1]) { disc(g, s * 1.9, 1.5, -.4, 1.65, .5, 'x', '#7d5732'); disc(g, s * 2, 1.5, -.4, 1.25, .5, 'x', '#a9763f'); disc(g, s * 2.1, 1.5, -.4, .5, .6, 'x', '#e0ae49'); } const b = new THREE.Group(); b.position.set(0, 2.3, 0); b.rotation.x = -.62; g.add(b); for (let i = 0; i < 6; i++) { const w = 2.7 + (i === 5 ? .7 : 0), c = i === 5 ? '#ffcf5a' : i % 2 ? '#f7f1e2' : '#d8443c'; B(b, 0, 0, -2 + i * 1.05, w, w * .72, 1.04, c); B(b, 0, 0, -2 + i * 1.05, w * .72, w, 1.04, c); } B(b, 0, 0, 3.86, 1.9, 1.9, .1, '#1b1410'); puff(-5.4, 11.6, 1.6, 14, 1.7);
      const h = G(3.4, 15.4, 6.4); h.scale.setScalar(2); h.rotation.set(1.15, .8, 0, 'YXZ'); B(h, -.25, -.9, 0, .42, 1.1, .45, '#2b3a55'); B(h, .25, -.9, 0, .42, 1.1, .45, '#2b3a55'); B(h, 0, .15, 0, 1, 1.05, .55, '#ff8a1f'); B(h, .55, 1.2, 0, .36, 1.3, .4, '#f2c095'); B(h, -.72, .1, 0, .36, 1, .4, '#f2c095'); B(h, .55, 1.95, 0, .55, .5, .55, '#d8443c'); B(h, 0, 1.1, -.1, .78, .78, .78, '#f2c095'); B(h, 0, 1.45, -.15, .95, .55, .95, '#d8443c'); B(h, 0, 1.2, .26, .8, .24, .14, '#9ad9ff'); B(h, 0, -.6, -.5, 1.1, 2.2, .12, '#d8443c', { rx: .22 });
      dots([[-5.4, 12.4, 2.2], [-3, 14.4, 3.6], [-.4, 15.6, 5], [1.4, 15.8, 5.8]]); const ring = G(10.4, -.38, 11.6); for (let i = 0; i < 28; i++) { const a = i / 28 * 6.283; B(ring, Math.cos(a) * 4.4, 0, Math.sin(a) * 4.4, .55, .12, .9, '#ff5a3c', { glow: 1, ry: -a }); } for (let i = 0; i < 12; i++) { const a = i / 12 * 6.283; B(ring, Math.cos(a) * 1.5, 0, Math.sin(a) * 1.5, .4, .12, .6, '#ff5a3c', { glow: 1, ry: -a }); }
      R = rng(21); crowd([[8.6, 10.4, -2.4], [10.6, 12.6, -2.6], [12.4, 10.4, -2.2], [10.2, 9, -2.2], [8.2, 13.2, -2.8], [13, 13.4, -2.4], [4, 13.4, -2.6]]); look([-9, 22, 54], [-.4, 7.6, 3]);
    },
    disco() {
      scene.background = C('#3d3564'); scene.fog = new THREE.Fog(0x3d3564, 60, 170); sun.intensity = 1.15; sun.color = C('#b9b6ff'); scene.children.find(o => o.isHemisphereLight).intensity = .75;
      room(-11, 0, -3, 4, 11, 5, S, { win: false }); room(7, 0, -3, 4, 11, 5, S, { win: false }); for (let x = -11; x < 11; x++) for (let z = -3; z < 2; z++) for (let y = 12; y < 14; y++) put(x, y, z, y === 13 && (z === -3 || z === 1) ? S.trim : S.a); for (let x = -11; x < 11; x += 2) for (const z of [-3, 1]) put(x, 14, z, S.a); build();
      const g = G(-.5, 7.6, 0); seg(g, [0, 4, 0], [0, 2.4, 0], .3, '#e0ae49'); const bc = ['#eef3ff', '#c9d6f5', '#a9b9e6', '#ffffff', '#ff8fd2', '#8ff0ff']; ballOf(g, 2.75, bc, .62); const cols = ['#ff4fa3', '#36d6ff', '#ffe14a', '#7dff6a', '#b46bff'];
      for (let x = 0; x < 9; x++) for (let z = 0; z < 6; z++) B(extra, -8.5 + x * 2, -.12, 3 + z * 2, 1.9, .3, 1.9, C(cols[(x * 2 + z * 3) % 5]).multiplyScalar(.5), { glow: 1 }); for (let i = 0; i < 7; i++) { const a = -1.15 + i * .383, m = seg(extra, [-.5, 7.6, .5], [-.5 + Math.sin(a) * 13, -.3, 9 + Math.cos(a * 2) * 4], 1, cols[i % 5], { op: .2 }); m.material = new THREE.MeshBasicMaterial({ color: cols[i % 5], transparent: true, opacity: .2, depthWrite: false, blending: THREE.AdditiveBlending }); m.castShadow = false; }
      for (const [i, c] of [[-5, 0xff4fa3], [0, 0x36d6ff], [5, 0xffd23a]]) { const l = new THREE.PointLight(c, 38, 22, 1.6); l.position.set(i, 5, 9); scene.add(l); }
      const dance = (x, z, ry, tilt, y = 0) => { const q0 = goblin(x, z, ry); q0.position.y = y; q0.rotation.z = tilt; q0.legs[0].rotation.x = -.7; q0.legs[1].rotation.x = .5; q0.arm.rotation.x = -1.9; return q0; }; R = rng(9); for (const a of [[-6, 5, .3, .25, .5], [-3, 7.4, -.4, -.25, 0], [.2, 5.6, .5, .2, .9], [3.2, 7.8, 0, -.3, 0], [6, 5.4, -.6, .25, .4], [-4.8, 10.6, .6, .2, 0], [-.6, 10.8, -.2, -.2, .7], [4.6, 11, .2, .28, .2]]) dance(...a); look([-9, 17, 47], [-.4, 6.2, 2]);
    },
    cat() {
      wall(-13, -3, 24, 6, S, null, 6); cut(-5, 5, 6, 6, -3, 2); build(); const g = G(.4, 5.6, -.4, .12, 1.25), O = '#f0953f', D = '#d67a2a', W = '#fff3df'; B(g, 0, 3, -.6, 5.2, 5.4, 4.4, O); B(g, 0, 2.6, 1.5, 3.4, 4.2, .6, W); for (const y of [2, 3.6, 5]) for (const s of [-1, 1]) B(g, s * 2.45, y, -.7, .5, .6, 3.2, D);
      for (const s of [-1, 1]) { B(g, s * 1.9, .7, 1.4, 1.8, 1.4, 2.6, O); B(g, s * 1.9, .35, 2.8, 1.7, .8, .5, W); } B(g, -1.2, 2.2, 2.1, 1.3, 3.8, 1.3, O); B(g, -1.2, .45, 2.6, 1.5, .8, 1.7, W); seg(g, [1.7, 4.4, 1.5], [4.4, 3, 5], 1.35, O, { over: .4 }); B(g, 4.8, 2.7, 5.5, 1.7, 1.5, 1.7, W); for (let i = -1; i < 2; i++) B(g, 5.3 + i * .1, 2.2, 6.2 + i * -.5, .22, .7, .22, '#fffaf0', { rz: .5 });
      const h = new THREE.Group(); h.position.set(.2, 7.5, .5); h.rotation.set(.24, .3, .08); g.add(h); B(h, 0, 0, 0, 5, 4, 3.8, O); B(h, 0, -.8, 2, 2.6, 1.6, .7, W); B(h, 0, -.3, 2.45, .7, .5, .3, '#f27c8d'); for (const s of [-1, 1]) { B(h, s * 1.25, .55, 1.95, 1, 1.15, .16, '#c9f26a', { glow: 1 }); B(h, s * 1.2, .55, 2.05, .34, 1.1, .12, '#1b1410'); B(h, s * 1.75, 2.5, .2, 1.4, 1.5, .8, O); B(h, s * 1.75, 3.4, .2, .8, .7, .7, O); B(h, s * 1.75, 2.5, .65, .7, 1, .1, '#f7a9b0'); for (const k of [-.3, .25]) B(h, s * 2.3, -.8 + k, 2.2, 1.9, .1, .1, '#fffaf0', { rz: s * k * .5 }); B(h, s * 2.5, .1, -.1, .2, .5, 2.6, D); } for (const x of [-.8, 0, .8]) B(h, x, 1.95, .2, .42, .3, 3.2, D);
      const t = [[-2.4, 1, -2], [-5, .9, -1.6], [-6.6, 2.4, -1.3], [-6.4, 4.4, -1.2], [-5.2, 5.6, -1.2]]; for (let i = 0; i < 4; i++) seg(g, t[i], t[i + 1], 1.2, i % 2 ? D : O, { over: .7 }); 
      fly(10.4, 8.6, 9, .9, -1.1); fly(12.6, 6.2, 7.4, -.9, -1.4); fly(8.6, 4.6, 11.6, 1.6, -.6); for (let i = 0; i < 9; i++) B(extra, 6.6 + i * .5, 8 + Math.sin(i / 3) * 1 - i * .12, 7.4 - i * .1, .5, .16, .16, '#ffffff', { op: .75, rz: -.2 }); crowd([[-9, 8, 3], [-5.6, 10, 2.9], [-2, 8.6, 3.2], [1.4, 11, 3.1], [-7.4, 13, 2.8]]); look([-8, 18, 52], [.4, 8.2, 1]);
    },
    pinball() {
      tower(-15, -7, S, [6, 4], 7); wall(-8, -6, 20, 5, S, null, 3); room(12, 0, -7, 6, 7, 6, S); crown(12, 8, -7, 6, 6, S); for (let z = -1; z < 13; z++) for (let x = 14; x < 17; x++) { for (let y = 0; y < 5; y++) put(x, y, z, y === 0 ? S.trim : S.a); if ((x === 14 || x === 16) && z % 2 === 0) put(x, 5, z, S.a); } build();
      const g = G(-11.6, 11.3, -3.6, .75, 1.15), bz = '#e0ae49'; B(g, 0, .4, 0, 4.4, .8, 4.4, '#3b414d'); const b = new THREE.Group(); b.position.set(0, 2.6, 0); b.rotation.x = .22; g.add(b); disc(b, 0, 0, .4, 1.5, 4.6, 'z', '#c9303c'); disc(b, 0, 0, 2.7, 1.8, .7, 'z', bz); disc(b, 0, 0, 3.08, 1.35, .1, 'z', '#1b1410'); for (let i = 0; i < 4; i++) disc(b, 0, 0, -2.2 - i * .55, 1.1, .24, 'z', '#c9d0de'); disc(b, 0, 0, -4.4, .35, 2.4, 'z', '#8a909c'); disc(b, 0, 0, -5.4, .8, .5, 'z', bz);
      const bump = (x, z, c) => { disc(extra, x, .3, z, 2, .9, 'y', '#f7f1e2'); disc(extra, x, 1.3, z, 1.5, 1.3, 'y', c); disc(extra, x, 2.2, z, 1.9, .55, 'y', bz); const t = disc(extra, x, 2.55, z, 1.3, .3, 'y', '#ffe14a', { glow: 1 }); }; bump(-5.4, 10.6, '#c9303c'); bump(5.6, 3.6, '#2f63c0'); bump(6.4, 13, '#c9303c');
      const steel = (x, y, z, r0, op) => { const m = new THREE.Mesh(new THREE.SphereGeometry(r0, 32, 20), new THREE.MeshStandardMaterial({ color: '#dfe6f2', roughness: .22, metalness: .35, transparent: op < 1, opacity: op })); m.position.set(x, y, z); m.castShadow = op === 1; extra.add(m); }; steel(-.4, 2, 9.2, 2.1, 1); 
      dots([[-9, 12, -1], [-7.4, 7, 6], [-6.4, 2, 8.6]]); dots([[-5, 1.4, 8.4], [-1, 1.4, -1.8], [3.8, 1.4, 2.2]]); dots([[6.8, 1.4, 5.4], [12.6, 1.4, 8.6], [8.4, 1.4, 12]]); dots([[4.8, 1.4, 11.8], [2.2, 1.4, 10.4]]); for (const [x, z] of [[-1, -2.4], [12.9, 8.6]]) { const h = G(x, 1.6, z); for (let i = 0; i < 6; i++) B(h, 0, 0, 0, .3, 3, .3, '#fff3a8', { glow: 1, rz: i * .52, ry: x > 5 ? 1.57 : 0 }); }
      fly(-3, 4.8, 12, .9, 1); fly(1.6, 5.8, 7.4, -.8, -1); fly(-2.6, 4.2, 6.6, 1.5, .4); fly(2.4, 3.4, 13.4, .5, -.8); crowd([[-.6, 15.4, 3.2], [-10.6, 13.6, 2.7], [10, 5.6, -2], [-8.4, 5.4, 2.8]]); look([-13, 32, 56], [-.6, 5.2, 1]);
    },
    moon() {
      scene.background = C('#1c2647'); scene.fog = new THREE.Fog(0x1c2647, 70, 190); sun.intensity = 1.5; sun.color = C('#aebdff'); scene.children.find(o => o.isHemisphereLight).intensity = .62; for (let i = 0; i < 70; i++) B(extra, rr(-60, 60), rr(-6, 46), rr(-70, -50), .4, .4, .4, '#fffbe6', { glow: 1 });
      tower(-16, -5, S, [6, 4]); build(); const g = G(-12.4, 11.3, -1, .6, 1.2); B(g, 0, .4, 0, 5, .8, 4, '#3b414d'); for (const s of [-1, 1]) { B(g, s * 1.9, 2, 0, .6, 3, 1.2, '#59616f'); for (const r0 of [0, .785, 1.571, 2.356]) B(g, s * 2.5, 2.7, 0, .35, 4.2, .4, '#e0ae49', { rx: r0 }); disc(g, s * 2.5, 2.7, 0, .7, .5, 'x', '#e0ae49'); } disc(g, 0, 2.7, 0, 1.15, 3.4, 'x', '#7d5732'); for (const x of [-1, -.4, .2, .8]) disc(g, x, 2.7, 0, 1.4, .36, 'x', '#aeb7c9');
      const m = G(5.4, 12.6, 5); m.rotation.set(.1, -.3, -.12); const cr = [[2, 3, 5.4, 1.9], [-3.4, .4, 5.2, 1.5], [1.6, -3.4, 4.9, 1.6], [5, 0, 3.6, 1.4], [-2.4, 4.6, 3.4, 1.2]]; ballOf(m, 6.4, ['#f6eec4', '#efe5b4', '#fbf5d6'], .92, (x, y, z) => { for (const [a, b, c, r0] of cr) if (Math.hypot(x - a, y - b, z - c) < r0) return '#cdbf8a'; return 0; }); m.traverse(o => { if (o.isMesh) { o.material.emissive = C('#fff0b0'); o.material.emissiveIntensity = .16; } }); const l = new THREE.PointLight(0xfff0b4, 95, 46, 1.6); l.position.set(-1, 9, 20); scene.add(l);
      const A = V([-10.6, 14.6, .4]), Z = V([.6, 16.6, 5.6]), n = 13; for (let i = 0; i <= n; i++) { const p = A.clone().lerp(Z, i / n); p.y -= Math.sin(i / n * Math.PI) * 1; const c = G(p.x, p.y, p.z, -.45); c.rotation.x = i % 2 ? 1.571 : 0; for (const [x, y, w, h] of [[0, .32, 1.15, .24], [0, -.32, 1.15, .24], [.48, 0, .24, .6], [-.48, 0, .24, .6]]) B(c, x, y, 0, w, h, .26, '#aeb7c9'); }
      const sh = B(extra, 5.4, -.4, 7.4, 10, .06, 9, '#0f1730', { op: .5 }); R = rng(12); crowd([[2.6, 9, -2.6], [5, 10.6, 3.2], [7.6, 9.2, 2.9], [4, 12.8, 3], [9.4, 11.6, 2.6], [12.4, 9.6, -2.2], [-1.4, 12, -2.4]]); look([-9, 20, 56], [-1.4, 9.4, 1]);
    },
    fish() {
      tower(-14, -5, T, [6, 6]); wall(-6, -3, 9, 5, T, null, 5); build(); const g = G(-10, 13.6, .6, .95, 1.3); B(g, 0, .55, -.3, 1.8, 1.1, 1.6, '#7d5732'); for (const s of [-1, 1]) { B(g, s * .3, 1.2, .5, .46, .5, 1.3, '#3f6f96'); B(g, s * .3, .7, 1.1, .46, 1.1, .5, '#3f6f96'); B(g, s * .62, 2.1, .6, .36, .4, 1.2, '#f2c095', { ry: -s * .4 }); } B(g, 0, 2, 0, 1.1, 1.3, .7, '#ffcf3a'); B(g, 0, 3, 0, .85, .8, .8, '#f2c095'); B(g, 0, 2.72, .42, .7, .36, .2, '#efe9dc'); B(g, 0, 3.42, 0, 2.1, .2, 2.1, '#e3c27a'); B(g, 0, 3.7, 0, 1.1, .5, 1.1, '#d6b265'); 
      const P = [[-8.6, 16, 1.6], [-4, 21, 4], [.6, 23.6, 6.2], [4.4, 23.8, 7.8]]; for (let i = 0; i < 3; i++) seg(extra, P[i], P[i + 1], .5 - i * .12, i % 2 ? '#8a5f36' : '#a9763f', { over: .15 }); seg(extra, P[3], [5, 15.6, 8.2], .1, '#ffffff'); B(extra, 5, 15.2, 8.2, .26, 1, .26, '#c9d0de'); B(extra, 5.3, 14.7, 8.2, .8, .26, .26, '#c9d0de'); const big = fly(5, 9.7, 8.2, .25, .15); big.scale.setScalar(1.9); big.legs[0].rotation.x = .7; big.legs[1].rotation.x = -.6;
      for (let y = 1; y < 9; y += 1.3) B(extra, 5, y, 8.2, .3, .6, .3, '#ffe14a', { glow: 1 }); const ring = G(5, -.38, 8.2); for (let i = 0; i < 20; i++) { const a = i / 20 * 6.283; B(ring, Math.cos(a) * 3.2, 0, Math.sin(a) * 3.2, .5, .12, .8, '#ff5a3c', { glow: 1, ry: -a }); } R = rng(8); crowd([[3, 10, 0], [6.4, 10.4, .2], [4.6, 7, .1], [8.6, 8, 3.4], [1, 12.6, 2.8], [11, 11.6, 2.8]]); B(extra, -7.4, 13.8, 2.6, 1.3, 1.2, 1.3, '#8a909c'); look([-8, 21, 60], [-1.6, 11, 2]);
    },
    snow() {
      tower(-14, -5, S, [6, 5]); wall(-6, -3, 6, 5, S, null, 5); build(); const g = G(-10.4, 12.3, -.6, .9, 1.25), ic = ['#ffffff', '#eef7ff', '#e0eefa', '#f7fbff']; B(g, 0, .4, 0, 4.6, .8, 4.6, '#3f6f96'); for (const s of [-1, 1]) B(g, s * 2, 2, 0, .6, 2.6, 3.4, '#5a8fb8'); B(g, 0, 1.6, .8, 3.4, .4, 4.6, '#a9e2f7', { rx: .38 }); const sb = G(0, 0, 0); sb.position.set(0, 3.2, .4); g.add(sb); ballOf(sb, 1.45, ic, .55);
      for (const [x, y, z, r0] of [[-6, 7.6, 3.4, 1.5], [-2.6, 1.6, 6.4, 2]]) { const b = G(x, y, z); b.rotation.set(R(), R(), R()); ballOf(b, r0, ic, .6); } const m = G(5, 4.6, 9.6); m.rotation.set(.5, .2, .4); ballOf(m, 5, ic, .92); m.traverse(o => { if (o.isMesh) o.material.roughness = .6; }); B(extra, -.4, -.42, 7.4, 8, .1, 4, '#f4faff', { ry: -.3 }); B(extra, 3.6, -.41, 9.2, 5, .1, 6.6, '#f4faff', { ry: -.3 });
      const st = (d, r0, tilt) => { const q0 = V(d).normalize(), h = fly(5 + q0.x * r0, 4.6 + q0.y * r0, 9.6 + q0.z * r0, 0, 0, 0); h.quaternion.setFromUnitVectors(UP, q0); h.rotateY(tilt); h.legs[0].rotation.x = .8; h.legs[1].rotation.x = -.7; }; st([-.5, .55, .8], 4.1, .4); st([.75, .1, .8], 4.1, 1.4); st([.15, 1, .25], 4.1, 2.4); st([-.95, .05, .35], 4.1, .4); st([.1, -.25, 1], 4.2, .3); st([.95, .75, .2], 4.1, 3);
      for (let i = 0; i < 26; i++) B(extra, rr(-6, 9), rr(.2, 3), rr(6, 14), .4, .4, .4, '#ffffff', { rx: R() * 3, rz: R() * 3 }); crowd([[12.4, 12, 1], [14.6, 9.6, 1.2], [13.4, 15, .8]]); look([-10, 20, 54], [-.4, 7.4, 2]);
    },
  };
  R = rng(3); scenes[N]();
}
let gobs = [], victims = [], bar;
if (MODE === 'clip') {
  room(-14, 0, -4, 8, 6, 8, S); room(-14, 7, -4, 8, 6, 8, S); peak(-14, 14, -4, 8, 8, S); room(6, 0, -4, 8, 6, 8, S); peak(6, 7, -4, 8, 8, S);
  wall(-6, -2, 12, 6, T, 'w', 3); for (const x of [-14]) for (let y = 9; y < 12; y++) put(x + 3, y, 4, S.cloth); build();
  const hit = [-3.5, 1, 3.8]; R = rng(77); victims = list.filter(v => v.part === 'w');
   // a column falls from the top down, so nothing floats; the bottom row goes last
  victims.forEach(v => { const dx = Math.min(...hit.map(h => Math.abs(v.x - h))); v.o = (v.y === 0 ? (v.z === -1 ? 200 : 100) : 0) + (6 - v.y) * 2.1 + dx * 1.5 + (1 - v.z) * .9 + rr(0, .6); }); 
  const cols = {}; victims.forEach(v => (cols[v.x + '|' + v.z] ||= []).push(v)); for (const c of Object.values(cols)) { c.sort((a, b) => b.y - a.y); let m = -1; for (const v of c) { if (v.o <= m) v.o = m + .3; m = v.o; } }
  victims.sort((a, b) => a.o - b.o); const n = victims.length, T0 = 1.5, T1 = 7.2, last = victims.filter(v => v.y === 0 && v.z === -1).length;
  victims.forEach((v, i) => { const up = n - last; v.t = i < up ? T0 + (T1 - T0) * (i / up) : 9.3 + rr(0, .16); v.vx = rr(-2.2, 2.2); v.vz = rr(1.5, 6); v.vy = rr(1, 5); v.sx = rr(-7, 7); v.sz = rr(-7, 7); v.back = 12.3 + (v.y * 6 + Math.abs(v.x) * .35 + R()) / 46 * 2.5; });
  for (let i = 0; i < 5; i++) { const g = goblin([-4.6, -2.3, 0, 2.3, 4.5][i], 3); g.ph = R(); g.x0 = g.position.x; g.z0 = 2.7 + (i % 2) * .7; gobs.push(g); }
  cam.position.set(3, 27, 32); cam.lookAt(-.6, 3.6, 0);
}
const r = new THREE.WebGLRenderer({ preserveDrawingBuffer: true }); r.setSize(W, H); r.shadowMap.enabled = true; r.shadowMap.type = THREE.PCFSoftShadowMap; r.toneMapping = THREE.ACESFilmicToneMapping; r.toneMappingExposure = 1.02; document.body.appendChild(r.domElement);
cam.updateMatrixWorld(); if (MODE !== 'clip') build.done = 1;
const comp = new EffectComposer(r); comp.addPass(new RenderPass(scene, cam)); const ao = new GTAOPass(scene, cam, W, H); ao.updateGtaoMaterial({ radius: .9, distanceExponent: 1.3, thickness: 1.2, scale: 1.2, samples: MODE === 'clip' ? 8 : 16 }); comp.addPass(ao);
comp.addPass(new UnrealBloomPass(new THREE.Vector2(W, H), .26, .4, 1)); comp.addPass(new OutputPass()); comp.addPass(new SMAAPass(W, H));
const white = C('#ffffff'), ease = k => { const s = 1.5; k -= 1; return k * k * ((s + 1) * k + s) + 1; };
window.frame = t => {
  let left = 0; const c = new THREE.Color();
  for (const v of victims) {
    if (t < v.t) { left++; const hot = v.t - t < .16; place(v, v.x + (hot ? .06 : 0), v.y, v.z, 0, 0, 1); v.mesh.setColorAt(v.i, hot ? c.copy(v.c).lerp(white, .55) : v.c); continue; }
    let u = Math.min(t, 40) - v.t, x = v.x, y = v.y, z = v.z, vx = v.vx, vy = v.vy, vz = v.vz, rx = 0, rz = 0; const dt = 1 / 48;  // fall, bounce, roll to rest
    for (let s = 0; s < Math.min(u, 2.4); s += dt) { vy -= 30 * dt; x += vx * dt; y += vy * dt; z += vz * dt; if (y < -.2) { y = -.2; vy = Math.abs(vy) > 3 ? -vy * .35 : 0; vx *= .6; vz *= .6; } const sp = Math.hypot(vx, vz) / 6 + (y > 0 ? .5 : 0); rx += v.sx * dt * sp; rz += v.sz * dt * sp; }
    let s = .62 * Math.max(0, 1 - Math.max(0, u - 1.4) / .8) + .0001; if (u < .15) s = 1 - u / .15 * .38; let col = v.c;
    if (t > v.back - .5) { const k = Math.min(1, (t - v.back + .5) / .5), kk = ease(k), gx = v.x + (v.i % 5 - 2) * 1.6, gz = v.z + 3.5; x = gx + (v.x - gx) * kk; z = gz + (v.z - gz) * kk; y = -.3 + (v.y + .3) * kk + Math.sin(Math.min(1, k) * Math.PI) * 2.2; rx = (1 - k) * 5; rz = (1 - k) * 3; s = .3 + .7 * k; if (k >= 1) { x = v.x; y = v.y; z = v.z; rx = rz = 0; s = 1; left++; } const f = Math.max(0, 1 - (t - v.back) / .3); col = c.copy(v.c).lerp(white, k < 1 ? .35 : .6 * f); }
    place(v, x, y, z, rx, rz, s); v.mesh.setColorAt(v.i, col);
  }
  for (const g of gobs) { const walk = t < 1.4 ? 1 : t > 9.6 && t < 11.8 ? 1 : 0; let z = g.z0 + Math.max(0, 1.4 - t) * 6; if (t > 9.6) z = g.z0 - (t - 9.6) * 4.4; const ph = t * 1.7 + g.ph; g.position.z = z; g.position.x = g.x0; const a = walk ? Math.sin(t * 14 + g.ph * 6) * .7 : 0; g.legs[0].rotation.x = a; g.legs[1].rotation.x = -a; const sw = (ph % 1); g.arm.rotation.x = walk || t > 9.35 ? -.2 : sw < .55 ? -1.5 * (sw / .55) : -1.5 + 2.3 * Math.min(1, (sw - .55) / .16) - Math.max(0, sw - .71) * 2.6; g.position.y = walk ? Math.abs(Math.sin(t * 14 + g.ph * 6)) * .16 : 0; const die = 11.4 + g.ph * .35; const k = Math.max(0, Math.min(1, (t - die) / .22)); g.scale.setScalar(Math.max(.001, 1 - k)); g.visible = k < 1; }
  for (const m of meshes) { m.instanceMatrix.needsUpdate = true; m.instanceColor.needsUpdate = true; } comp.render(); return victims.length ? left / victims.length : 1;
};
window.project = p => { const v = new THREE.Vector3(...p).project(cam); return [(v.x + 1) / 2 * W, (1 - v.y) / 2 * H]; };
window.frame(0); window.cubes = list.length; window.done = true;
