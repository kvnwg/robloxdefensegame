"""Shared helpers for group F (bosses) voxel monsters."""


def mirror_pivot(m, right, left, x, y, z):
    """Set a right-side pivot at corner x and the mirrored left pivot (-x + 1)."""
    m.pivot(right, x, y, z)
    m.pivot(left, -x + 1, y, z)


def speckle(m, x0, y0, z0, x1, y1, z1, c, step=5, only=None, seed=1):
    """Recolour a sparse, deterministic scatter of existing surface voxels in a box (moss, cracks, spots)."""
    exp = m.exposed()
    i = seed
    for k in sorted(exp):
        x, y, z = k
        if not (min(x0, x1) <= x <= max(x0, x1) and min(y0, y1) <= y <= max(y0, y1) and min(z0, z1) <= z <= max(z0, z1)):
            continue
        oc, p = m.v[k]
        if only is not None and oc != only:
            continue
        i = (i * 1103515245 + 12345) & 0x7fffffff
        if (i >> 8) % step == 0:
            m.v[k] = (c, p)


def bat_wing(m, part, x_root, x_tip, y_root, z, *, rise=0.7, peak=9, drop=4, scallop=4, membrane="#a8301e",
             bone="#7a2016", fingers=True):
    """Bat wing drawn on the right side (+X) in the x-y plane at depth z. Mirror it afterwards for the left wing.
    x_root..x_tip columns; the top edge climbs by `rise` per column up to `peak` above y_root; the bottom edge
    hangs `drop` below y_root at the root and rises toward the tip, scalloped every `scallop` columns."""
    n = x_tip - x_root
    for i in range(n + 1):
        x = x_root + i
        top = y_root + min(peak, round(i * rise))
        if i > n - 3:
            top = y_root + peak - (i - (n - 3))           # rounded tip
        t = i / max(1, n)
        bot = y_root - drop + round(t * (drop + peak * 0.55))
        if scallop and i % scallop in (scallop - 1, 0) and i not in (0, n):
            bot += 2                                          # scalloped trailing edge
        bot = min(bot, top)
        m.box(x, bot, z, x, top, z, membrane, part)
        m.box(x, top, z, x, top, z, bone, part)
        if fingers and scallop and i % scallop == 0 and 0 < i < n:
            m.box(x, bot, z, x, top, z, bone, part)


def _outer(m, view, a, b):
    """Key of the outermost voxel seen from `view` at 2D coords (a, b), or None."""
    if view in ("front", "back"):
        ks = [k for k in m.v if k[0] == a and k[1] == b]
        key = (lambda k: k[2]) if view == "front" else (lambda k: -k[2])
    elif view in ("left", "right"):          # a = z, b = y ; left = -X side
        ks = [k for k in m.v if k[2] == a and k[1] == b]
        key = (lambda k: k[0]) if view == "left" else (lambda k: -k[0])
    else:                                     # top: a = x, b = z
        ks = [k for k in m.v if k[0] == a and k[2] == b]
        key = lambda k: -k[1]
    return min(ks, key=key) if ks else None


def crack(m, view, pts, c, parts=None):
    """Paint an axis-aligned staircase polyline (list of 2D points in the view's coords) onto the outer surface."""
    for (a0, b0), (a1, b1) in zip(pts, pts[1:]):
        cells = []
        s = 1 if a1 >= a0 else -1
        cells += [(a, b0) for a in range(a0, a1 + s, s)]
        s = 1 if b1 >= b0 else -1
        cells += [(a1, b) for b in range(b0, b1 + s, s)]
        for a, b in cells:
            k = _outer(m, view, a, b)
            if k is None:
                continue
            oc, p = m.v[k]
            if parts is None or p in parts:
                m.v[k] = (c, p)


def slab(m, part, root, d, w, length, half_w, c, *, vein=None, taper=True):
    """Flat 1-voxel leaf/wing shape: from 3D `root` along unit-ish direction `d` for `length`, `half_w` wide across
    direction `w`. Elliptical outline (taper) or a rounded rectangle. Optional `vein` colour down the middle."""
    steps_u = int(length * 2) + 1
    for i in range(steps_u):
        u = i / 2
        t = u / length
        hw = half_w * (1 - (2 * t - 1) ** 2) ** 0.5 if taper else half_w
        hw = max(hw, 0.6)
        j = -hw
        while j <= hw + 1e-6:
            p = [root[k] + d[k] * u + w[k] * j for k in range(3)]
            m._set(round(p[0]), round(p[1]), round(p[2]), c, part)
            j += 0.5
    if vein:
        for i in range(int(length * 0.85) * 2):
            u = i / 2
            p = [root[k] + d[k] * u for k in range(3)]
            m._set(round(p[0]), round(p[1]), round(p[2]), vein, part)


def rbox(m, x0, y0, z0, x1, y1, z1, c, part, r=2):
    """Box with chamfered (staircase) edges and corners: few parts, reads as rounded."""
    for x in range(x0, x1 + 1):
        dx = max(0, x0 + r - x, x - (x1 - r))
        for y in range(y0, y1 + 1):
            dy = max(0, y0 + r - y, y - (y1 - r))
            for z in range(z0, z1 + 1):
                dz = max(0, z0 + r - z, z - (z1 - r))
                if dx + dy + dz <= r:
                    m._set(x, y, z, c, part)


def rows(m, part, z, spec, c, z1=None):
    """Draw a flat shape from rows: spec = [(y, x0, x1), ...] at depth z (..z1)."""
    for (y, a, b) in spec:
        m.box(a, y, z, b, y, z if z1 is None else z1, c, part)


def tube(m, part, pts, size, c):
    """Chunky tube through 3D waypoints: a cube of `size` (or per-point list of sizes) stamped every voxel along
    each segment. Keep segments axis-aligned or 45 degrees for few parts."""
    sizes = size if isinstance(size, (list, tuple)) else [size] * len(pts)
    for (a, sa), (b, sb) in zip(zip(pts, sizes), zip(pts[1:], sizes[1:])):
        n = int(max(abs(b[i] - a[i]) for i in range(3))) + 1
        for i in range(n):
            t = i / max(1, n - 1)
            p = [a[k] + (b[k] - a[k]) * t for k in range(3)]
            s = round(sa + (sb - sa) * t)
            lo = -(s // 2)
            for dx in range(lo, lo + s):
                for dy in range(lo, lo + s):
                    for dz in range(lo, lo + s):
                        m._set(round(p[0]) + dx, round(p[1]) + dy, round(p[2]) + dz, c, part)


def underside(m, parts, c, only=None):
    """Recolour voxels of `parts` that have nothing below them (bellies, suckers)."""
    for (x, y, z), (oc, p) in list(m.v.items()):
        if p in parts and (x, y - 1, z) not in m.v and (only is None or oc == only):
            m.v[(x, y, z)] = (c, p)
