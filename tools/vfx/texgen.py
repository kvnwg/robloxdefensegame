# Procedural effect textures for the rare-pull cutscene and the bag catch (white on transparent, tinted in game
# with ImageColor3). numpy only; writes PNGs with zlib. Run: python tools/vfx/texgen.py assets/vfx
# (user 2026-12-19: the cutscene's cracks and rings and the bag splash "looked super cheap": they were flat frames
# and strokes; these are the textures that replace them, review in docs/design-review/roll-cutscene/textures/).
import sys, os, struct, zlib, math
import numpy as np

OUT = sys.argv[1] if len(sys.argv) > 1 else "."
os.makedirs(OUT, exist_ok=True)
rng = np.random.default_rng(7)


def png(path, rgba):
    a = np.clip(rgba * 255 + 0.5, 0, 255).astype(np.uint8)
    h, w, c = a.shape
    raw = b"".join(b"\x00" + a[y].tobytes() for y in range(h))
    def chunk(t, d):
        return struct.pack(">I", len(d)) + t + d + struct.pack(">I", zlib.crc32(t + d) & 0xffffffff)
    data = b"\x89PNG\r\n\x1a\n" + chunk(b"IHDR", struct.pack(">IIBBBBB", w, h, 8, 6, 0, 0, 0))
    data += chunk(b"IDAT", zlib.compress(raw, 9)) + chunk(b"IEND", b"")
    open(path, "wb").write(data)


def white(alpha, tint=None):
    h, w = alpha.shape
    out = np.ones((h, w, 4))
    if tint is not None:
        out[..., :3] = tint
    out[..., 3] = np.clip(alpha, 0, 1)
    return out


def grid(n):
    y, x = np.mgrid[0:n, 0:n]
    x = (x + 0.5) / n * 2 - 1
    y = (y + 0.5) / n * 2 - 1
    return x, y


def blur(a, sigma):
    # separable gaussian (pixels)
    r = int(sigma * 3) + 1
    k = np.exp(-(np.arange(-r, r + 1) ** 2) / (2 * sigma * sigma))
    k /= k.sum()
    b = np.apply_along_axis(lambda m: np.convolve(m, k, mode="same"), 0, a)
    return np.apply_along_axis(lambda m: np.convolve(m, k, mode="same"), 1, b)


def angnoise(theta, octaves=4, seed=0):
    g = np.random.default_rng(seed)
    v = np.zeros_like(theta)
    amp = 1.0
    for o in range(octaves):
        f = 3 * 2 ** o
        ph = g.uniform(0, 2 * math.pi, 3)
        v += amp * (np.sin(theta * f + ph[0]) + 0.5 * np.sin(theta * (f + 1) + ph[1]))
        amp *= 0.5
    return v / 2.5


# 1. shockwave ring: a bright thin rim with a soft trail inside it (the way a shockwave fades behind its front)
def ring(n=512):
    x, y = grid(n)
    r = np.hypot(x, y)
    th = np.arctan2(y, x)
    R = 0.88
    d = r - R
    rim = np.exp(-(d / 0.02) ** 2)
    outer = np.where(d > 0, np.exp(-(np.abs(d) / 0.035) ** 2) * 0.5, 0)
    streak = 0.75 + 0.25 * np.sin(th * 46 + 2 * angnoise(th, seed=4)) * np.sin(th * 7 + 1.3)
    trail = np.where(d < 0, np.exp(-(np.abs(d) / 0.12) ** 1.3) * 0.7, 0) * streak
    trail *= 0.8 + 0.2 * angnoise(th, seed=3)
    a = np.maximum(rim, trail + outer)
    a *= np.clip((1 - r) / 0.04, 0, 1)
    return white(a)


# 2. soft glow: a hot core in a wide halo (a bloom, not a flat disc)
def glow(n=256):
    x, y = grid(n)
    r = np.hypot(x, y)
    a = 0.55 * np.exp(-(r / 0.42) ** 2) + 0.45 * np.exp(-(r / 0.12) ** 2)
    a *= np.clip((1 - r) / 0.25, 0, 1)
    return white(a / a.max())


