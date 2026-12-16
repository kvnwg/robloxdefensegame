#!/usr/bin/env python3
"""render.py: a small z-buffer renderer for Roblox part dumps (tools/barracks/harness.luau), for design reviews
outside Studio. It draws Blocks, Wedges, Cylinders (axis X), Balls and sphere-mesh Eggs with a sun, sky light,
shadows, a little specular on Metal, glowing Neon and a few procedural material hints (plank seams, stone
blotches). It is an approximation of Roblox's look, good enough to judge shapes, proportions, colours and how
things read from the player's camera; final sign-off still needs Studio screenshots.

  python3 tools/barracks/render.py parts.json out.png [--cols 5] [--scale 14] [--cell 420x380] [--yaw 35]
          [--pitch 32] [--row] [--gap 6] [--title "..."]

--scale is pixels per stud, the same for every model on the sheet (so sizes compare); --row puts all models side
by side in one scene on one ground instead of a grid of cells.
"""
import argparse
import json
import math

import numpy as np
from PIL import Image, ImageDraw, ImageFilter, ImageFont

FONT = "/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf"
FONT_B = "/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf"

MAT_CODE = {"Neon": 1, "Metal": 2, "DiamondPlate": 2, "WoodPlanks": 3, "Wood": 4, "Cobblestone": 5, "Slate": 6,
            "Basalt": 6, "Marble": 7, "Ice": 8, "Glass": 8, "Fabric": 9, "Brick": 5, "Sand": 9, "Concrete": 6,
            "Granite": 6, "Rock": 6, "Pebble": 5, "LeafyGrass": 9, "Grass": 9, "Foil": 2, "ForceField": 1}


# ------------------------------------------------------------------ tessellation (part-local space)
def _quad(out, n, a, b, c, d, na=None):
    na = na or (n, n, n, n)
    out.append(((a, b, c), (na[0], na[1], na[2]), n))
    out.append(((a, c, d), (na[0], na[2], na[3]), n))


def box(sx, sy, sz):
    hx, hy, hz = sx / 2, sy / 2, sz / 2
    t = []
    _quad(t, (1, 0, 0), (hx, -hy, -hz), (hx, hy, -hz), (hx, hy, hz), (hx, -hy, hz))
    _quad(t, (-1, 0, 0), (-hx, -hy, hz), (-hx, hy, hz), (-hx, hy, -hz), (-hx, -hy, -hz))
    _quad(t, (0, 1, 0), (-hx, hy, -hz), (-hx, hy, hz), (hx, hy, hz), (hx, hy, -hz))
    _quad(t, (0, -1, 0), (-hx, -hy, hz), (-hx, -hy, -hz), (hx, -hy, -hz), (hx, -hy, hz))
    _quad(t, (0, 0, 1), (hx, -hy, hz), (hx, hy, hz), (-hx, hy, hz), (-hx, -hy, hz))
    _quad(t, (0, 0, -1), (-hx, -hy, -hz), (-hx, hy, -hz), (hx, hy, -hz), (hx, -hy, -hz))
    return t


def wedge(sx, sy, sz):
    # Roblox WedgePart: flat bottom, vertical back (+Z), the slope from the top-back edge down to the bottom-front edge
    hx, hy, hz = sx / 2, sy / 2, sz / 2
    t = []
    _quad(t, (0, -1, 0), (-hx, -hy, -hz), (hx, -hy, -hz), (hx, -hy, hz), (-hx, -hy, hz))
    _quad(t, (0, 0, 1), (-hx, -hy, hz), (hx, -hy, hz), (hx, hy, hz), (-hx, hy, hz))
    n = np.array([0, hz, -hy], float)
    n = tuple(n / (np.linalg.norm(n) or 1))
    _quad(t, n, (-hx, hy, hz), (hx, hy, hz), (hx, -hy, -hz), (-hx, -hy, -hz))
    for s in (-1, 1):
        nn = (s, 0, 0)
        t.append((((s * hx, -hy, -hz), (s * hx, -hy, hz), (s * hx, hy, hz)), (nn, nn, nn), nn))
    return t


