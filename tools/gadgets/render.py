#!/usr/bin/env python3
"""render.py: a flat-shaded orthographic preview of the war bells and launch pads, with a depth buffer, from the
parts tools/gadgets/harness.luau dumps. NOT a Studio screenshot: it shows shapes, proportions and colours only
(no materials, lighting or effects). Each cell has a yellow 2 x 5.2 stud block for a player, for scale.

    lune run tools/gadgets/harness.luau parts.json
    python3 tools/gadgets/render.py parts.json out.png [sheet|top] [Id ...]
"""
import json, math, sys
import numpy as np
from PIL import Image, ImageDraw

data = json.load(open(sys.argv[1]))
OUT = sys.argv[2]

def cf_apply(cf, v):
    x, y, z, r00, r01, r02, r10, r11, r12, r20, r21, r22 = cf
    return np.array([x + r00*v[0] + r01*v[1] + r02*v[2], y + r10*v[0] + r11*v[1] + r12*v[2], z + r20*v[0] + r21*v[1] + r22*v[2]])

def faces_of(p):
    sx, sy, sz = p['Size']; cf = p['CF']
    hx, hy, hz = sx/2, sy/2, sz/2
    F = []
    if p['Class'] == 'CornerWedgePart':
        b1, b2, b3, b4 = (hx,-hy,-hz), (-hx,-hy,-hz), (-hx,-hy,hz), (hx,-hy,hz)
        A = (hx, hy, -hz)
        polys = [[b1,b2,b3,b4], [b1,b2,A], [b2,b3,A], [b3,b4,A], [b4,b1,A]]
        center = np.mean([b1,b2,b3,b4,A], axis=0)
    elif p.get('Shape') == 'Cylinder':
        r = min(sy, sz)/2; n = 14
        ring = [(math.cos(i/n*2*math.pi)*r, math.sin(i/n*2*math.pi)*r) for i in range(n)]
        polys = []
        for i in range(n):
            a, b = ring[i], ring[(i+1)%n]
            polys.append([(-hx,a[0],a[1]), (hx,a[0],a[1]), (hx,b[0],b[1]), (-hx,b[0],b[1])])
        polys.append([(-hx,a[0],a[1]) for a in ring]); polys.append([(hx,a[0],a[1]) for a in ring])
        center = (0,0,0)
    elif p.get('Shape') == 'Ball':
        r = min(sx,sy,sz)/2; polys = []
        n, m = 10, 6
        for i in range(n):
            for j in range(m):
                def pt(ii, jj):
                    th = ii/n*2*math.pi; ph = -math.pi/2 + jj/m*math.pi
                    return (math.cos(ph)*math.cos(th)*r, math.sin(ph)*r, math.cos(ph)*math.sin(th)*r)
                polys.append([pt(i,j), pt(i+1,j), pt(i+1,j+1), pt(i,j+1)])
        center = (0,0,0)
    else:
        c = [(x*hx, y*hy, z*hz) for x in (-1,1) for y in (-1,1) for z in (-1,1)]
        idx = [(0,1,3,2), (4,5,7,6), (0,1,5,4), (2,3,7,6), (0,2,6,4), (1,3,7,5)]
        polys = [[c[i] for i in q] for q in idx]
        center = (0,0,0)
    wc = cf_apply(cf, center)
    for poly in polys:
        w = [cf_apply(cf, v) for v in poly]
        F.append((w, wc))
    return F


def raster(tris, size, ss=2):
    S = size * ss
    zb = np.full((S, S), -1e18)
    cb = np.zeros((S, S, 3))
    ib = np.full((S, S), -1, dtype=np.int64)
    ys, xs = np.mgrid[0:S, 0:S]
    xs = xs + 0.5; ys = ys + 0.5
    for (p0, p1, p2, col, fid) in tris:
        (x0, y0, z0), (x1, y1, z1), (x2, y2, z2) = p0 * [ss, ss, 1], p1 * [ss, ss, 1], p2 * [ss, ss, 1]
        minx = int(max(0, math.floor(min(x0, x1, x2)))); maxx = int(min(S - 1, math.ceil(max(x0, x1, x2))))
        miny = int(max(0, math.floor(min(y0, y1, y2)))); maxy = int(min(S - 1, math.ceil(max(y0, y1, y2))))
        if minx > maxx or miny > maxy: continue
        den = (y1 - y2) * (x0 - x2) + (x2 - x1) * (y0 - y2)
        if abs(den) < 1e-12: continue
        X = xs[miny:maxy + 1, minx:maxx + 1]; Y = ys[miny:maxy + 1, minx:maxx + 1]
        a = ((y1 - y2) * (X - x2) + (x2 - x1) * (Y - y2)) / den
        b = ((y2 - y0) * (X - x2) + (x0 - x2) * (Y - y2)) / den
        c = 1 - a - b
        inside = (a >= -1e-6) & (b >= -1e-6) & (c >= -1e-6)
        z = a * z0 + b * z1 + c * z2
        zsub = zb[miny:maxy + 1, minx:maxx + 1]
        m = inside & (z > zsub)
        zsub[m] = z[m]
        cb[miny:maxy + 1, minx:maxx + 1][m] = col
        ib[miny:maxy + 1, minx:maxx + 1][m] = fid
    # outlines where the face id changes
    edge = np.zeros((S, S), bool)
    edge[1:, :] |= ib[1:, :] != ib[:-1, :]
    edge[:, 1:] |= ib[:, 1:] != ib[:, :-1]
    cb[edge] *= 0.62
    img = Image.fromarray(np.clip(cb * 255, 0, 255).astype(np.uint8))
    return img.resize((size, size), Image.LANCZOS)

