"""Shared helpers for voxel-monster-builder D (wolf, boar, cave_bear, giant_rat, serpent, pudge_demon, gazer,
hellhound, crab, fishfolk)."""


def legs4(m, *, x0, x1, front_z, back_z, depth, top, color, paw=None, paw_h=1, paw_fwd=0):
    """Four legs (right side drawn, mirrored by the caller). front legs = arms, back legs = legs.
    Legs span y 0..top-1, x x0..x1, z from front_z / back_z for `depth` voxels. Sets pivots for all four."""
    for part, z0 in (("RightUpperArm", front_z), ("RightUpperLeg", back_z)):
        m.box(x0, 0, z0, x1, top - 1, z0 + depth - 1, color, part)
        if paw:
            m.box(x0, 0, z0 - paw_fwd, x1, paw_h - 1, z0 + depth - 1, paw, part)
        cx = (x0 + x1 + 1) / 2
        cz = z0 + depth / 2
        m.pivot(part, cx, top, cz)
        m.pivot(part.replace("Right", "Left"), -cx + 1, top, cz)


def eye(m, x, y, w, h, white, pupil, px=None, py=None, pw=1, ph=1):
    """Eye on the front surface: white block then a pupil block (default bottom-inner corner)."""
    m.face(x, y, x + w - 1, y + h - 1, white)
    if pupil:
        px = x if px is None else px
        py = y if py is None else py
        m.face(px, py, px + pw - 1, py + ph - 1, pupil)


def octo(m, cx, cz, y0, y1, r, c, part, rz=None):
    """Chunky rounded slab: three overlapping boxes (cheap in parts compared to a true circle)."""
    rz = rz or r
    a, b = round(r * 0.45), round(r * 0.8)
    az, bz = round(rz * 0.45), round(rz * 0.8)
    m.box(cx - r, y0, cz - az, cx + r, y1, cz + az, c, part)
    m.box(cx - b, y0, cz - bz, cx + b, y1, cz + bz, c, part)
    m.box(cx - a, y0, cz - rz, cx + a, y1, cz + rz, c, part)
