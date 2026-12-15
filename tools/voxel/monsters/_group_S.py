"""Helpers for the sea monsters (jellyfish, octopus, kraken): round slabs, smooth tubes, surface paint.
All shapes are drawn straight into a vox.Monster (m._set), inclusive ranges, x centred on cx, front = -Z."""
import math


def disk(m, cx, cz, y0, y1, r, c, part, rz=None, n=2.0):
    """Round slab from y0..y1: |dx/r|^n + |dz/rz|^n <= 1 (n = 2 circle, larger = squarer)."""
    rz = r if rz is None else rz
    for x in range(math.floor(cx - r), math.ceil(cx + r) + 1):
        for z in range(math.floor(cz - rz), math.ceil(cz + rz) + 1):
            if abs((x - cx) / r) ** n + abs((z - cz) / rz) ** n <= 1.0:
                for y in range(y0, y1 + 1):
                    m._set(x, y, z, c, part)
    return m


def stack(m, rows, c, part, cx=0, cz=0, n=2.0):
    """Stack of round slabs: rows = [(y0, y1, r) or (y0, y1, r, rz), ...]; c may be a function y -> colour."""
    for row in rows:
        y0, y1, r = row[:3]
        rz = row[3] if len(row) > 3 else None
        for y in range(y0, y1 + 1):
            disk(m, cx, cz, y, y, r, c(y) if callable(c) else c, part, rz, n)
    return m


def catmull(pts, step=0.25):
    """Dense points along a Catmull-Rom spline through pts (3D)."""
    P = [pts[0]] + list(pts) + [pts[-1]]
    out = []
    for i in range(1, len(P) - 2):
        p0, p1, p2, p3 = P[i - 1], P[i], P[i + 1], P[i + 2]
        seg = max(abs(p2[k] - p1[k]) for k in range(3))
        n = max(1, int(seg / step))
        for j in range(n):
            t = j / n
            t2, t3 = t * t, t * t * t
            out.append(tuple(0.5 * (2 * p1[k] + (-p0[k] + p2[k]) * t + (2 * p0[k] - 5 * p1[k] + 4 * p2[k] - p3[k]) * t2
                                    + (-p0[k] + 3 * p1[k] - 3 * p2[k] + p3[k]) * t3) for k in range(3)))
    out.append(tuple(pts[-1]))
    return out


def tube(m, pts, r0, r1, c, part, step=0.3, rz_f=1.0, ry_f=1.0, smooth=True):
    """Round tube along a smooth spline through pts, radius r0 at the root easing to r1 at the tip.
    rz_f / ry_f squash the stamped balls (flatter tentacles: ry_f < 1). Returns the path [(x,y,z,r)]."""
    path = catmull(pts, step) if smooth else pts
    L = [0.0]
    for a, b in zip(path, path[1:]):
        L.append(L[-1] + math.dist(a, b))
    tot = L[-1] or 1.0
    out = []
    for p, l in zip(path, L):
        r = r0 + (r1 - r0) * (l / tot)
        out.append((p[0], p[1], p[2], r))
        R = r + 0.01
        cx, cy, cz = p
        for x in range(math.floor(cx - R), math.ceil(cx + R) + 1):
            for y in range(math.floor(cy - R * ry_f), math.ceil(cy + R * ry_f) + 1):
                for z in range(math.floor(cz - R * rz_f), math.ceil(cz + R * rz_f) + 1):
                    if ((x - cx) / R) ** 2 + ((y - cy) / (R * ry_f)) ** 2 + ((z - cz) / (R * rz_f)) ** 2 <= 1.0:
                        m._set(x, y, z, c, part)
    return out


def front(m, x, y):
    """z of the frontmost voxel in column (x, y), or None."""
    zs = [k[2] for k in m.v if k[0] == x and k[1] == y]
    return min(zs) if zs else None


def top(m, x, z):
    ys = [k[1] for k in m.v if k[0] == x and k[2] == z]
    return max(ys) if ys else None


def recolor(m, pred, c):
    """Recolour every voxel for which pred(x, y, z, colour, part) is true."""
    for k, (oc, p) in list(m.v.items()):
        if pred(k[0], k[1], k[2], oc, p):
            m.v[k] = (c, p)
    return m


