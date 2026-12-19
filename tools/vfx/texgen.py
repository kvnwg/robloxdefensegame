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


# 4. fissures: bold angular cracks of light from the impact point, in three growth stages (same cracks, longer each
# stage). Drawn as a crisp core (fissure*.png) and a wide soft glow (fissure_glow*.png), tinted in game.
def fissure(n=1024, seed=11):
    g = np.random.default_rng(seed)
    cx, cy = n / 2, n / 2
    segs = []  # (x0,y0,x1,y1,w0,w1, dist along from the centre)
    k = 7
    base = g.uniform(0, 2 * math.pi)
    def walk(x, y, ang, length, w_start, w_end, dist0, depth):
        steps = max(2, int(length / 34))
        a = ang
        done = 0
        pts = [(x, y)]
        for i in range(steps):
            # zig-zag: alternate turns, the way lightning and broken glass run
            a = ang + (0.42 if i % 2 == 0 else -0.42) * g.uniform(0.35, 1.0)
            L = length / steps * g.uniform(0.75, 1.25)
            nx, ny = x + math.cos(a) * L, y + math.sin(a) * L
            t0, t1 = done / length, min(1, (done + L) / length)
            segs.append((x, y, nx, ny, w_start + (w_end - w_start) * t0, w_start + (w_end - w_start) * t1, dist0 + done))
            if depth < 2 and i > 0 and g.random() < (0.55 if depth == 0 else 0.3):
                side = g.choice([-1, 1])
                walk(nx, ny, ang + side * g.uniform(0.45, 0.85), length * g.uniform(0.25, 0.45) * (1 - t1 * 0.5),
                    max(1.6, (w_start + (w_end - w_start) * t1) * 0.55), 1.2, dist0 + done + L, depth + 1)
            x, y = nx, ny
            done += L
            pts.append((x, y))
        return pts
    spokes = []
    for i in range(k):
        ang = base + i * 2 * math.pi / k + g.uniform(-0.25, 0.25)
        length = n * g.uniform(0.5, 0.78)
        spokes.append(walk(cx, cy, ang, length, 15, 2.0, 0, 0))
    # two broken rings round the impact (only some gaps bridged)
    for ringR in (95, 230):
        for i in range(k):
            if g.random() < 0.45:
                continue
            a, b = spokes[i], spokes[(i + 1) % k]
            def at(pts, R):
                for j in range(len(pts) - 1):
                    if math.hypot(pts[j + 1][0] - cx, pts[j + 1][1] - cy) >= R:
                        return pts[j + 1]
                return pts[-1]
            p, q = at(a, ringR), at(b, ringR)
            mx, my = (p[0] + q[0]) / 2 + g.normal(0, 10), (p[1] + q[1]) / 2 + g.normal(0, 10)
            w = 4.5 if ringR < 150 else 2.8
            segs.append((p[0], p[1], mx, my, w, w * 0.7, ringR))
            segs.append((mx, my, q[0], q[1], w * 0.7, w, ringR))
    out = {}
    yy, xx = np.mgrid[0:n, 0:n]
    rr = np.hypot(xx - cx, yy - cy)
    for name, reach in (("1", n * 0.13), ("2", n * 0.3), ("3", n * 2)):
        ss = []
        for (x0, y0, x1, y1, w0, w1, d) in segs:
            if d >= reach:
                continue
            seg_len = math.hypot(x1 - x0, y1 - y0)
            if d + seg_len > reach and seg_len > 0:
                f = (reach - d) / seg_len
                x1, y1 = x0 + (x1 - x0) * f, y0 + (y1 - y0) * f
                w1 = w0 + (w1 - w0) * f
            ss.append((x0, y0, x1, y1, w0, w1))
        m = draw_segments(n, ss)
        m = np.maximum(m, np.exp(-(rr / 16) ** 2))  # the white-hot impact point
        out["fissure" + name] = m
        gl = blur(m, 10) * 3.0 + blur(m, 28) * 2.2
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