def cylinder(sx, sy, sz, seg=24):
    hx, r = sx / 2, min(sy, sz) / 2
    t = []
    ang = [2 * math.pi * i / seg for i in range(seg)]
    for i in range(seg):
        a0, a1 = ang[i], ang[(i + 1) % seg]
        n0, n1 = (0, math.cos(a0), math.sin(a0)), (0, math.cos(a1), math.sin(a1))
        am = (a0 + a1) / 2
        nm = (0, math.cos(am), math.sin(am))
        p = lambda x, a: (x, r * math.cos(a), r * math.sin(a))
        _quad(t, nm, p(-hx, a0), p(hx, a0), p(hx, a1), p(-hx, a1), (n0, n0, n1, n1))
        for s in (-1, 1):
            nn = (s, 0, 0)
            t.append((((s * hx, 0, 0), p(s * hx, a0), p(s * hx, a1)), (nn, nn, nn), nn))
    return t


def ellipsoid(rx, ry, rz, stacks=10, slices=18):
    t = []

    def pt(i, j):
        th = math.pi * i / stacks
        ph = 2 * math.pi * j / slices
        x, y, z = math.sin(th) * math.cos(ph), math.cos(th), math.sin(th) * math.sin(ph)
        n = np.array([x / rx, y / ry, z / rz]) if min(rx, ry, rz) > 0 else np.array([x, y, z])
        n = n / (np.linalg.norm(n) or 1)
        return (rx * x, ry * y, rz * z), tuple(n)

    for i in range(stacks):
        for j in range(slices):
            (a, na), (b, nb), (c, nc), (d, nd) = pt(i, j), pt(i + 1, j), pt(i + 1, j + 1), pt(i, j + 1)
            nm = tuple((np.array(na) + np.array(nb) + np.array(nc) + np.array(nd)) / 4)
            _quad(t, nm, a, b, c, d, (na, nb, nc, nd))
    return t


def tessellate(p):
    sx, sy, sz = p["s"]
    sh = p["sh"]
    if sh == "Wedge":
        return wedge(sx, sy, sz)
    if sh == "Cylinder":
        return cylinder(sx, sy, sz)
    if sh == "Ball":
        r = min(sx, sy, sz) / 2
        return ellipsoid(r, r, r)
    if sh == "Egg":
        return ellipsoid(sx / 2, sy / 2, sz / 2)
    return box(sx, sy, sz)


def part_triangles(p, offset=(0, 0, 0)):
    c = p["cf"]
    pos = np.array(c[0:3], float) + np.array(offset, float)
    R = np.array(c[3:12], float).reshape(3, 3)
    tris = tessellate(p)
    V = np.array([tr[0] for tr in tris], float)  # (n,3,3)
    N = np.array([tr[1] for tr in tris], float)
    F = np.array([tr[2] for tr in tris], float)
    V = V @ R.T + pos
    N = N @ R.T
    F = F @ R.T
    return V, N, F


# ------------------------------------------------------------------ scene
class Scene:
    def __init__(self):
        self.V, self.N, self.F, self.C, self.M = [], [], [], [], []

    def add_model(self, model, offset=(0, 0, 0)):
        for p in model["parts"]:
            if p.get("t", 0) >= 0.6 or p["n"] in ("Hitbox", "Root", "HumanoidRootPart"):
                continue
            V, N, F = part_triangles(p, offset)
            n = len(V)
            self.V.append(V)
            self.N.append(N)
            self.F.append(F)
            self.C.append(np.tile(np.array(p["col"], float), (n, 1)))
            self.M.append(np.full(n, MAT_CODE.get(p["m"], 0), int))

    def add_box(self, size, cf_pos, color, mat="SmoothPlastic"):
        self.add_model({"parts": [{"n": "x", "sh": "Block", "s": size, "cf": list(cf_pos) + [1, 0, 0, 0, 1, 0, 0, 0, 1],
                                   "col": color, "m": mat, "t": 0}]})

    def arrays(self):
        return (np.concatenate(self.V), np.concatenate(self.N), np.concatenate(self.F), np.concatenate(self.C),
                np.concatenate(self.M))


def basis(yaw, pitch):
    # camera looks along f; yaw 0 = looking along +Z (we see the -Z front face), pitch = degrees looking down
    y, p = math.radians(yaw), math.radians(pitch)
    f = np.array([math.sin(y) * math.cos(p), -math.sin(p), math.cos(y) * math.cos(p)])
    r = np.cross(np.array([0, 1, 0.0]), f)
    r /= np.linalg.norm(r)
    u = np.cross(f, r)
    return r, u, f


