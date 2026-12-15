"""Shared helpers for builder E's monsters (jellyfish, octopus, beetle, wasp, scorpion, ant, armor, scarecrow)."""


def rsq(m, y0, y1, r, c, part, ch=1, rz=None, cz=0, cx=0):
    """Rounded square slab (cheap in parts): half-size r (x) / rz (z), corner chamfer ch (0-2), from y0..y1."""
    rz = r if rz is None else rz
    if ch <= 0:
        return m.box(cx - r, y0, cz - rz, cx + r, y1, cz + rz, c, part)
    m.box(cx - r + ch, y0, cz - rz, cx + r - ch, y1, cz + rz, c, part)
    m.box(cx - r, y0, cz - rz + ch, cx + r, y1, cz + rz - ch, c, part)
    for k in range(1, ch):
        m.box(cx - r + k, y0, cz - rz + ch - k, cx + r - k, y1, cz + rz - ch + k, c, part)
    return m


def top_y(m, x, z):
    ys = [y for (vx, y, vz) in m.v if vx == x and vz == z]
    return max(ys) if ys else None


def leg_path(m, pts, c, part, tip=None):
    """Chain of 1x1 voxel segments through points [(x,y,z), ...] (axis-aligned steps, cheap)."""
    for (a, b) in zip(pts, pts[1:]):
        m.box(a[0], a[1], a[2], b[0], a[1], a[2], c, part)   # x run
        m.box(b[0], a[1], a[2], b[0], a[1], b[2], c, part)   # z run
        m.box(b[0], a[1], b[2], b[0], b[1], b[2], c, part)   # y run
    if tip:
        x, y, z = pts[-1]
        m.box(x, y, z, x, y, z, tip, part)
    return m
