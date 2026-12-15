"""Shared helpers for voxel-monster-builder C (slimes, elementals, undead)."""


def octo(m, y0, y1, h, c, color, part="UpperTorso", cx=0, cz=0, hz=None):
    """Chamfered square (octagon) slab: |x|<=h, |z|<=hz, corners cut by c. Cheap 'round' shape (few boxes)."""
    hz = h if hz is None else hz
    for x in range(-h, h + 1):
        for z in range(-hz, hz + 1):
            if abs(x) + abs(z) <= h + hz - c:
                for y in range(y0, y1 + 1):
                    m._set(cx + x, y, cz + z, color, part)
    return m


def blob(m, profile, color, part="UpperTorso", cz=0):
    """Stack of octagon slabs. profile = [(y0, y1, half, chamfer), ...]."""
    for (y0, y1, h, c) in profile:
        octo(m, y0, y1, h, c, color, part, cz=cz)
    return m


def front_z(m, x, y):
    zs = [k[2] for k in m.v if k[0] == x and k[1] == y]
    return min(zs) if zs else None


# CMonster used to carry its own multi-order box merging; that now lives in vox.Monster.greedy for every monster.
from vox import Monster


class CMonster(Monster):
    pass