def render(item, size=520, eye_dir=None, title=None, zoom=1.0):
    W, H = item['W'], item['H']
    bell = item['Kind'] == 'Bell'
    if eye_dir is None:
        eye_dir = (0.75, 0.55, -1.0) if bell else (0.55, 1.1, -1.0)
    ed = np.array(eye_dir, float); ed /= np.linalg.norm(ed)
    f = -ed
    up = np.array([0, 1, 0.0]) if abs(ed[1]) < 0.95 else np.array([0, 0, 1.0])
    r = np.cross(f, up); r /= np.linalg.norm(r)
    u = np.cross(r, f)
    light = np.array([0.45, 1.0, -0.35]); light /= np.linalg.norm(light)
    base_y = -H / 2
    ext = (max(W * 0.75, H * 0.62 if bell else W * 0.7) + 2.5) / zoom
    scale = size / (2 * ext * 1.1)
    def proj(v):
        return np.array([size / 2 + np.dot(v, r) * scale, size * 0.55 - np.dot(v, u) * scale, np.dot(v, ed)])
    tris = []
    fid = 0
    sky = (150 / 255, 190 / 255, 230 / 255)
    g = W * 3 + 30
    gq = [np.array([-g, base_y - 0.01, -g]), np.array([g, base_y - 0.01, -g]), np.array([g, base_y - 0.01, g]), np.array([-g, base_y - 0.01, g])]
    P = [proj(v) for v in gq]
    tris.append((P[0], P[1], P[2], (0.36, 0.62, 0.30), fid)); tris.append((P[0], P[2], P[3], (0.36, 0.62, 0.30), fid)); fid += 1
    parts = list(item['Parts'])
    px, pz = (W / 2 + 1.6, -1.0) if bell else (0.0, W / 2 + 1.2)
    parts.append({'Class': 'Part', 'Shape': 'Block', 'Size': [2, 5.2, 1.2], 'CF': [px, base_y + 2.6, pz, 1, 0, 0, 0, 1, 0, 0, 0, 1], 'Color': [0.95, 0.8, 0.25], 'Material': 'SmoothPlastic', 'Name': 'Player'})
    for p in parts:
        col = p['Color']; neon = p['Material'] == 'Neon'
        for w, wc in faces_of(p):
            if len(w) < 3: continue
            n = np.cross(w[1] - w[0], w[2] - w[0])
            if np.linalg.norm(n) < 1e-9 and len(w) > 3: n = np.cross(w[2] - w[0], w[3] - w[0])
            nn = np.linalg.norm(n)
            if nn < 1e-9: continue
            n = n / nn
            cen = np.mean(w, axis=0)
            if np.dot(n, cen - wc) < 0: n = -n
            if np.dot(n, ed) <= 0: continue
            if neon:
                shade = np.array(col) * 1.0 + 0.15
            else:
                k = 0.5 + 0.55 * max(0, np.dot(n, light))
                shade = np.array(col) * k
            shade = tuple(np.clip(shade, 0, 1))
            P = [proj(v) for v in w]
            for i in range(1, len(P) - 1):
                tris.append((P[0], P[i], P[i + 1], shade, fid))
            fid += 1
    img = raster(tris, size)
    if title:
        dr = ImageDraw.Draw(img)
        dr.rectangle([0, 0, size, 36], fill=(20, 20, 28))
        dr.text((6, 4), title, fill=(255, 255, 255))
        dr.text((6, 20), 'NOT a Studio screenshot: flat-shaded render of the model code. Yellow block = a player, for scale', fill=(255, 210, 120))
    return img

mode = sys.argv[3] if len(sys.argv) > 3 else 'sheet'
which = sys.argv[4:] or [d['Id'] for d in data]
order = {'Common': 1, 'Uncommon': 2, 'Rare': 3, 'Epic': 4, 'Legendary': 5, 'Mythic': 6, 'Divine': 7, 'Celestial': 8, 'Cosmic': 9, 'Infinite': 10}
byid = {d['Id']: d for d in data}
items = sorted([byid[i] for i in which if i in byid], key=lambda d: (d['Kind'], order.get(d['Rarity'], 0)))
if mode == 'top':
    imgs = [render(d, eye_dir=(0, 1, -0.12), zoom=1.25, title=f"{d['Id']} top-down") for d in items]
else:
    imgs = [render(d, title=f"{d['Id']} ({d['Rarity']})  {d['W']:.3g} x {d['H']:.3g} studs, {len(d['Parts'])} parts") for d in items]
cols = min(5, len(imgs)); rows = (len(imgs) + cols - 1) // cols
sheet = Image.new('RGB', (cols * 520, rows * 520), (0, 0, 0))
for k, im in enumerate(imgs):
    sheet.paste(im, ((k % cols) * 520, (k // cols) * 520))
sheet.save(OUT)
print(OUT, sheet.size)
