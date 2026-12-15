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


# ---------------------------------------------------------------------------------------------------------
# Better box merging. Monster.greedy() always grows +x, then +z, then +y from seeds in (y, z, x) order, and lets
# boxes swallow hidden voxels of other colours, which can fragment round bodies. CMonster tries every axis order
# (and with/without hidden wildcards) and keeps the result with the fewest boxes. Output format is unchanged.
import itertools
from vox import Monster


class CMonster(Monster):
    def _greedy_variant(self, order, wild, best_box=False):
        exp = self.exposed()
        left = dict(self.v)
        hidden = {k for k in left if k not in exp}
        a0, a1, a2 = order  # grow a0 first, then a1, then a2

        def ok(k, val):
            w = left.get(k)
            if w is None:
                return False
            return w == val or (wild and k in hidden and w[1] == val[1])

        def P(base, d):  # base + offsets along axes
            p = list(base)
            for ax, n in d:
                p[ax] += n
            return tuple(p)

        def grow(key, val, order):
            a0, a1, a2 = order
            start = list(key)
            while True:
                q = P(start, [(a0, -1)])
                if ok(q, val) and q in hidden:
                    start = list(q)
                else:
                    break
            n0 = 1
            while ok(P(start, [(a0, n0)]), val):
                n0 += 1
            n1 = 1
            while all(ok(P(start, [(a0, i), (a1, n1)]), val) for i in range(n0)):
                n1 += 1
            n2 = 1
            while all(ok(P(start, [(a0, i), (a1, j), (a2, n2)]), val) for i in range(n0) for j in range(n1)):
                n2 += 1
            size = [0, 0, 0]
            size[a0], size[a1], size[a2] = n0, n1, n2
            return start, size

        boxes = []
        seeds = sorted(exp, key=lambda k: (k[a2], k[a1], k[a0]))
        for key in seeds:
            if key not in left:
                continue
            val = left[key]
            if val[1] is None:
                continue
            if best_box:
                cands = [grow(key, val, o) for o in itertools.permutations((0, 1, 2))]
                start, size = max(cands, key=lambda c: c[1][0] * c[1][1] * c[1][2])
            else:
                start, size = grow(key, val, order)
            for i in range(size[0]):
                for j in range(size[1]):
                    for k in range(size[2]):
                        left.pop((start[0] + i, start[1] + j, start[2] + k), None)
            boxes.append((val[1], val[0], start[0], start[1], start[2], size[0], size[1], size[2]))
        return boxes

    def greedy(self):
        best = None
        for order in itertools.permutations((0, 1, 2)):
            for wild in (True, False):
                for bb in (False, True):
                    b = self._greedy_variant(order, wild, bb)
                    if best is None or len(b) < len(best):
                        best = b
        # safety: every visible voxel is covered exactly once by a box of its own colour and part
        cov = {}
        for (p, c, x, y, z, sx, sy, sz) in best:
            for i in range(sx):
                for j in range(sy):
                    for k in range(sz):
                        q = (x + i, y + j, z + k)
                        assert q not in cov and q in self.v, (self.name, q)
                        cov[q] = (c, p)
        for q in self.exposed():
            assert cov.get(q) == self.v[q], (self.name, "uncovered", q)
        return best