# 3. glint: a four-point star with long thin rays, two faint diagonal ones and a soft core
def glint(n=512):
    x, y = grid(n)
    r = np.hypot(x, y)
    def ray(u, v, length, width):
        t = np.clip(1 - np.abs(u) / length, 0, 1)
        w = width * (0.15 + 0.85 * t ** 2.2)
        return np.exp(-(v / np.maximum(w, 1e-4)) ** 2) * t ** 1.6
    a = ray(x, y, 1.0, 0.05) + ray(y, x, 1.0, 0.05)
    c, s = math.cos(math.pi / 4), math.sin(math.pi / 4)
    u, v = x * c + y * s, -x * s + y * c
    a += 0.35 * (ray(u, v, 0.5, 0.03) + ray(v, u, 0.5, 0.03))
    a += 0.9 * np.exp(-(r / 0.09) ** 2) + 0.35 * np.exp(-(r / 0.28) ** 2)
    a *= np.clip((1 - r) / 0.05, 0, 1)
    return white(np.clip(a, 0, 1))


# segments -> anti-aliased line mask with per-segment width
def draw_segments(n, segs):
    m = np.zeros((n, n))
    for (x0, y0, x1, y1, w0, w1) in segs:
        pad = max(w0, w1) * 2 + 2
        xa, xb = int(max(0, min(x0, x1) - pad)), int(min(n - 1, max(x0, x1) + pad))
        ya, yb = int(max(0, min(y0, y1) - pad)), int(min(n - 1, max(y0, y1) + pad))
        if xb <= xa or yb <= ya:
            continue
        yy, xx = np.mgrid[ya:yb + 1, xa:xb + 1]
        dx, dy = x1 - x0, y1 - y0
        L2 = dx * dx + dy * dy
        t = np.clip(((xx - x0) * dx + (yy - y0) * dy) / max(L2, 1e-6), 0, 1)
        px, py = x0 + t * dx, y0 + t * dy
        dist = np.hypot(xx - px, yy - py)
        w = w0 + (w1 - w0) * t
        cov = np.clip(w / 2 + 0.6 - dist, 0, 1)
        m[ya:yb + 1, xa:xb + 1] = np.maximum(m[ya:yb + 1, xa:xb + 1], cov)
    return m