def raster(V2, Z, W, H, attrs=None, cull=None):
    """V2 (n,3,2) pixel coords, Z (n,3) depth. attrs: list of (n,3,k) arrays interpolated per pixel.
    Returns zbuf and the interpolated attribute buffers."""
    zbuf = np.full((H, W), np.inf)
    bufs = [np.zeros((H, W, a.shape[2])) for a in (attrs or [])]
    xs, ys = V2[:, :, 0], V2[:, :, 1]
    x0 = np.clip(np.floor(xs.min(1)).astype(int), 0, W - 1)
    x1 = np.clip(np.ceil(xs.max(1)).astype(int), 0, W - 1)
    y0 = np.clip(np.floor(ys.min(1)).astype(int), 0, H - 1)
    y1 = np.clip(np.ceil(ys.max(1)).astype(int), 0, H - 1)
    for i in range(len(V2)):
        if cull is not None and cull[i]:
            continue
        if x1[i] < x0[i] or y1[i] < y0[i]:
            continue
        (ax, ay), (bx, by), (cx, cy) = V2[i]
        den = (by - cy) * (ax - cx) + (cx - bx) * (ay - cy)
        if abs(den) < 1e-9:
            continue
        px, py = np.meshgrid(np.arange(x0[i], x1[i] + 1) + 0.5, np.arange(y0[i], y1[i] + 1) + 0.5)
        w0 = ((by - cy) * (px - cx) + (cx - bx) * (py - cy)) / den
        w1 = ((cy - ay) * (px - cx) + (ax - cx) * (py - cy)) / den
        w2 = 1 - w0 - w1
        inside = (w0 >= -1e-6) & (w1 >= -1e-6) & (w2 >= -1e-6)
        if not inside.any():
            continue
        z = w0 * Z[i, 0] + w1 * Z[i, 1] + w2 * Z[i, 2]
        sub = zbuf[y0[i]:y1[i] + 1, x0[i]:x1[i] + 1]
        win = inside & (z < sub)
        if not win.any():
            continue
        sub[win] = z[win]
        for a, b in zip(attrs or [], bufs):
            val = w0[..., None] * a[i, 0] + w1[..., None] * a[i, 1] + w2[..., None] * a[i, 2]
            bsub = b[y0[i]:y1[i] + 1, x0[i]:x1[i] + 1]
            bsub[win] = val[win]
    return zbuf, bufs


def srgb_to_lin(c):
    return np.power(np.clip(c, 0, 1), 2.2)


def lin_to_srgb(c):
    return np.power(np.clip(c, 0, 1), 1 / 2.2)


