// preview.js: draws the parts lists of preview.luau (and film.luau) as the game would show them: plain blocks with hard
// edges, the kit's colours, daylight, on grass or on a castle wall of cubes, beside a player (5 studs) and goblins.
// Studs everywhere, y up, a turret's front is -Z. Opened by preview_shot.js:
//   ?data=file.json&view=one|front|back|wall|phone|line|sheet|film&id=RockGoat
import * as THREE from 'three';
import { EffectComposer } from 'three/addons/postprocessing/EffectComposer.js';
import { RenderPass } from 'three/addons/postprocessing/RenderPass.js';
import { GTAOPass } from 'three/addons/postprocessing/GTAOPass.js';
import { UnrealBloomPass } from 'three/addons/postprocessing/UnrealBloomPass.js';
import { OutputPass } from 'three/addons/postprocessing/OutputPass.js';
import { SMAAPass } from 'three/addons/postprocessing/SMAAPass.js';
import { RoomEnvironment } from 'three/addons/environments/RoomEnvironment.js';

const Q = new URLSearchParams(location.search), VIEW = Q.get('view') || 'one', W = innerWidth, H = innerHeight;
const data = await (await fetch('/data?f=' + encodeURIComponent(Q.get('data')))).json();
const all = Object.values(data.turrets || {}), byId = Object.fromEntries(all.flatMap((t, i) => [[t.id, t], [String(i), t]])); // by id, or by number when one turret is in it twice (an empty Lua list comes as {})
const ids = (Q.get('id') || all.map(t => t.id).join(',')).split(',');

const rng = s => () => ((s = (s * 16807) % 2147483647) - 1) / 2147483646;
const R = rng(7), rr = (a, b) => a + (b - a) * R(), pick = a => a[Math.floor(R() * a.length)];
const scene = new THREE.Scene(); scene.background = new THREE.Color('#9fd0f2'); scene.fog = new THREE.Fog(0xb9dcf0, 120, 420);
scene.add(new THREE.HemisphereLight(0xcfe4ff, 0xa3a97a, 1.75));
const sun = new THREE.DirectionalLight(0xffe8c4, 2.7); sun.castShadow = true; sun.shadow.mapSize.set(4096, 4096); sun.shadow.bias = -.0004; sun.shadow.normalBias = .04;
scene.add(sun, sun.target);
const renderer = new THREE.WebGLRenderer({ antialias: false, preserveDrawingBuffer: true });
renderer.setPixelRatio(devicePixelRatio); renderer.setSize(W, H); renderer.shadowMap.enabled = true; renderer.shadowMap.type = THREE.PCFSoftShadowMap;
renderer.toneMapping = THREE.ACESFilmicToneMapping; renderer.toneMappingExposure = 1.02; document.body.append(renderer.domElement);
const env = new THREE.PMREMGenerator(renderer).fromScene(new RoomEnvironment(), .04).texture;

// ---------------------------------------------------------------- parts
const box = new THREE.BoxGeometry(1, 1, 1);
const wedge = new THREE.BufferGeometry(); { // full height at +Z, nothing at -Z
  const v = [[-.5, -.5, -.5], [.5, -.5, -.5], [.5, -.5, .5], [-.5, -.5, .5], [-.5, .5, .5], [.5, .5, .5]];
  const f = [[0, 1, 2], [0, 2, 3], [3, 2, 5], [3, 5, 4], [0, 4, 5], [0, 5, 1], [0, 3, 4], [1, 5, 2]];
  wedge.setAttribute('position', new THREE.Float32BufferAttribute(f.flatMap(t => t.flatMap(i => v[i])), 3)); wedge.computeVertexNormals();
}
const cyl = new THREE.CylinderGeometry(.5, .5, 1, 28); cyl.rotateZ(Math.PI / 2);
const ball = new THREE.SphereGeometry(.5, 28, 18);
const GEO = { Block: box, WedgePart: wedge, Cylinder: cyl, Ball: ball };
const mats = new Map();
function material(p) {
  const key = [p.c, p.m, p.t, p.r].join();
  if (mats.has(key)) return mats.get(key);
  let m;
  if (p.m === 'Neon') m = new THREE.MeshBasicMaterial({ color: new THREE.Color('#' + p.c).multiplyScalar(1.15), toneMapped: false });
  else {
    m = new THREE.MeshStandardMaterial({ color: '#' + p.c, roughness: p.m === 'Metal' ? .4 : .62, metalness: p.m === 'Metal' ? .35 : 0 });
    if (p.r > 0) { m.envMap = env; m.metalness = Math.min(1, p.r * 1.6); m.roughness = .18; }
  }
  if (p.t > 0) { m.transparent = true; m.opacity = 1 - p.t; m.depthWrite = false; }
  mats.set(key, m);
  return m;
}
const M4 = c => new THREE.Matrix4().set(c[3], c[4], c[5], c[0], c[6], c[7], c[8], c[1], c[9], c[10], c[11], c[2], 0, 0, 0, 1);
function addPart(g, p) {
  const m = new THREE.Mesh(GEO[p.k] || box, material(p));
  m.matrixAutoUpdate = false;
  m.matrix.copy(M4(p.cf)).multiply(new THREE.Matrix4().makeScale(p.s[0], p.s[1], p.s[2]));
  m.castShadow = p.m !== 'Neon' && p.t < .5; m.receiveShadow = p.m !== 'Neon';
  g.add(m);
  return m;
}
function turret(t, x, y, z, ry = 0, o = {}) {
  const g = new THREE.Group();
  for (const p of t.parts) addPart(g, p);
  if (o.bracket) for (const p of t.bracket) addPart(g, p);
  g.position.set(x, y, z); g.rotation.y = ry; scene.add(g);
  return g;
}

