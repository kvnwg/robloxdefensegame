// furniture_render.js: pictures of castle furniture (furniture_export.luau's JSON) with three.js in headless Chromium, lit
// plainly (sky light, sun, sun shadows; one soft lamp inside a room, as in the game) so it doesn't look better than the
// game will. three and playwright stay out of the repo: `npm i three@0.169` in a scratch folder, then
//   NODE_PATH=$(npm root -g) node tools/castle/furniture_render.js <scratch> pieces.json pieces out.jpg [columns] [cell px]
//   ... rooms.json rooms out.jpg [columns] [cell px]      rooms cut open, from above at an angle
//   ... rooms.json inside out.jpg [columns] [cell px]     from the eyes of a player who stands in the door
const { chromium } = require('playwright'), http = require('http'), fs = require('fs'), path = require('path');
const [root, json, mode, out, cols = 10, cell = 220] = process.argv.slice(2);
const page = `<!doctype html><meta charset=utf8><style>body{margin:0;background:#efe9dc;font:600 15px 'DejaVu Sans',sans-serif;color:#2b2533}#l{position:absolute;inset:0}#l div{position:absolute;text-align:center;white-space:nowrap}canvas{display:block}</style><div id=l></div><script type=importmap>{"imports":{"three":"/node_modules/three/build/three.module.js"}}</script><script type=module>
import * as T from 'three';
const S = window.S, L = S.list, cols = S.cols, CW = S.cw, CH = S.ch, rows = Math.ceil(L.length / cols), W = cols * CW, H = rows * CH;
const r = new T.WebGLRenderer({ antialias: true, preserveDrawingBuffer: true }); r.setSize(W, H); r.shadowMap.enabled = true; r.shadowMap.type = T.PCFSoftShadowMap; r.toneMapping = T.LinearToneMapping; r.toneMappingExposure = .82; r.setScissorTest(true); r.autoClear = true; document.body.appendChild(r.domElement);
const unit = new T.BoxGeometry(1, 1, 1), q = new T.Quaternion();
const add = (scene, list) => { for (const neon of [false, true]) { const B = list.filter(b => !!b[7] === neon); if (!B.length) continue;
  const m = new T.InstancedMesh(unit, neon ? new T.MeshBasicMaterial({ toneMapped: false }) : new T.MeshStandardMaterial({ roughness: .9 }), B.length), M = new T.Matrix4();
  B.forEach((b, i) => { m.setMatrixAt(i, M.compose(new T.Vector3(b[0], b[1], b[2]), q, new T.Vector3(b[3], b[4], b[5]))); m.setColorAt(i, new T.Color(b[6])); }); m.castShadow = !neon; m.receiveShadow = !neon; m.frustumCulled = false; scene.add(m); } };
const man = (scene, x, y, z, turn) => { const g = new T.Group(), B = (px, py, pz, w, h, d, c) => { const m = new T.Mesh(unit, new T.MeshStandardMaterial({ color: c, roughness: .8 })); m.position.set(px, py, pz); m.scale.set(w, h, d); m.castShadow = m.receiveShadow = true; g.add(m); }; B(-.5, 1, 0, .95, 2, 1, '#2b3a55'); B(.5, 1, 0, .95, 2, 1, '#2b3a55'); B(0, 3, 0, 2, 2, 1, '#ff8a1f'); B(-1.5, 3, 0, .95, 2, 1, '#f2c095'); B(1.5, 3, 0, .95, 2, 1, '#f2c095'); B(0, 4.6, 0, 1.2, 1.2, 1.2, '#f2c095'); B(0, 5.1, 0, 1.3, .4, 1.3, '#5a3a22'); g.position.set(x, y, z); g.rotation.y = turn || 0; scene.add(g); };
const lit = (scene, reach, sunAt, power) => { scene.add(new T.HemisphereLight(0xe6efff, 0xa89878, power ? power[0] : 1.75)); const sun = new T.DirectionalLight(0xffedcf, power ? power[1] : 2.5); sun.position.set(...sunAt); sun.castShadow = true; sun.shadow.mapSize.set(1024, 1024); Object.assign(sun.shadow.camera, { left: -reach, right: reach, top: reach, bottom: -reach, near: 1, far: 120 }); sun.shadow.bias = -.0006; sun.shadow.normalBias = .03; scene.add(sun); };
const label = (i, html, y) => { const d = document.createElement('div'); d.innerHTML = html; d.style.left = (i % cols) * CW + 'px'; d.style.width = CW + 'px'; d.style.top = Math.floor(i / cols) * CH + y + 'px'; document.getElementById('l').appendChild(d); };
L.forEach((it, i) => {
  const scene = new T.Scene(); let cam;
  if (S.mode === 'pieces') {
    scene.background = new T.Color('#efe9dc');
    const [w, h, d] = it.size, z = S.zoom || 1; add(scene, it.boxes);
    const slab = (x, y, zz, a, b, c, col) => add(scene, [[x, y, zz, a, b, c, col, false]]);
    let cy = h / 2;
    if (it.mount === 'Floor') slab(0, -.25, 0, w + 1.6, .5, d + 1.6, '#cdb68f'); else if (it.mount === 'Wall') { slab(0, 0, .25, w + 1.2, h + 1.2, .5, '#d9cdb6'); cy = 0; } else { slab(0, .25, 0, w + 1, .5, d + 1, '#d9cdb6'); cy = -h / 2; }
    lit(scene, 8, [9, 16, -12]);
    const need = Math.max(h + 1.6, (w + d * .5 + .6) * CH / CW, 4.2), half = need / 2 * 1.06;
    cam = new T.OrthographicCamera(-half * CW / CH, half * CW / CH, half, -half, .1, 100);
    const up = it.mount === 'Ceiling' ? -.12 : it.flat ? 1.5 : .5; const dir = new T.Vector3(it.mount === 'Wall' ? .42 : .62, up, -1).normalize(); cam.position.set(0, cy, 0).addScaledVector(dir, 40); cam.lookAt(0, cy, 0); cam.position.y -= half * .06; 
    label(i, it.id, CH - 22);
  } else {
    const hz = it.size[2] / 2, hx = it.size[0] / 2;
    if (S.mode === 'rooms') {
      scene.background = new T.Color('#dfe8ea');
      // the front and the right-hand wall cut down to a kerb, the rest whole
      const shell = it.shell.flatMap(b => { const t = b[8]; if (t === 'wall1' || t === 'wall2') { const y0 = b[1] - b[4] / 2; const top = Math.min(b[1] + b[4] / 2, -4.1); return top > y0 && !b[7] ? [[b[0], (y0 + top) / 2, b[2], b[3], top - y0, b[5], b[6], false]] : []; } return [b.slice(0, 8)]; });
      add(scene, shell); add(scene, it.items.filter(p => !(p.mount === 'Wall' && p.side < 3)).flatMap(p => p.boxes)); // (what hangs on the cut walls goes with them)
      man(scene, -.2, -4.5, -hz + .2, .25);
      lit(scene, 13, [14, 22, -20]);
      const a = CW / CH, half = 7.6 * Math.max(hx, hz) / 6; cam = new T.OrthographicCamera(-half * a, half * a, half, -half, .1, 200);
      cam.position.set(26, 25, -34); cam.lookAt(0, -.6, 0);
      label(i, it.theme + ' <span style="font-weight:400">' + it.style + ', ' + it.tier + '</span>', 8);
    } else {
      scene.background = new T.Color('#a9d3f0');
      add(scene, it.shell.map(b => b.slice(0, 8))); add(scene, [[0, 4.1, 0, hx * 2, .7, hz * 2, '#a87b4c', false]]); for (let k = -1; k <= 1; k++) add(scene, [[0, 3.6, k * 3, hx * 2 - 3, .35, .5, '#6b4226', false]].slice(0, 0));
      add(scene, it.items.flatMap(p => p.boxes));
      scene.add(new T.HemisphereLight(0xfff4e2, 0xb89a74, 1.9)); const p = new T.PointLight(0xffe0b0, 17, 30, 1.2); p.position.set(.9, -.2, -2.6); p.castShadow = true; p.shadow.mapSize.set(1024, 1024); p.shadow.bias = -.004; p.shadow.normalBias = .05; scene.add(p);
      cam = new T.PerspectiveCamera(70, CW / CH, .1, 100); cam.position.set(0, .2, -hz - .3); cam.lookAt(0, -1.1, hz);
      label(i, '<span style="background:#2b2533;color:#fff;padding:3px 10px;border-radius:6px">' + it.theme + ', ' + it.style + ', ' + it.tier + '</span>', 12);
    }
  }
  const x = (i % cols) * CW, y = H - (Math.floor(i / cols) + 1) * CH; r.setViewport(x, y, CW, CH); r.setScissor(x, y, CW, CH); r.render(scene, cam);
});
window.done = [W, H];
</script>`;
const srv = http.createServer((q, s) => { const f = path.join(root, decodeURIComponent(q.url.split('?')[0])); if (q.url === '/') { s.writeHead(200, { 'content-type': 'text/html' }); return s.end(page); } if (!fs.existsSync(f)) { s.writeHead(404); return s.end(); } s.writeHead(200, { 'content-type': 'text/javascript' }); fs.createReadStream(f).pipe(s); }).listen(0, async () => {
  const list = JSON.parse(fs.readFileSync(json)), cw = +cell, ch = Math.round(mode === 'pieces' ? cw * 1.08 : mode === 'rooms' ? cw * .9 : cw * .62), rows = Math.ceil(list.length / cols);
  const b = await chromium.launch({ args: ['--use-gl=angle', '--use-angle=swiftshader', '--enable-unsafe-swiftshader', '--ignore-gpu-blocklist'] });
  const p = await b.newPage({ viewport: { width: cols * cw, height: rows * ch } }); p.on('pageerror', e => console.log('PAGE', e.message)); p.on('console', m => m.type() === 'error' && console.log(m.text()));
  await p.addInitScript(s => { window.S = s; }, { list, mode, cols: +cols, cw, ch });
  await p.goto(`http://localhost:${srv.address().port}/`); await p.waitForFunction('window.done', null, { timeout: 240000 });
  await p.screenshot({ path: out, type: out.endsWith('png') ? 'png' : 'jpeg', ...(out.endsWith('png') ? {} : { quality: 90 }) }); console.log(out, await p.evaluate('window.done')); await b.close(); srv.close(); });