def render(scene, W, H, scale, center, yaw=35, pitch=32, ground_y=None, ground_col=(0.42, 0.62, 0.30),
           sky_top=(0.55, 0.74, 0.95), sky_bot=(0.86, 0.92, 0.98), ss=2, sun=(0.45, 0.85, -0.55), ground_size=400):
    V, N, F, C, M = scene.arrays()
    # ground: a big quad (2 tris)
    if ground_y is not None:
        g = ground_size
        cx, cz = center[0], center[2]
        gv = np.array([[[cx - g, ground_y, cz - g], [cx + g, ground_y, cz - g], [cx + g, ground_y, cz + g]],
                       [[cx - g, ground_y, cz - g], [cx + g, ground_y, cz + g], [cx - g, ground_y, cz + g]]], float)
        gn = np.tile(np.array([0, 1, 0.0]), (2, 3, 1))
        V = np.concatenate([V, gv])
        N = np.concatenate([N, gn])
        F = np.concatenate([F, np.array([[0, 1, 0.0], [0, 1, 0.0]])])
        C = np.concatenate([C, np.array([ground_col, ground_col], float)])
        M = np.concatenate([M, np.array([-1, -1])])
    Wp, Hp, sc = W * ss, H * ss, scale * ss
    r, u, f = basis(yaw, pitch)
    rel = V - np.array(center, float)
    sx = rel @ r * sc + Wp / 2
    sy = -(rel @ u) * sc + Hp / 2
    sz = rel @ f
    V2 = np.stack([sx, sy], -1)
    cull = (F @ f) > 1e-4
    cull[M == -1] = False
    nflat = N
    colv = np.repeat(C[:, None, :], 3, 1)
    matv = np.repeat(M[:, None, None].astype(float), 3, 1)
    zbuf, (nb, cb, pb, mb) = raster(V2, sz, Wp, Hp, [nflat, colv, V, matv], cull)
    hit = np.isfinite(zbuf)
    # shadow map from the sun (orthographic)
    L = np.array(sun, float)
    L /= np.linalg.norm(L)
    sf = -L
    sr = np.cross(np.array([0, 1, 0.0]) if abs(sf[1]) < 0.99 else np.array([1, 0, 0.0]), sf)
    sr /= np.linalg.norm(sr)
    su = np.cross(sf, sr)
    obj = M != -1
    Vo = V[obj]
    relS = Vo - np.array(center, float)
    ext = max(np.abs(relS @ sr).max(), np.abs(relS @ su).max()) + 2
    SM = 2048
    ssc = SM / (2 * ext)
    lx = relS @ sr * ssc + SM / 2
    ly = -(relS @ su) * ssc + SM / 2
    lz = relS @ sf
    szb, _ = raster(np.stack([lx, ly], -1), lz, SM, SM)
    P = pb[hit] - np.array(center, float)
    qx = np.clip((P @ sr * ssc + SM / 2).astype(int), 0, SM - 1)
    qy = np.clip((-(P @ su) * ssc + SM / 2).astype(int), 0, SM - 1)
    qz = P @ sf
    # 3x3 PCF
    lit = np.zeros(len(qz))
    for dx in (-1, 0, 1):
        for dy in (-1, 0, 1):
            d = szb[np.clip(qy + dy, 0, SM - 1), np.clip(qx + dx, 0, SM - 1)]
            lit += (qz <= d + 0.08 + 0.02 * ext / 50)
    lit /= 9
    n = nb[hit]
    n = n / np.maximum(np.linalg.norm(n, axis=1, keepdims=True), 1e-6)
    alb = srgb_to_lin(cb[hit])
    mat = np.rint(mb[hit][:, 0]).astype(int)
    pw = pb[hit]
    # procedural material hints
    tex = np.ones(len(mat))
    plank = (mat == 3)
    if plank.any():
        vert = np.abs(n[:, 1]) < 0.5
        coord = np.where(vert, pw[:, 1], pw[:, 0] + pw[:, 2])
        seam = (np.mod(coord * 1.25, 1.0) < 0.09)
        tex = np.where(plank & seam, 0.72, tex)
    stone = (mat == 5) | (mat == 6)
    if stone.any():
        k = np.sin(pw[:, 0] * 2.1 + pw[:, 2] * 1.3) * np.sin(pw[:, 1] * 2.7 + pw[:, 0] * 0.7) * np.sin(pw[:, 2] * 1.9 - pw[:, 1])
        tex = np.where(stone, 0.9 + 0.12 * k, tex)
    ndl = np.clip(n @ L, 0, 1)
    sky = np.array([0.36, 0.42, 0.52])
    bounce = np.array([0.22, 0.2, 0.16])
    amb = sky[None] * (0.5 + 0.5 * n[:, 1:2]) + bounce[None] * (0.5 - 0.5 * n[:, 1:2])
    sunc = np.array([1.0, 0.95, 0.85]) * 1.05
    col = alb * tex[:, None] * (amb + (ndl * lit)[:, None] * sunc[None])
    # specular on metal and ice
    view = -f
    Hh = (L + view) / np.linalg.norm(L + view)
    spec = np.clip(n @ Hh, 0, 1) ** 40 * lit
    shiny = (mat == 2) | (mat == 8) | (mat == 7)
    col += np.where(shiny, spec * 0.55, 0)[:, None]
    neon = mat == 1
    col[neon] = alb[neon] * 1.15 + 0.08
    img = np.zeros((Hp, Wp, 3))
    # sky gradient
    t = np.linspace(0, 1, Hp)[:, None, None]
    img[:] = srgb_to_lin(np.array(sky_top))[None, None] * (1 - t) + srgb_to_lin(np.array(sky_bot))[None, None] * t
    # distance fog on the ground so it fades into the sky
    img[hit] = col
    out = lin_to_srgb(img)
    # bloom from neon
    glow = np.zeros((Hp, Wp, 3))
    gm = np.zeros((Hp, Wp), bool)
    gm[hit] = neon
    glow[gm] = lin_to_srgb(alb[neon])
    gimg = Image.fromarray((glow * 255).astype(np.uint8))
    blur = np.asarray(gimg.filter(ImageFilter.GaussianBlur(radius=6 * ss)), float) / 255
    out = np.clip(out + blur * 0.55, 0, 1)
    im = Image.fromarray((out * 255).astype(np.uint8))
    if ss > 1:
        im = im.resize((W, H), Image.LANCZOS)
    return im


