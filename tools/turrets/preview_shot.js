// preview_shot.js: takes the pictures of preview.js with headless Chromium. From the repo root:
//   lune run tools/turrets/preview.luau /tmp/t.json
//   NODE_PATH=$(npm root -g) THREE_DIR=<folder with node_modules/three in it> node tools/turrets/preview_shot.js /tmp/t.json \
//     'one|RockGoat|/tmp/goat.jpg|900|900'  'line|RockGoat,SnowballRoller,DiscoBall|/tmp/line.jpg|1600|900'  ...
// (view | ids, empty = all | picture | width | height | frames of a film as from:to:step, with % in the picture's name)
// Behind the frames: how many pixels a point is drawn with (2 = as sharp as a phone). A film with a screen (cockpit.luau) is drawn with it: FONTS.
// Needs playwright (global) and three (npm i three in THREE_DIR); neither is in the repo.
const { chromium } = require('playwright'), http = require('http'), fs = require('fs'), path = require('path');
const THREE_DIR = path.join(process.env.THREE_DIR || '.', 'node_modules/three');
const [data, ...jobs] = process.argv.slice(2);
const srv = http.createServer((q, s) => {
  const u = decodeURIComponent(q.url.split('?')[0]);
  const f = u === '/data' ? data : u.startsWith('/font/') ? path.join(process.env.FONTS || '.', path.basename(u)) : u.startsWith('/three/') ? path.join(THREE_DIR, u.slice(7)) : path.join(__dirname, path.basename(u));
  if (!fs.existsSync(f)) { s.writeHead(404); return s.end(); }
  s.writeHead(200, { 'content-type': f.endsWith('.js') ? 'text/javascript' : f.endsWith('.html') ? 'text/html' : 'application/json' });
  fs.createReadStream(f).pipe(s);
}).listen(0, async () => {
  const b = await chromium.launch({ args: ['--use-gl=angle', '--use-angle=swiftshader', '--enable-unsafe-swiftshader', '--ignore-gpu-blocklist'] });
  let bad = 0;
  for (const j of jobs) {
    const [view, id, out, w, h, frames, sharp] = j.split('|');
    const p = await b.newPage({ viewport: { width: +w || 900, height: +h || 900 }, deviceScaleFactor: +sharp || 1 });
    p.on('console', m => m.type() === 'error' && !m.text().includes('favicon') && console.log('ERR', m.text())); p.on('pageerror', e => { bad++; console.log('PAGE', e.message); });
    await p.goto(`http://localhost:${srv.address().port}/preview.html?view=${view}&id=${id}`);
    try { await p.waitForFunction('window.done', null, { timeout: 60000 }); } catch (e) { console.log('NOT DONE', j); await p.close(); bad++; continue; }
    const screen = await p.evaluate('!!window.hud');
    const grab = async (i, to) => screen ? (await p.evaluate(i => window.draw(i), i), await p.screenshot({ path: to, type: 'jpeg', quality: 92 })) : fs.writeFileSync(to, Buffer.from((await p.evaluate(i => { window.draw(i); return window.lens(document.querySelector('canvas'), i).toDataURL('image/jpeg', .93); }, i)).split(',')[1], 'base64'));
    if (frames) { const [a, z, n] = frames.split(':').map(Number); for (let i = a; i <= z; i += n || 1) await grab(i, out.replace('%', String(i).padStart(4, '0'))); } else await grab(0, out);
    console.log(out); await p.close();
  }
  await b.close(); srv.close(); process.exit(bad ? 1 : 0);
});
