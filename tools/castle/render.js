// render.js: pictures of castle parts (export.luau's JSON) with three.js in headless Chromium, lit plainly (sun, sky
// light, sun shadows, nothing else) so it doesn't look better than the game will. three and playwright stay out of the
// repo: `npm i three@0.169` in a scratch folder, then
//   NODE_PATH=$(npm root -g) node tools/castle/render.js <scratch folder> <castle.json> "scene|out.jpg|w|h|cam|target|fov|men|night|lamp" ...
// a box = x, y, z, size, colour, glows, its turn (and its tilts)
// men = "x,z,y;..." figures as big as a player; night = 1: moonlight, only what glows is bright; lamp = "x,y,z": the soft light in the
// room the player stands in (Data.CastleParts.Decor.Light)
const { chromium } = require('playwright'), http = require('http'), fs = require('fs'), path = require('path');
const [root, json, ...shots] = process.argv.slice(2);
const page = `<!doctype html><meta charset=utf8><style>body{margin:0;overflow:hidden}</style><script type=importmap>{"imports":{"three":"/node_modules/three/build/three.module.js"}}</script><script type=module>
import * as T from 'three';
const S = window.S, W = S.w, H = S.h, scene = new T.Scene(); scene.background = new T.Color('#a9d3f0'); scene.fog = new T.Fog('#c4e0f2', 120, 420);
scene.add(new T.HemisphereLight(0xdcebff, 0x8d9a62, 1.7));
const sun = new T.DirectionalLight(0xffedcf, 2.6); sun.position.set(-60, 90, -75); sun.castShadow = true; sun.shadow.mapSize.set(4096, 4096);
Object.assign(sun.shadow.camera, { left: -80, right: 80, top: 80, bottom: -80, near: 1, far: 300 }); sun.shadow.bias = -.0004; sun.shadow.normalBias = .03; scene.add(sun);
if (S.night) { scene.background.set('#16203c'); scene.fog.color.set('#1b2746'); scene.children[0].intensity = .55; scene.children[0].color.set('#7f97d8'); scene.children[0].groundColor.set('#2a3145'); sun.color.set('#a9bdf0'); sun.intensity = .95; }
const g = new T.Mesh(new T.PlaneGeometry(900, 900), new T.MeshStandardMaterial({ color: '#79b356', roughness: 1 })); g.rotation.x = -Math.PI / 2; g.receiveShadow = true; scene.add(g);
const unit = new T.BoxGeometry(1, 1, 1), UP = new T.Vector3(0, 1, 0);
for (const neon of [false, true]) { const L = S.boxes.filter(b => b[7] === neon); if (!L.length) continue;
  const m = new T.InstancedMesh(unit, neon ? new T.MeshBasicMaterial({ toneMapped: false }) : new T.MeshStandardMaterial({ roughness: .9 }), L.length), M = new T.Matrix4(), q = new T.Quaternion();
  L.forEach((b, i) => { m.setMatrixAt(i, M.compose(new T.Vector3(b[0], b[1], b[2]), b[9] || b[10] ? q.setFromEuler(new T.Euler(b[9], b[8], b[10], 'YXZ')) : b[8] ? q.setFromAxisAngle(UP, b[8]) : q.identity(), new T.Vector3(b[3], b[4], b[5]))); m.setColorAt(i, new T.Color(b[6])); }); m.castShadow = !neon; m.receiveShadow = !neon; m.frustumCulled = false; scene.add(m); }
const man = (x, z, y = 0) => { const B = (px, py, pz, w, h, d, c) => { const m = new T.Mesh(unit, new T.MeshStandardMaterial({ color: c, roughness: .8 })); m.position.set(x + px, y + py, z + pz); m.scale.set(w, h, d); m.castShadow = m.receiveShadow = true; scene.add(m); }; B(-.5, 1, 0, .95, 2, 1, '#2b3a55'); B(.5, 1, 0, .95, 2, 1, '#2b3a55'); B(0, 3, 0, 2, 2, 1, '#ff8a1f'); B(-1.5, 3, 0, .95, 2, 1, '#f2c095'); B(1.5, 3, 0, .95, 2, 1, '#f2c095'); B(0, 4.6, 0, 1.2, 1.2, 1.2, '#f2c095'); };
for (const p of S.men || []) man(...p);
if (S.lamp) { const p = new T.PointLight(0xffe0b0, S.night ? 22 : 17, 45, 1.2); p.position.set(...S.lamp); p.castShadow = true; p.shadow.mapSize.set(1024, 1024); p.shadow.bias = -.004; p.shadow.normalBias = .05; scene.add(p); }
const cam = new T.PerspectiveCamera(S.fov, W / H, .1, 900); cam.position.set(...S.cam); cam.lookAt(...S.at);
const r = new T.WebGLRenderer({ antialias: true, preserveDrawingBuffer: true }); r.setSize(W, H); r.shadowMap.enabled = true; r.shadowMap.type = T.PCFSoftShadowMap; r.toneMapping = T.NoToneMapping; document.body.appendChild(r.domElement);
r.toneMapping = T.LinearToneMapping; r.toneMappingExposure = .82; r.render(scene, cam); window.done = true;
</script>`;
const srv = http.createServer((q, s) => { const f = path.join(root, decodeURIComponent(q.url.split('?')[0])); if (q.url === '/') { s.writeHead(200, { 'content-type': 'text/html' }); return s.end(page); } if (!fs.existsSync(f)) { s.writeHead(404); return s.end(); } s.writeHead(200, { 'content-type': 'text/javascript' }); fs.createReadStream(f).pipe(s); }).listen(0, async () => {
  const data = JSON.parse(fs.readFileSync(json)), b = await chromium.launch({ args: ['--use-gl=angle', '--use-angle=swiftshader', '--enable-unsafe-swiftshader', '--ignore-gpu-blocklist'] });
  for (const a of shots) { const [name, out, w, h, cam, at, fov, men, night, lamp] = a.split('|'); const v = t => t.split(',').map(Number);
    const p = await b.newPage({ viewport: { width: +w, height: +h } }); p.on('pageerror', e => console.log('PAGE', e.message));
    await p.addInitScript(s => { window.S = s; }, { boxes: data[name], w: +w, h: +h, cam: v(cam), at: v(at), fov: +fov, men: men ? men.split(';').map(v) : [], night: night === '1', lamp: lamp ? v(lamp) : null });
    await p.goto(`http://localhost:${srv.address().port}/`); await p.waitForFunction('window.done', null, { timeout: 90000 });
    await p.screenshot({ path: out, type: out.endsWith('png') ? 'png' : 'jpeg', ...(out.endsWith('png') ? {} : { quality: 92 }) }); await p.close(); console.log(out); }
  await b.close(); srv.close(); });