// ---------------------------------------------------------------- the world round it
const B = (g, x, y, z, w, h, d, c, o = {}) => {
  const m = new THREE.Mesh(box, new THREE.MeshStandardMaterial({ color: c, roughness: .8 }));
  m.position.set(x, y, z); m.scale.set(w, h, d); m.rotation.set(o.rx || 0, o.ry || 0, o.rz || 0); m.castShadow = m.receiveShadow = true; g.add(m); return m;
};
function ground() {
  const g = new THREE.PlaneGeometry(900, 900, 150, 150); g.rotateX(-Math.PI / 2);
  const c = [], a = new THREE.Color('#7fb24a'), b = new THREE.Color('#97c65d');
  for (let i = 0; i < g.attributes.position.count; i++) { const k = a.clone().lerp(b, R()); c.push(k.r, k.g, k.b); }
  g.setAttribute('color', new THREE.Float32BufferAttribute(c, 3));
  const m = new THREE.Mesh(g, new THREE.MeshStandardMaterial({ vertexColors: true, roughness: 1 })); m.receiveShadow = true; scene.add(m);
}
// a castle wall of 1.5 stud cubes with two courses of trim: its -Z face at z
function castle(x0, x1, y1, z, deep = 6, o = {}) {
  const U = 1.5, A = ['#b3afa6', '#a5a199', '#bfbab0', '#99958e'], T = ['#d8d0bf', '#cdc5b3'], list = [];
  const nx = Math.round((x1 - x0) / U), ny = Math.round(y1 / U), nz = Math.round(deep / U);
  for (let i = 0; i < nx; i++) for (let j = 0; j < ny; j++) for (let k = 0; k < nz; k++) {
    if (i && i < nx - 1 && j < ny - 1 && k && k < nz - 1) continue;
    list.push([x0 + (i + .5) * U, (j + .5) * U, z + (k + .5) * U, j === 0 || j === ny - 1 ? pick(T) : pick(A)]);
  }
  if (o.crown) for (let i = 0; i < nx; i++) if (i % 2 === 0) for (const k of [0, nz - 1]) if (!o.gap || Math.abs(x0 + (i + .5) * U - o.gap[0]) > o.gap[1]) list.push([x0 + (i + .5) * U, y1 + U / 2, z + (k + .5) * U, pick(A)]);
  const m = new THREE.InstancedMesh(box, new THREE.MeshStandardMaterial({ roughness: .85 }), list.length), q = new THREE.Matrix4();
  list.forEach((c, i) => { m.setMatrixAt(i, q.makeScale(U * .985, U * .985, U * .985).setPosition(c[0], c[1], c[2])); m.setColorAt(i, new THREE.Color(c[3]).multiplyScalar(rr(.96, 1.04))); });
  m.castShadow = m.receiveShadow = true; m.frustumCulled = false; scene.add(m);
}
// a castle's parts as tools/castle/draw.luau has them: [x, y, z, sx, sy, sz, colour, glows, yaw]
// broken(shares): of a part with that share of its health the stones go, the top ones first (only a stand-in: the game's own way is CastleCubes)
function blocks(list) {
  const meshes = [];
  for (const glow of [false, true]) {
    const own = list.filter(b => !!b[7] === glow); if (!own.length) continue;
    const m = new THREE.InstancedMesh(box, glow ? new THREE.MeshBasicMaterial() : new THREE.MeshStandardMaterial({ roughness: .85 }), own.length), q = new THREE.Matrix4(), s = new THREE.Matrix4();
    own.forEach((b, i) => { m.setMatrixAt(i, q.makeRotationY(b[8] || 0).setPosition(b[0], b[1], b[2]).multiply(s.makeScale(b[3], b[4], b[5]))); m.setColorAt(i, new THREE.Color(b[6])); });
    m.castShadow = m.receiveShadow = !glow; m.frustumCulled = false; scene.add(m); meshes.push([m, own]);
  }
  const top = {}, foot = {}; for (const b of list) { top[b[9]] = Math.max(top[b[9]] ?? -1e9, b[1]); foot[b[9]] = Math.min(foot[b[9]] ?? 1e9, b[1]); }
  const q = new THREE.Matrix4(), s = new THREE.Matrix4(), rand = rng(5), when = new Map(list.map(b => [b, .1 + .9 * (.7 * (b[1] - foot[b[9]]) / Math.max(top[b[9]] - foot[b[9]], 1) + .3 * rand())]));
  return shares => {
    for (const [m, own] of meshes) {
      own.forEach((b, i) => { const h = shares[b[9]] ?? 1, k = h >= 1 || when.get(b) <= h ? 1 : 1e-4; m.setMatrixAt(i, q.makeRotationY(b[8] || 0).setPosition(b[0], b[1], b[2]).multiply(s.makeScale(b[3] * k, b[4] * k, b[5] * k))); });
      m.instanceMatrix.needsUpdate = true;
    }
  };
}
// a player: 5 studs tall
function hero(x, y, z, ry = 0) {
  const g = new THREE.Group(), S = '#f2c095', P = '#2b3a55', T = '#ff8a1f';
  for (const s of [-1, 1]) { B(g, s * .5, 1, 0, .95, 2, .95, P); B(g, s * 1.5, 3, 0, .95, 2, .95, S, { rx: s * .25 }); B(g, s * .22, 4.62, -.61, .16, .24, .04, '#2b2a33'); }
  B(g, 0, 3, 0, 2, 2, 1, T); B(g, 0, 4.55, 0, 1.2, 1.2, 1.2, S); B(g, 0, 5.15, .06, 1.34, .4, 1.34, '#5b3416');
  g.position.set(x, y, z); g.rotation.y = ry; scene.add(g); return g;
}
function goblin(x, z, ry = 0, y = 0) {
  const g = new THREE.Group(), sk = pick(['#6fae3c', '#5f9c35', '#7dbb48']);
  for (const s of [-1, 1]) { B(g, s * .36, .5, 0, .5, 1, .56, '#4b3524'); B(g, s * 1.1, 2.9, 0, .68, .34, .26, sk, { rz: s * .3 }); B(g, s * .38, 2.95, -.72, .3, .3, .06, '#ffe45c'); B(g, s * .38, 2.92, -.76, .14, .16, .06, '#22202a'); B(g, s * .95, 1.6, -.4, .38, .38, 1.1, sk, { rx: .3 }); }
  B(g, 0, 1.55, 0, 1.5, 1.2, 1.05, '#7a4f2c'); B(g, 0, 2.75, 0, 1.6, 1.25, 1.35, sk); B(g, 0, 2.62, -.75, .3, .3, .3, '#5b9030');
  g.position.set(x, y, z); g.rotation.y = ry; scene.add(g); return g;
}