# 4. fissures: a glass impact, in three growth stages (the same cracks, reaching farther each stage). Straight radial
# cracks from the impact point, broken rings joining them (the spider-web of struck glass), short splinters, a crushed
# zone round the point and a few panes catching the light. Drawn as a crisp core (fissure*.png) and a tight glow
# (fissure_glow*.png), tinted in game. (v1, 2026-12-19 morning, was thick zig-zag bolts with a wide glow: in Studio it
# read as a neon lightning sticker over the whole screen.)
def fissure(n=1024, seed=23):
    g = np.random.default_rng(seed)
    c = n / 2
    segs = []  # (x0, y0, x1, y1, w0, w1)
    k = 11
    base = g.uniform(0, 2 * math.pi)
    # uneven gaps between the spokes (struck glass is never regular)
    gaps = g.uniform(0.5, 1.5, k)
    gaps = gaps / gaps.sum() * 2 * math.pi
    angs = [base + float(gaps[:i].sum()) for i in range(k)]
    rings = [52, 128, 236, 372]
    def width(r):
        return max(1.2, 6.0 - r / 95)
    # each spoke: straight runs with kinks; some stop early, some fork; remember the main line for the rings
    spoke_pts = []
    def run(x, y, a0, r_end, depth):
        pts = [(x, y)]
        r = math.hypot(x - c, y - c)
        while r < r_end:
            L = g.uniform(50, 130)
            a = a0 + g.uniform(-0.16, 0.16)
            nx, ny = x + math.cos(a) * L, y + math.sin(a) * L
            pts.append((nx, ny))
            r0 = r
            x, y = nx, ny
            r = math.hypot(x - c, y - c)
            segs.append((pts[-2][0], pts[-2][1], nx, ny, width(r0) * (0.7 if depth else 1), width(r) * (0.7 if depth else 1)))
            if depth == 0 and r > 90 and g.random() < 0.28:
                run(nx, ny, a0 + g.choice([-1, 1]) * g.uniform(0.18, 0.4), min(r_end, r + g.uniform(120, 300)), 1)
        return pts
    for i, a0 in enumerate(angs):
        r_end = n * (0.78 if i % 3 else g.uniform(0.3, 0.6))
        pts = run(c, c, a0, r_end, 0)
        spoke_pts.append(pts)
        for j in range(len(pts) - 1):
            (x0, y0), (x1, y1) = pts[j], pts[j + 1]
            r1 = math.hypot(x1 - c, y1 - c)
            # splinters: short cracks off the spoke
            if r1 > 60 and g.random() < 0.5:
                t = g.uniform(0.3, 0.9)
                sx, sy = x0 + (x1 - x0) * t, y0 + (y1 - y0) * t
                sa = math.atan2(y1 - y0, x1 - x0) + g.choice([-1, 1]) * g.uniform(0.35, 0.8)
                sl = g.uniform(18, 26 + r1 * 0.12)
                segs.append((sx, sy, sx + math.cos(sa) * sl, sy + math.sin(sa) * sl, 1.6, 1.0))

    def at_radius(pts, R):
        for j in range(len(pts) - 1):
            (x0, y0), (x1, y1) = pts[j], pts[j + 1]
            r0, r1 = math.hypot(x0 - c, y0 - c), math.hypot(x1 - c, y1 - c)
            if r0 <= R <= r1:
                t = (R - r0) / max(r1 - r0, 1e-6)
                return (x0 + (x1 - x0) * t, y0 + (y1 - y0) * t)
        return pts[-1]

    # broken rings: straight bridges between neighbouring spokes, fewer farther out
    cross = [[at_radius(pts, R * g.uniform(0.85, 1.15)) for R in rings] for pts in spoke_pts]
    for ri, R in enumerate(rings):
        prob = (0.85, 0.55, 0.38, 0.22)[ri]
        w = (2.8, 2.2, 1.7, 1.4)[ri]
        for i in range(k):
            if g.random() > prob:
                continue
            p, q = cross[i][ri], cross[(i + 1) % k][ri]
            if math.hypot(p[0] - c, p[1] - c) < R * 0.8 or math.hypot(q[0] - c, q[1] - c) < R * 0.8:
                continue  # a spoke that stopped short
            # a bent bridge: the kink off the middle, pushed in or out
            t = g.uniform(0.3, 0.7)
            mx, my = p[0] + (q[0] - p[0]) * t, p[1] + (q[1] - p[1]) * t
            push = g.uniform(-0.12, 0.12) * R
            d = math.hypot(mx - c, my - c) or 1
            mx, my = mx + (mx - c) / d * push, my + (my - c) / d * push
            segs.append((p[0], p[1], mx, my, w, w * 0.8))
            segs.append((mx, my, q[0], q[1], w * 0.8, w))
    # the crushed zone round the impact
    for _ in range(36):
        a = g.uniform(0, 2 * math.pi)
        r0 = g.uniform(4, 34)
        L = g.uniform(6, 18)
        b2 = a + g.uniform(-1.2, 1.2)
        x0, y0 = c + math.cos(a) * r0, c + math.sin(a) * r0
        segs.append((x0, y0, x0 + math.cos(b2) * L, y0 + math.sin(b2) * L, 1.3, 1.0))
    # panes catching the light: some cells between two spokes and two rings, a faint fill brighter on one edge
    yy, xx = np.mgrid[0:n, 0:n]
    panes = []  # (value map, outer radius, angle of its centre)
    rr = np.hypot(xx - c, yy - c)
    for ri in range(len(rings) - 1):
        for i in range(k):
            if g.random() > 0.4:
                continue
            P = [cross[i][ri], cross[(i + 1) % k][ri], cross[(i + 1) % k][ri + 1], cross[i][ri + 1]]
            inside = np.ones((n, n), bool)
            cxp = sum(p[0] for p in P) / 4
            cyp = sum(p[1] for p in P) / 4
            for e in range(4):
                (x0, y0), (x1, y1) = P[e], P[(e + 1) % 4]
                nx, ny = y1 - y0, -(x1 - x0)
                sgn = 1 if ((cxp - x0) * nx + (cyp - y0) * ny) > 0 else -1
                inside &= ((xx - x0) * nx + (yy - y0) * ny) * sgn >= 0
            # brighter towards the impact side, with a soft diagonal sheen
            ga = g.uniform(0, 2 * math.pi)
            sheen = 0.5 + 0.5 * np.cos((xx * math.cos(ga) + yy * math.sin(ga)) / 40.0)
            val = (0.08 + 0.2 * sheen) * np.clip(1.2 - (rr - rings[ri]) / (rings[ri + 1] - rings[ri]), 0.3, 1)
            panes.append((np.where(inside, val, 0), rings[ri + 1] * 1.15, math.atan2(cyp - c, cxp - c)))

    # how far each stage reaches varies round the circle, so the ends are uneven, not a cut-off ring
    ph = g.uniform(0, 2 * math.pi, 2)
    def reach_at(reach, a):
        return reach * (1 + 0.32 * math.sin(3 * a + ph[0]) + 0.18 * math.sin(7 * a + ph[1]))
    out = {}
    for name, reach in (("1", n * 0.15), ("2", n * 0.32), ("3", n * 4)):
        ss = []
        for (x0, y0, x1, y1, w0, w1) in segs:
            r0, r1 = math.hypot(x0 - c, y0 - c), math.hypot(x1 - c, y1 - c)
            lim = reach_at(reach, math.atan2(y0 - c, x0 - c))
            if r0 >= lim:
                continue
            if r1 > lim and r1 > r0:
                t = (lim - r0) / (r1 - r0)
                x1, y1 = x0 + (x1 - x0) * t, y0 + (y1 - y0) * t
                w1 = w0 + (w1 - w0) * t
            ss.append((x0, y0, x1, y1, w0, w1))
        m = draw_segments(n, ss)
        m = np.maximum(m, np.exp(-(rr / 9) ** 2))  # the white-hot impact point
        pm = np.zeros((n, n))
        for val, outer, a in panes:
            if outer < reach_at(reach, a):
                pm = np.maximum(pm, val)
        out["fissure" + name] = np.clip(np.maximum(m, pm), 0, 1)
        gl = blur(m, 3) * 1.7 + blur(m, 11) * 1.0
        out["fissure_glow" + name] = np.clip(gl, 0, 1)
    return out


