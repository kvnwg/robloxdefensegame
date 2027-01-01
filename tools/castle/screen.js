// screen.js: pictures of the castle's build screen: what client.luau's Shot() says is there (the real CastleGhost's parts, Highlights and
// frames, the real buttons), drawn with three.js and tools/turrets/hud.js in headless Chromium. Highlights: an outline and a tint
// where they aren't hidden. three stays out of the repo:
//   NODE_PATH=$(npm root -g) FONTS=<folder with Montserrat's woff2> node tools/castle/screen.js <folder with node_modules/three> <shots.json> <out folder>
// shots.json = { name: Shot(), ... } from screen_shots.luau; one <name>.jpg each.
const { chromium } = require('playwright'), http = require('http'), fs = require('fs'), path = require('path');
const [root, json, outDir, ...only] = process.argv.slice(2);
const page = `<!doctype html><meta charset=utf8><style>body{margin:0;overflow:hidden;background:#000}canvas{display:block}</style><script type=importmap>{"imports":{"three":"/node_modules/three/build/three.module.js"}}</script><script type=module>
import * as T from 'three';
const S = window.S, W = S.cam.w, H = S.cam.h; for (const k of ['boxes', 'frames', 'lights', 'views', 'gui', 'men']) S[k] = Object.values(S[k] || {}); // (Lua writes an empty list as {})
const mat = m => new T.Matrix4().set(m[3], m[6], m[9], m[0], m[4], m[7], m[10], m[1], m[5], m[8], m[11], m[2], 0, 0, 0, 1);
const unit = new T.BoxGeometry(1, 1, 1);
const wedge = (() => { const g = new T.BufferGeometry(), A = [-.5,-.5,-.5], B = [.5,-.5,-.5], C = [.5,-.5,.5], D = [-.5,-.5,.5], E = [.5,.5,.5], F = [-.5,.5,.5];
  g.setAttribute('position', new T.Float32BufferAttribute([A,B,C,A,C,D, D,C,E,D,E,F, A,F,E,A,E,B, A,D,F, B,E,C].flat(), 3)); g.computeVertexNormals(); return g; })();
const tube = new T.CylinderGeometry(.5, .5, 1, 24).rotateZ(Math.PI / 2), ball = new T.SphereGeometry(.5, 20, 14); // (Roblox's cylinders lie along X)
const mesh = (b, material) => { const m = new T.Mesh({ w: wedge, c: tube, s: ball }[b.k] || unit, material); m.matrixAutoUpdate = false; m.matrix.copy(mat(b.m)).multiply(new T.Matrix4().makeScale(...b.s)); return m; };
// night: as dark as the game's (Worlds: Ambient 60, 74, 130; a blue moon)
const sky = night => { const s = new T.Scene(); s.background = new T.Color(night ? '#1b2747' : '#a9d3f0'); s.fog = new T.Fog(night ? '#22305a' : '#c4e0f2', 220, 700); s.add(night ? new T.HemisphereLight(0x6f86d6, 0x2c3566, .85) : new T.HemisphereLight(0xdcebff, 0x8d9a62, 1.7));
  const sun = night ? new T.DirectionalLight(0xa9c0ff, .9) : new T.DirectionalLight(0xffedcf, 2.6); sun.position.set(-60, 90, -75); sun.castShadow = true; sun.shadow.mapSize.set(4096, 4096); Object.assign(sun.shadow.camera, { left: -80, right: 80, top: 80, bottom: -80, near: 1, far: 300 }); sun.shadow.bias = -.0004; sun.shadow.normalBias = .03; s.add(sun); return s; };
const camera = (c, w, h) => { const k = new T.PerspectiveCamera(c.fov, w / h, .5, 1500); k.matrixAutoUpdate = false; k.matrix.copy(mat(c.m)); k.matrixWorld.copy(k.matrix); k.matrixWorldInverse.copy(k.matrix).invert(); k.matrixWorldAutoUpdate = false; return k; };
const r = new T.WebGLRenderer({ antialias: true, preserveDrawingBuffer: true }); r.shadowMap.enabled = true; r.shadowMap.type = T.PCFSoftShadowMap; r.toneMapping = T.LinearToneMapping; r.toneMappingExposure = .82; r.setPixelRatio(window.devicePixelRatio);
// the shelf's pictures
window.views = (S.views || []).map(v => { const vw = Math.round((v.w || 150) * 2), vh = Math.round((v.h || 150) * 2); r.setSize(vw, vh, false); const s = sky(); s.background = null; s.fog = null; r.setClearColor(0, 0); for (const b of v.boxes) s.add(mesh(b, new T.MeshStandardMaterial({ color: b.c, roughness: .9 }))); r.render(s, camera(v, vw, vh)); return r.domElement.toDataURL(); });
r.setSize(W, H); document.body.appendChild(r.domElement);
const cam = camera(S.cam, W, H), world = sky(S.night), solid = [], groups = S.lights.map(() => []);
const g = new T.Mesh(new T.PlaneGeometry(2400, 2400), new T.MeshStandardMaterial({ color: '#79b356', roughness: 1 })); g.rotation.x = -Math.PI / 2; g.receiveShadow = true; world.add(g);
for (const b of S.boxes) { const m = mesh(b, new T.MeshStandardMaterial({ color: b.c, roughness: .9, transparent: b.t > 0, depthWrite: b.t <= .5, opacity: 1 - b.t })); m.castShadow = m.receiveShadow = b.t < .5; world.add(m); (b.g ? groups[b.g - 1] : solid).push(b); }
// the box a small man would stand in, for the size
for (const p of S.men || []) for (const [x, y, z, w, h, d, c] of [[-.5, 1, 0, .95, 2, 1, '#2b3a55'], [.5, 1, 0, .95, 2, 1, '#2b3a55'], [0, 3, 0, 2, 2, 1, '#ff8a1f'], [-1.5, 3, 0, .95, 2, 1, '#f2c095'], [1.5, 3, 0, .95, 2, 1, '#f2c095'], [0, 4.6, 0, 1.2, 1.2, 1.2, '#f2c095']]) { const m = mesh({ m: [p[0] + x, p[1] + y, p[2] + z, 1, 0, 0, 0, 1, 0, 0, 0, 1], s: [w, h, d] }, new T.MeshStandardMaterial({ color: c })); m.castShadow = true; world.add(m); }
r.render(world, cam); r.autoClear = false;
// Highlights: where the group shows, white; its edge becomes the outline
const px = r.getPixelRatio();
S.lights.forEach((L, i) => { if (!groups[i].length) return; const t = new T.WebGLRenderTarget(W * px, H * px, { samples: 4 }), s = new T.Scene(); s.background = new T.Color(0);
  s.add(mesh({ m: [0, -.5, 0, 1, 0, 0, 0, 1, 0, 0, 0, 1], s: [2400, 1, 2400] }, new T.MeshBasicMaterial({ color: 0 })));
  groups.forEach((G, k) => { for (const b of G) s.add(mesh(b, new T.MeshBasicMaterial({ color: k === i ? 0xffffff : 0, toneMapped: false }))); }); for (const b of solid) if (b.t < .5) s.add(mesh(b, new T.MeshBasicMaterial({ color: 0 })));
  r.setRenderTarget(t); r.clear(); r.render(s, cam); r.setRenderTarget(null);
  const q = new T.Mesh(new T.PlaneGeometry(2, 2), new T.ShaderMaterial({ transparent: true, depthTest: false, uniforms: { m: { value: t.texture }, l: { value: new T.Color(L.c).convertLinearToSRGB() }, f: { value: new T.Color(L.f).convertLinearToSRGB() }, a: { value: 1 - L.t }, d: { value: new T.Vector2(1 / W, 1 / H) } },
    vertexShader: 'varying vec2 u; void main(){u=uv;gl_Position=vec4(position.xy,0.,1.);}', fragmentShader: 'uniform sampler2D m;uniform vec3 l,f;uniform float a;uniform vec2 d;varying vec2 u;void main(){float c=texture2D(m,u).r,e=0.;for(int i=0;i<16;i++){float t=float(i)*.3927;e=max(e,texture2D(m,u+vec2(cos(t),sin(t))*d*2.2).r);}float o=max(e-c,0.);gl_FragColor=vec4(mix(f,l,o),max(o,c*a));}' }));
  r.render(new T.Scene().add(q), new T.Camera()); });
// what lies over everything
const top = new T.Scene(); for (const f of [...S.frames].sort((a, b) => a.z - b.z)) top.add(mesh(f, new T.MeshBasicMaterial({ color: f.c, toneMapped: false, transparent: true, opacity: 1 - f.t }))); r.clearDepth(); r.render(top, cam);
await import('/hud.js'); await document.fonts.ready;
const rest = (touch, root) => { const add = (css, t = '') => { const d = document.createElement('div'); d.style.cssText = 'position:absolute;display:flex;align-items:center;justify-content:center;color:#ffffffaa;font-size:12px;' + css; d.textContent = t; root.append(d); };
  add('left:' + (touch ? 160 : 170) + 'px;top:5px;width:' + (touch ? 224 : 264) + 'px;height:' + (touch ? 52 : 61) + 'px;background:#0c0c0e88;border-radius:10px', 'wave 25'); if (touch) add('left:70px;bottom:26px;width:110px;height:110px;border:3px solid #ffffff44;border-radius:50%'); };
if (S.gui) window.hud(S.gui, S.touch, rest); if (S.at) { const c = document.createElement('div'); c.style.cssText = 'position:fixed;left:' + S.at[0] + 'px;top:' + S.at[1] + 'px;' + (S.touch ? 'width:40px;height:40px;margin:-20px;border-radius:50%;background:#ffffff55' : ''); if (!S.touch) c.innerHTML = '<svg width=20 height=28 viewBox="0 0 20 28"><path d="M1 1v21l5-4 3 8 4-2-3-7h7z" fill="#fff" stroke="#000" stroke-width=1.6 /></svg>'; document.body.append(c); }
await new Promise(f => setTimeout(f, 80)); window.done = true;
</script>`;
const srv = http.createServer((q, s) => { const u = decodeURIComponent(q.url.split('?')[0]); if (u === '/') { s.writeHead(200, { 'content-type': 'text/html' }); return s.end(page); }
  const f = u.startsWith('/font/') ? path.join(process.env.FONTS || '.', path.basename(u)) : u === '/hud.js' ? path.join(__dirname, '../turrets/hud.js') : path.join(root, u);
  if (!fs.existsSync(f)) { s.writeHead(404); return s.end(); } s.writeHead(200, { 'content-type': 'text/javascript' }); fs.createReadStream(f).pipe(s); }).listen(0, async () => {
  const data = JSON.parse(fs.readFileSync(json)), b = await chromium.launch({ args: ['--use-gl=angle', '--use-angle=swiftshader', '--enable-unsafe-swiftshader', '--ignore-gpu-blocklist'] }); let bad = 0;
  for (const name of only.length ? only : Object.keys(data)) { const S = data[name], p = await b.newPage({ viewport: { width: S.cam.w, height: S.cam.h }, deviceScaleFactor: S.touch ? 2 : 1 }); p.on('pageerror', e => { bad++; console.log('PAGE', name, e.message); });
    await p.addInitScript(s => { window.S = s; }, S); await p.goto(`http://localhost:${srv.address().port}/`); await p.waitForFunction('window.done', null, { timeout: 90000 }).catch(() => { bad++; console.log('NOT DONE', name); });
    await p.screenshot({ path: path.join(outDir, name + '.jpg'), type: 'jpeg', quality: 92 }); await p.close(); console.log(name); }
  await b.close(); srv.close(); process.exit(bad ? 1 : 0); });
