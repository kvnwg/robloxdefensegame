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