// ---------------------------------------------------------------- the camera and the light
const cam = new THREE.PerspectiveCamera(30, W / H, .5, 900);
function light(x, y, z, r) {
  sun.target.position.set(x, y, z); sun.position.set(x + 14, y + 44, z - 36); // from the front
  Object.assign(sun.shadow.camera, { left: -r, right: r, top: r, bottom: -r, near: 1, far: 160 }); sun.shadow.camera.updateProjectionMatrix();
}
const look = (p, t, fov) => { cam.position.set(...p); cam.lookAt(...t); if (fov) cam.fov = fov; cam.updateProjectionMatrix(); };
const TALL = t => Math.max(...t.parts.map(p => p.cf[1] + p.s[1] / 2));

let step = null; // film: step(second)
const t0 = byId[ids[0]];
ground();
if (['one', 'front', 'back', 'side'].includes(VIEW)) {
  turret(t0, 0, 0, 0); const h = TALL(t0), r = Math.max(h, 5 * t0.scale) * 2.35;
  const a = { one: .62, front: 0, back: Math.PI - .6, side: Math.PI / 2 }[VIEW];
  look([Math.sin(a) * r, h * .5 + r * .3, -Math.cos(a) * r], [0, h * .5, 0]); light(0, 0, 0, 12);
} else if (VIEW === 'wall') {
  const s = t0.scale, y = 8; castle(-15, 15, 15, 2 * s, 6, { crown: true });
  turret(t0, 0, y, 0, 0, { bracket: true }); hero(-6 * s, 0, -5, .5);
  look([13 * s, 11, -24 * s], [0, y + 1.6 * s, 0]); light(0, y, 0, 22);
} else if (VIEW === 'phone') {
  // what a player sees on a phone: behind their character, 70 degrees, the turret on a wall top about 45 studs away
  const W2 = 1.5 * Math.ceil(Math.max(30, 7.5 * ids.length + 3) / 1.5); castle(-W2, W2, 12, 4, 7.5, { crown: true, gap: [0, 4 + 9 * (ids.length - 1)] });
  ids.forEach((id, i) => turret(byId[id], ((ids.length - 1) / 2 - i) * 15, 12, 7.5));
  hero(0, 0, -30, Math.PI); for (let i = 0; i < 7; i++) goblin(rr(-22, 22), rr(-16, -4), Math.PI);
  look([4, 9, -43], [0, 9.5, 4], 50); light(0, 6, -6, 46);
} else if (VIEW === 'line') {
  // side by side at their real sizes, a player at the left
  const gap = 3.2; let x = 0; const at = [];
  for (const id of ids) { const t = byId[id], w = 4.6 * t.scale; at.push([t, x + w / 2]); x += w + gap; }
  hero(3.4, 0, -.5, -.35); for (const [t, tx] of at) turret(t, -tx, 0, 0, .38); // (we look along +Z: +X is on the left)
  const mid = -(x - gap - 5) / 2 - 1.2, h = Math.max(...at.map(a => TALL(a[0]))), d = Math.max((x + 7) / (2 * Math.tan(cam.fov * Math.PI / 360) * W / H), h / (2 * Math.tan(cam.fov * Math.PI / 360))) * 1.02;
  look([mid - d * .12, h * .5 + d * .2, -d], [mid, h * .44, 0]); light(mid, 0, 0, Math.max(16, x * .7));
} else if (VIEW === 'sheet') {
  // a contact sheet: every turret on its own plot, all scaled to the same size on the picture
  const n = Math.ceil(Math.sqrt(ids.length * W / H)), rows = Math.ceil(ids.length / n);
  ids.forEach((id, i) => { const t = byId[id], g = turret(t, (i % n - (n - 1) / 2) * 11, 0, (rows - 1 - Math.floor(i / n)) * 13, -.45); g.scale.setScalar(5.6 / Math.max(TALL(t), 5)); });
  cam.fov = 14; const wide = n * 11, d = wide / 2 / Math.tan(cam.fov * Math.PI / 360) / (W / H) * 1.02;
  look([0, d * .5, -d * .88 + rows * 6], [0, 2, (rows - 1) * 6.5], 14); scene.fog = null; light(0, 0, rows * 6, wide * .7);
} else if (VIEW === 'film') {
  // film.luau's frames: every moving part's place at every frame, and the scene it asks for
  const f = data.film, S = f.scene;
  const broken = S.boxes && blocks(S.boxes);
  let wallIs = null; if (S.wall) { castle(...S.wall); wallIs = scene.children.at(-1); } if (S.back) castle(...S.back); if (S.hero) hero(...S.hero);
  const meshes = f.parts.map(p => addPart(scene, p)), I = new THREE.Matrix4(), fx = new THREE.Group(); scene.add(fx);
  const soft = (c, t, o = {}) => new THREE.MeshBasicMaterial({ color: '#' + c, transparent: true, opacity: 1 - t, depthWrite: false, side: THREE.DoubleSide, ...o });
  if (f.frames[0].gui) await import('./hud.js');
  const fly = c => { cam.matrixAutoUpdate = false; cam.matrix.copy(M4(c.cf)); cam.matrix.decompose(cam.position, cam.quaternion, cam.scale); cam.updateMatrixWorld(true); cam.fov = c.fov; cam.updateProjectionMatrix(); };
  step = i => {
    const fr = f.frames[i]; if (fr.cam) fly(fr.cam); if (fr.gui) window.hud(fr.gui, f.touch);
    if (wallIs && fr.cam) Object.assign(wallIs.material, { transparent: fr.see > 0, opacity: 1 - fr.see, depthWrite: !(fr.see > 0) }); // (ManningController: the building under you turns see-through)
    meshes.forEach(m => { m.visible = false; }); fx.clear();
    if (fr.shares) broken(fr.shares);
    for (const [x, y, z, r, ri, c, t, top] of Object.values(fr.rings)) { const m = new THREE.Mesh(new THREE.RingGeometry(ri, r, 56), soft(c, t)); if (top) { m.material = m.material.clone(); m.material.depthTest = false; m.renderOrder = 9; } m.rotation.x = -Math.PI / 2; m.position.set(x, y, z); fx.add(m); }
    for (const [x, y, z, r, c, t] of Object.values(fr.puffs)) { const m = new THREE.Mesh(ball, soft(c, Math.min(t + .25, 1))); m.scale.setScalar(r); m.position.set(x, y, z); fx.add(m); }
    for (const [a, b, w0, w1, c, t0, t1] of Object.values(fr.beams)) { // a flat band turned to the camera, wide at its far end
      const A = new THREE.Vector3(...a), Z = new THREE.Vector3(...b), side = Z.clone().sub(A).cross(cam.position.clone().sub(A)).normalize(), q = [], col = [], C = new THREE.Color('#' + c);
      for (const [p, w, t] of [[A, w0, t0], [Z, w1, t1]]) for (const s of [-1, 1]) { const v = p.clone().addScaledVector(side, s * w / 2); q.push(v.x, v.y, v.z); col.push(C.r, C.g, C.b, 1 - t); }
      const g = new THREE.BufferGeometry(); g.setAttribute('position', new THREE.Float32BufferAttribute(q, 3)); g.setAttribute('color', new THREE.Float32BufferAttribute(col, 4)); g.setIndex([0, 1, 2, 1, 3, 2]); g.computeVertexNormals();
      fx.add(new THREE.Mesh(g, new THREE.MeshBasicMaterial({ vertexColors: true, transparent: true, depthWrite: false, side: THREE.DoubleSide, blending: THREE.AdditiveBlending })));
    }
    for (const [n, cf, s, c, t] of fr.parts) { // part number, place, size, colour, transparency
      const m = meshes[n], p = f.parts[n]; m.visible = t < .99;
      m.matrix.copy(M4(cf)).multiply(I.makeScale(s[0], s[1], s[2]));
      m.material = material({ ...p, c, t: Math.round(t * 20) / 20 }); // (always: one that had another colour goes back to its first one)
    }
  };
  if (!f.frames[0].cam) look(S.cam, S.at, S.fov || 40); light(...(S.light || [0, 4, -10, 34]));
  if (S.night) { // (about the light of the Grasslands' night)
    scene.background = new THREE.Color('#16204a'); scene.fog.color.set(0x24305e); sun.color.set(0xa9bcff); sun.intensity = 1.1;
    scene.traverse(o => { if (o.isHemisphereLight) { o.color.set(0x8fa4ff); o.groundColor.set(0x31406a); o.intensity = 2; } });
  }
}

