"""Shared helpers for voxel-monster-builder B (shroomling, treant, golem, ghost, mimic, slime_king, dragon, lich,
giant). Cheap rounded shapes: octagonal slabs merge into ~3 boxes per layer, far fewer parts than true spheres."""


def oct_slab(m, y0, y1, hx, hz, cut, c, part="UpperTorso", cz=0, cx=0):
    """Octagon prism centred on (cx, cz): x in cx-hx..cx+hx, z in cz-hz..cz+hz, corners cut by `cut`."""
    cut = max(0, min(cut, hx, hz))
    m.box(cx - hx + cut, y0, cz - hz, cx + hx - cut, y1, cz + hz, c, part)
    if cut:
        m.box(cx - hx, y0, cz - hz + cut, cx + hx, y1, cz + hz - cut, c, part)
    return m


def stack(m, layers, c, part="UpperTorso", cz=0, cx=0):
    """layers: list of (y0, y1, hx, hz, cut) octagon slabs."""
    for (y0, y1, hx, hz, cut) in layers:
        oct_slab(m, y0, y1, hx, hz, cut, c, part, cz, cx)
    return m


def eye(m, x0, y0, w, h, c="#1e1e2a", shine="#ffffff", shine_right=False):
    """Front-surface eye with a 1-voxel shine at its top corner."""
    m.face(x0, y0, x0 + w - 1, y0 + h - 1, c)
    if shine:
        sx = x0 + w - 1 if shine_right else x0
        m.face(sx, y0 + h - 1, sx, y0 + h - 1, shine)
    return m


PROFILE = (0.62, 0.86, 0.97, 1.0, 1.0, 0.95, 0.82, 0.6)


def lump(m, cx, y0, cz, rx, rz, h, c, part="UpperTorso", profile=PROFILE, cut_f=0.4):
    """Rounded blob made of `h` octagon slabs from y0 upward (radius follows `profile`). Cheap sphere stand-in."""
    for i in range(h):
        t = profile[min(len(profile) - 1, int(i * len(profile) / h))]
        hx, hz = max(1, round(rx * t)), max(1, round(rz * t))
        oct_slab(m, y0 + i, y0 + i, hx, hz, max(1, round(min(hx, hz) * cut_f)), c, part, cz, cx)
    return m


def round_slab(m, y0, y1, r, rz, c, part="UpperTorso", cx=0, cz=0):
    """12-sided slab of radius r (x) / rz (z) from 3 overlapping rectangles."""
    a, az = r, rz
    m.box(cx - round(a * 0.45), y0, cz - az, cx + round(a * 0.45), y1, cz + az, c, part)
    m.box(cx - round(a * 0.75), y0, cz - round(az * 0.75), cx + round(a * 0.75), y1, cz + round(az * 0.75), c, part)
    m.box(cx - a, y0, cz - round(az * 0.45), cx + a, y1, cz + round(az * 0.45), c, part)
    return m


def round_blob(m, layers, c, part="UpperTorso", cx=0, cz=0):
    """layers: list of (y0, y1, r, rz) round slabs."""
    for (y0, y1, r, rz) in layers:
        round_slab(m, y0, y1, r, rz, c, part, cx, cz)
    return m
