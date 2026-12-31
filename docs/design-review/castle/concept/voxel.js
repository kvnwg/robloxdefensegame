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
  for (const [l, g] of [[solid, 0], [glow, 1]]) { const m = new THREE.InstancedMesh(g ? plain : unit, mat(g), l.length); l.forEach((v, i) => { v.mesh = m; v.i = i; v.c = C(v.col).multiplyScalar(g ? 1.25 : rr(.95, 1.05)); m.setColorAt(i, v.c); place(v, v.x, v.low ? -.9 : v.y, v.z, 0, 0, 1); }); m.castShadow = !g; m.receiveShadow = !g; m.frustumCulled = false; scene.add(m); meshes.push(m); }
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