def bounds(model, offset=(0, 0, 0)):
    pts = []
    for p in model["parts"]:
        if p.get("t", 0) >= 0.6 or p["n"] in ("Hitbox", "Root"):
            continue
        V, _, _ = part_triangles(p, offset)
        pts.append(V.reshape(-1, 3))
    P = np.concatenate(pts)
    return P.min(0), P.max(0)


def label(draw, x, y, text, size=15, bold=False, fill=(30, 30, 40)):
    font = ImageFont.truetype(FONT_B if bold else FONT, size)
    draw.text((x, y), text, font=font, fill=fill)


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("parts")
    ap.add_argument("out")
    ap.add_argument("--cols", type=int, default=5)
    ap.add_argument("--scale", type=float, default=12)
    ap.add_argument("--cell", default="420x380")
    ap.add_argument("--yaw", type=float, default=35)
    ap.add_argument("--pitch", type=float, default=30)
    ap.add_argument("--row", action="store_true")
    ap.add_argument("--gap", type=float, default=6)
    ap.add_argument("--title", default="")
    ap.add_argument("--only", default="")
    ap.add_argument("--ground", default="0.42,0.62,0.30")
    ap.add_argument("--groundy", type=float, default=None)
    args = ap.parse_args()
    models = json.load(open(args.parts))
    if args.only:
        keep = args.only.split(",")
        models = [m for m in models if m.get("id") in keep or m.get("name") in keep]
    cw, ch = (int(v) for v in args.cell.split("x"))
    gcol = tuple(float(v) for v in args.ground.split(","))
    if args.row:
        sc = Scene()
        x = 0.0
        lo_all, hi_all = None, None
        placed = []
        for m in models:
            lo, hi = bounds(m)
            off = (x - lo[0], 0, 0)
            sc.add_model(m, off)
            placed.append((m, off, lo, hi))
            x += (hi[0] - lo[0]) + args.gap
            lo2, hi2 = lo + np.array(off), hi + np.array(off)
            lo_all = lo2 if lo_all is None else np.minimum(lo_all, lo2)
            hi_all = hi2 if hi_all is None else np.maximum(hi_all, hi2)
        center = (lo_all + hi_all) / 2
        gy = args.groundy if args.groundy is not None else lo_all[1]
        im = render(sc, cw, ch, args.scale, center, args.yaw, args.pitch, gy, gcol)
        if args.title:
            d = ImageDraw.Draw(im)
            label(d, 12, 8, args.title, 18, True)
        im.save(args.out)
        return
    rows = math.ceil(len(models) / args.cols)
    top = 40 if args.title else 0
    sheet = Image.new("RGB", (cw * args.cols, ch * rows + top), (245, 244, 240))
    d = ImageDraw.Draw(sheet)
    if args.title:
        label(d, 12, 8, args.title, 20, True)
    for i, m in enumerate(models):
        lo, hi = bounds(m)
        center = (lo + hi) / 2
        center[1] = lo[1] + (hi[1] - lo[1]) * 0.45
        gy = args.groundy if args.groundy is not None else lo[1]
        sc = Scene()
        sc.add_model(m)
        im = render(sc, cw, ch, args.scale, center, args.yaw, args.pitch, gy, gcol)
        dd = ImageDraw.Draw(im)
        label(dd, 10, 8, m.get("name", m.get("id", "")), 16, True)
        sub = f'{m.get("rarity", "")}  ·  {m.get("partCount", "?")} parts'
        if m.get("footprint"):
            fp = m["footprint"]
            sub += f'  ·  {fp[0]:g} x {fp[2]:g} studs'
        label(dd, 10, 28, sub, 13)
        sheet.paste(im, ((i % args.cols) * cw, top + (i // args.cols) * ch))
    sheet.save(args.out)


if __name__ == "__main__":
    main()