def sweep(m, pts, ws, c, part, step=0.2, hs=None, ds=None):
    """Square-section tube: axis-aligned blocks swept along a smooth spline through pts (voxel centres).
    ws = width (x) per control point, hs = height (y), ds = depth (z); integers interpolated along the path and
    rounded (defaults: hs = ds = ws). Blocks of even size lean towards +. Returns the voxels it set."""
    hs = hs or ws
    ds = ds or ws
    P = [pts[0]] + list(pts) + [pts[-1]]
    got = set()

    def put(p, w, h, d):
        cx, cy, cz = (round(p[0]), round(p[1]), round(p[2]))
        sz = [max(1, int(round(w))), max(1, int(round(h))), max(1, int(round(d)))]
        lo = [cx - (sz[0] - 1) // 2, cy - (sz[1] - 1) // 2, cz - (sz[2] - 1) // 2]
        for x in range(lo[0], lo[0] + sz[0]):
            for y in range(lo[1], lo[1] + sz[1]):
                for z in range(lo[2], lo[2] + sz[2]):
                    m._set(x, y, z, c, part)
                    got.add((x, y, z))

    for i in range(1, len(P) - 2):
        p0, p1, p2, p3 = P[i - 1], P[i], P[i + 1], P[i + 2]
        seg = max(abs(p2[k] - p1[k]) for k in range(3))
        n = max(1, int(seg / step))
        for j in range(n + (1 if i == len(P) - 3 else 0)):
            t = j / n
            t2, t3 = t * t, t * t * t
            p = tuple(0.5 * (2 * p1[k] + (-p0[k] + p2[k]) * t + (2 * p0[k] - 5 * p1[k] + 4 * p2[k] - p3[k]) * t2
                             + (-p0[k] + 3 * p1[k] - 3 * p2[k] + p3[k]) * t3) for k in range(3))
            a = i - 1
            put(p, ws[a] + (ws[a + 1] - ws[a]) * t, hs[a] + (hs[a + 1] - hs[a]) * t, ds[a] + (ds[a + 1] - ds[a]) * t)
    return got


def belly(m, vox, c, only=None):
    """Recolour the voxels in `vox` that have nothing below them (tentacle undersides, suckers)."""
    for k in vox:
        if k in m.v and (k[0], k[1] - 1, k[2]) not in m.v and (only is None or m.v[k][0] == only):
            m.v[k] = (c, m.v[k][1])
    return m


def chain(m, pts, ws, c, part, hs=None, ds=None, step=0.1):
    """Like sweep, but the spline is snapped to whole voxels and every block is centred (sizes rounded to odd
    numbers), so long runs merge into few boxes. ws/hs/ds = sizes per control point (x, y, z)."""
    hs = hs or ws
    ds = ds or ws
    P = [pts[0]] + list(pts) + [pts[-1]]
    got = set()
    last = None

    def odd(v):
        return max(1, 2 * int(math.floor(v / 2.0)) + 1)

    for i in range(1, len(P) - 2):
        p0, p1, p2, p3 = P[i - 1], P[i], P[i + 1], P[i + 2]
        seg = max(abs(p2[k] - p1[k]) for k in range(3))
        n = max(1, int(seg / step))
        for j in range(n + (1 if i == len(P) - 3 else 0)):
            t = j / n
            t2, t3 = t * t, t * t * t
            p = tuple(0.5 * (2 * p1[k] + (-p0[k] + p2[k]) * t + (2 * p0[k] - 5 * p1[k] + 4 * p2[k] - p3[k]) * t2
                             + (-p0[k] + 3 * p1[k] - 3 * p2[k] + p3[k]) * t3) for k in range(3))
            a = i - 1
            q = tuple(int(math.floor(v + 0.5)) for v in p)
            sz = (odd(ws[a] + (ws[a + 1] - ws[a]) * t + 0.5), odd(hs[a] + (hs[a + 1] - hs[a]) * t + 0.5),
                  odd(ds[a] + (ds[a + 1] - ds[a]) * t + 0.5))
            if (q, sz) == last:
                continue
            last = (q, sz)
            h = [s // 2 for s in sz]
            for x in range(q[0] - h[0], q[0] + h[0] + 1):
                for y in range(q[1] - h[1], q[1] + h[1] + 1):
                    for z in range(q[2] - h[2], q[2] + h[2] + 1):
                        old = m.v.get((x, y, z))
                        if old and old[1] not in (part, "LowerTorso") and (x, y, z) not in got:
                            chain.clashes.append((part, old[1], (x, y, z)))
                        m._set(x, y, z, c, part)
                        got.add((x, y, z))
    return got


chain.clashes = []
