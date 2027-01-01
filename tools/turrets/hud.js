// hud.js: draws the game's own screen (cockpit.luau's Gui: the real PilotHud, UIKit tokens and texts) over a film's picture, with CSS standing in
// for Roblox's layout. FONTS = a folder with Montserrat 800 and 900 (npm i @fontsource/montserrat). The grey blocks are only where the rest
// of the HUD is (roll bar, wave card, tiles, the thumb stick on phones), measured on screenshots from Studio.
const root = document.createElement('div');
root.style.cssText = 'position:fixed;inset:0;overflow:hidden;pointer-events:none;font-family:Mont,Arial Black,sans-serif;font-weight:900';
document.body.append(root);
for (const w of [800, 900]) {
  const f = new FontFace('Mont', `url(/font/montserrat-latin-${w}-normal.woff2)`, { weight: String(w) });
  try { document.fonts.add(await f.load()); } catch { console.log('no Montserrat: set FONTS'); }
}
const rgba = (hex, t = 0) => '#' + hex.toLowerCase() + Math.round((1 - t) * 255).toString(16).padStart(2, '0');
const px = (s, o) => `calc(${s * 100}% + ${o}px)`;
const fits = new Map();
function fit(el, e) { // TextScaled: the biggest size that fits, up to Max
  const key = [e.t, el.clientWidth, el.clientHeight, e.max].join('|');
  let n = fits.get(key);
  if (n === undefined) {
    const span = el.firstChild, W = el.clientWidth - (parseFloat(getComputedStyle(el).paddingLeft) || 0) * 2, H = el.clientHeight - (parseFloat(getComputedStyle(el).paddingTop) || 0) * 2;
    for (n = e.max || 100; n > 6; n--) { el.style.fontSize = n + 'px'; if (span.offsetWidth <= W + 1 && span.offsetHeight <= H + 2 && span.scrollWidth <= W + 1) break; }
    fits.set(key, n);
  }
  el.style.fontSize = n + 'px';
}
function draw(e, parent, inList) {
  const el = document.createElement('div'), s = el.style;
  s.boxSizing = 'border-box'; s.zIndex = e.z;
  if (inList === 'cell') { s.position = 'relative'; s.order = e.o; } else if (inList) { s.position = 'relative'; s.flex = 'none'; s.order = e.o; } else { s.position = 'absolute'; s.left = px(e.p[0], e.p[1]); s.top = px(e.p[2], e.p[3]); }
  if (e.auto === 'X') { s.width = 'max-content'; s.minWidth = px(e.s[0], e.s[1]); } else s.width = px(e.s[0], e.s[1]);
  s.height = px(e.s[2], e.s[3]);
  if (inList === 'cell') s.width = s.height = '100%';
  if (e.most) { s.maxWidth = e.most[0] + 'px'; s.maxHeight = e.most[1] + 'px'; }
  if (e.clip) s.overflow = 'hidden';
  const ax = inList ? 0 : e.a[0], ay = inList ? 0 : e.a[1];
  s.transformOrigin = `${ax * 100}% ${ay * 100}%`;
  s.transform = `translate(${-ax * 100}%,${-ay * 100}%) scale(${e.scale ?? 1}) rotate(${e.r || 0}deg)`;
  if (e.bt < 1) {
    s.background = rgba(e.b, e.bt);
    if (e.lip) s.backgroundImage = `linear-gradient(#0000,#00000012 42%,#00000024 ${100 - e.lip * 100}%,#00000066 ${100 - e.lip * 100}%)`;
  }
  if (e.grad && e.bt < 1) { // (colours multiply, transparencies as well)
    const cs = Object.values(e.grad[1]), ts = Object.values(e.grad[2]), mul = c => '#' + [0, 2, 4].map(i => Math.round(parseInt(c.slice(i, i + 2), 16) * parseInt(e.b.slice(i, i + 2), 16) / 255).toString(16).padStart(2, '0')).join('');
    const at = (l, t, k) => { for (let i = 1; i < l.length; i++) if (t <= l[i][0] + 1e-6) { const f = (t - l[i - 1][0]) / Math.max(l[i][0] - l[i - 1][0], 1e-6); return l[i - 1][1] + (l[i][1] - l[i - 1][1]) * f; } return l.length ? l[l.length - 1][1] : 0; };
    const stops = cs.length > 1 ? cs.map(([t, c]) => [t, mul(c)]) : ts.map(([t]) => [t, '#' + e.b.toLowerCase()]);
    s.background = `linear-gradient(${e.grad[0] + 90}deg,${stops.map(([t, c]) => c + Math.round((1 - at(ts, t)) * (1 - e.bt) * 255).toString(16).padStart(2, '0') + ` ${t * 100}%`).join(',')})`;
  }
  if (e.view) { s.backgroundImage = `url(${window.views[e.view - 1]})`; s.backgroundSize = '100% 100%'; } // (a ViewportFrame: tools/castle/screen.js)
  if (e.round) s.borderRadius = e.round[0] ? e.round[0] * 100 + '%' : e.round[1] + 'px';
  if (e.line) s.boxShadow = `0 0 0 ${e.line[1]}px ${rgba(e.line[0], e.line[2])}`;
  if (e.pad) s.padding = [e.pad[2], e.pad[1], e.pad[3], e.pad[0]].map(p => p[0] ? p[0] * 100 + '%' : p[1] + 'px').join(' ');
  if (e.list !== undefined) { s.display = 'flex'; s.gap = e.list + 'px'; s.alignItems = 'center'; s.justifyContent = { Left: 'flex-start', Right: 'flex-end' }[e.side] || 'center'; if (e.down) { s.flexDirection = 'column'; s.justifyContent = 'flex-start'; } }
  if (e.cells) { const [c, g] = Object.values(e.cells); s.display = 'grid'; s.gridTemplateColumns = `repeat(auto-fill, ${px(c[0], c[1])})`; s.gridAutoRows = px(c[2], c[3]); s.gap = `${g[3]}px ${g[1]}px`; s.alignContent = 'start'; }
  parent.append(el);
  if (e.t) {
    s.display = 'flex'; s.alignItems = 'center'; s.justifyContent = { Left: 'flex-start', Right: 'flex-end' }[e.x] || 'center';
    const span = document.createElement('span'); span.textContent = e.t; el.append(span);
    span.style.cssText = `color:${rgba(e.grad && Object.values(e.grad[1]).length ? Object.values(e.grad[1])[Object.values(e.grad[1]).length >> 1][1] : e.c, e.tt)};font-weight:${e.w === 'Heavy' ? 900 : 800};line-height:1.2;text-align:center;` + (e.scaled && e.k === 'TextButton' ? '' : 'white-space:nowrap;');
    if (e.ink) { span.style.webkitTextStroke = `${e.ink[1] * 2}px ${rgba(e.ink[0], Math.max(e.ink[2], e.tt))}`; span.style.paintOrder = 'stroke fill'; }
    if (e.scaled) fit(el, e); else s.fontSize = e.ts + 'px';
  }
  for (const k of Object.values(e.kids)) draw(k, el, e.cells ? 'cell' : e.list !== undefined);
}
function rest(touch) { // where the rest of the HUD is
  const W = innerWidth, H = innerHeight, k = Math.min(1, Math.max(.72, Math.min(H / 640, W / 1000)));
  const block = (x, y, w, h, t = '', c = '#0c0c0e88') => { const d = document.createElement('div'); d.style.cssText = `position:absolute;left:${x}px;top:${y}px;width:${w * k}px;height:${h * k}px;background:${c};border-radius:${10 * k}px;color:#ffffffaa;font-size:${12 * k}px;display:flex;align-items:center;justify-content:center`; d.textContent = t; root.append(d); };
  const mid = W / 2, foot = H - 6 * k;
  block(mid - 100 * k, foot - 128 * k, 98, 34, 'coins'); block(mid + 6 * k, foot - 128 * k, 98, 34, 'luck'); block(mid - 192 * k, foot - 130 * k, 84, 40, 'auto');
  block(mid - 166 * k, foot - 70 * k, 80, 70, 'turrets', '#c87e3488'); block(mid - 62 * k, foot - 76 * k, 124, 54, 'equip best', '#ffc21a77'); block(mid + 86 * k, foot - 70 * k, 80, 70, 'structures', '#3a82dc88');
  block(W * .117 + (touch ? 66 : 20), 5, 264, 61, 'wave 25    1:32'); block(W - 260 * k, 5, 150, 48, 'claim');
  for (let i = 0; i < 4; i++) block(6 + (touch ? 60 : 0) + (i % 2) * 74 * k, (touch ? .19 : .4) * H + Math.floor(i / 2) * 74 * k, 68, 68, ['shop', 'index', 'upgrade', 'spin'][i]);
}
window.hud = (gui, touch, others = rest) => { root.replaceChildren(); others(touch, root); for (const e of Object.values(gui)) draw(e, root, false); };