# 5. shards: four glass shards in a 2x2 sheet (translucent fill, bright edges, a glint line)
def shards(n=256):
    sheet = np.zeros((n * 2, n * 2, 4))
    g = np.random.default_rng(5)
    shapes = [
        [(0.1, 0.15), (0.9, 0.05), (0.62, 0.95)],
        [(0.2, 0.05), (0.85, 0.35), (0.7, 0.92), (0.12, 0.6)],
        [(0.05, 0.5), (0.55, 0.06), (0.95, 0.7)],
        [(0.3, 0.04), (0.92, 0.2), (0.58, 0.96), (0.08, 0.74)],
    ]
    for idx, poly in enumerate(shapes):
        y, x = np.mgrid[0:n, 0:n]
        u, v = (x + 0.5) / n, (y + 0.5) / n
        P = np.array(poly)
        inside = np.ones((n, n), bool)
        edge = np.full((n, n), 9.0)
        m = len(P)
        cxp, cyp = P[:, 0].mean(), P[:, 1].mean()
        for i in range(m):
            (x0, y0), (x1, y1) = P[i], P[(i + 1) % m]
            nx, ny = y1 - y0, -(x1 - x0)
            L = math.hypot(nx, ny)
            nx, ny = nx / L, ny / L
            sgn = 1 if ((cxp - x0) * nx + (cyp - y0) * ny) > 0 else -1
            d = ((u - x0) * nx + (v - y0) * ny) * sgn
            inside &= d >= 0
            ex, ey = x1 - x0, y1 - y0
            tt = np.clip(((u - x0) * ex + (v - y0) * ey) / (ex * ex + ey * ey), 0, 1)
            edge = np.minimum(edge, np.hypot(u - (x0 + tt * ex), v - (y0 + tt * ey)))
        e = np.exp(-(edge * n / 2.2) ** 2)
        fill = 0.28 + 0.25 * (1 - v) + 0.15 * u
        # a diagonal glint across the face
        gl = np.exp(-(((u - v) * 0.7 + 0.1 * idx - 0.05) * n / 10) ** 2) * 0.55
        a = np.where(inside, np.clip(fill + gl + e, 0, 1), 0) + np.where(~inside, e * 0.9, 0)
        a = np.clip(a, 0, 1)
        tile = white(a)
        oy, ox = (idx // 2) * n, (idx % 2) * n
        sheet[oy:oy + n, ox:ox + n] = tile
    return sheet


def half(a):
    return (a[0::2, 0::2] + a[1::2, 0::2] + a[0::2, 1::2] + a[1::2, 1::2]) / 4


if __name__ == "__main__":
    png(os.path.join(OUT, "fx_ring.png"), ring())
    png(os.path.join(OUT, "fx_glow.png"), glow())
    png(os.path.join(OUT, "fx_glint.png"), glint())
    png(os.path.join(OUT, "fx_shards.png"), shards())
    for k, m in fissure().items():
        if "glow" in k:
            m = half(m)  # soft, so half size is plenty
        png(os.path.join(OUT, "fx_" + k + ".png"), white(m))
    print("done")