const composer = new EffectComposer(renderer); composer.addPass(new RenderPass(scene, cam));
const ao = new GTAOPass(scene, cam, W, H); ao.updateGtaoMaterial({ radius: 1.1, distanceExponent: 1.4, thickness: 1.2, scale: 1.1 }); composer.addPass(ao);
composer.addPass(new UnrealBloomPass(new THREE.Vector2(W, H), .16, .4, 1)); composer.addPass(new OutputPass()); composer.addPass(new SMAAPass(W, H));
window.draw = i => { if (step) step(i); composer.render(); };
// what TurretFx.Lens does to the whole picture (about as Roblox's ColorCorrection and two bars would)
window.lens = (canvas, i) => {
  const o = data.film && data.film.frames[i] && data.film.frames[i].lens; if (!o) return canvas;
  const c = document.createElement('canvas'), x = c.getContext('2d'); c.width = canvas.width; c.height = canvas.height;
  x.drawImage(canvas, 0, 0); const im = x.getImageData(0, 0, c.width, c.height), a = im.data, m = (1 + o.contrast * o.k), q = 127.5 - (127.5 + 255 * o.dark * o.k) * m, g = o.grey * o.k;
  for (let j = 0; j < a.length; j += 4) { // (Brightness is added, then Contrast about the middle, then Saturation)
    const R = Math.min(Math.max(a[j] * m + q, 0), 255), G = Math.min(Math.max(a[j + 1] * m + q, 0), 255), B = Math.min(Math.max(a[j + 2] * m + q, 0), 255), l = (R * .3 + G * .59 + B * .11) * g;
    a[j] = R * (1 - g) + l; a[j + 1] = G * (1 - g) + l; a[j + 2] = B * (1 - g) + l;
  }
  x.putImageData(im, 0, 0);
  x.globalCompositeOperation = 'multiply'; x.globalAlpha = o.k; x.fillStyle = '#' + o.tint; x.fillRect(0, 0, c.width, c.height);
  x.globalCompositeOperation = 'source-over'; x.globalAlpha = 1; x.fillStyle = '#0c0b10'; const h = o.bars * o.k * c.height; x.fillRect(0, 0, c.width, h); x.fillRect(0, c.height - h, c.width, h);
  if (o.run != null) { // (the bars as a strip of film: TurretFx.Lens HOLES, PITCH)
    x.fillStyle = '#e8dec8'; const P = 1.2 / 18, r = ((o.run % 1) + 1) % 1;
    for (let n = 0; n < 18; n++) for (const y of [h / 2, c.height - h / 2]) { x.beginPath(); x.roundRect(((n + .5 + r - 1) * P - .225 * P) * c.width, y - h * .21, .45 * P * c.width, h * .42, 5); x.fill(); }
  }
  if (o.tag) { // (TurretFx.Lens buildTag: a bone on a chain, in pixels of a 1280 x 720 screen)
    const T = o.tag, f = Math.min(Math.max(Math.min(c.height / 720, c.width / 1100), .5), 1.4), box = (x0, y0, w, h, r, col) => { x.fillStyle = '#' + col; x.beginPath(); x.roundRect(x0 - w / 2, y0 - h / 2, w, h, r); x.fill(); };
    x.save(); x.translate(T.x * c.width, T.y * T.down * c.height - T.links * 34 * f - (1 - T.down) * T.h * f); x.rotate(T.turn * Math.PI / 180); x.scale(f, f);
    for (let i = -3; i <= T.links; i++) { const y = (i - .5) * 34 - T.h * .35; if (i & 1) { x.strokeStyle = '#' + T.chain; x.lineWidth = 7; x.beginPath(); x.roundRect(-14.5, y - 23.5, 29, 47, 14); x.stroke(); } else { box(0, y, 14, 46, 7, T.edge); box(0, y, 8, 40, 4, T.chain); } }
    const y = T.links * 34;
    for (const [col, e] of [[T.edge, 12], [T.bone, 0]]) { box(0, y, T.w * .8, T.h * .62 + e, 8, col); for (const sx of [-1, 1]) for (const sy of [-1, 1]) box(sx * T.w * .41, y + sy * T.h * .24, T.h * .52 + e, T.h * .52 + e, 99, col); }
    const text = (s, y0, w, h, col) => { let n = h; x.font = `900 ${n}px Montserrat, Arial Black, Arial`; const m = x.measureText(s).width; if (m > w) { n *= w / m; x.font = `900 ${n}px Montserrat, Arial Black, Arial`; } x.textAlign = 'center'; x.textBaseline = 'middle'; x.fillStyle = '#' + col; x.fillText(s, 0, y0); };
    text(T.name, y - T.h * .09, T.w * .82, T.h * .32, T.ink); text(T.sub, y + T.h * .18, T.w * .7, T.h * .18, T.subc);
    x.restore();
  }
  return c;
};
window.draw(0); window.done = true;
