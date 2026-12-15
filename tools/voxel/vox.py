"""Voxel monster toolkit.

Describe a monster with shapes in voxel units, then:
  - render() a preview PNG (as Roblox shows it, from the sheets' front-left angle) to compare with the concept art
  - to_lua() compact Luau data (greedy-merged boxes per body part and colour) for
    ServerStorage.MapTools.VoxelMonsterBuilder, which makes a model MonsterKitPrep can rig.

Axes: +Y up, the monster faces -Z (Roblox forward). Its RIGHT side is +X.
Body-part groups (MonsterKitPrep names): UpperTorso, LowerTorso, Head, LeftUpperArm, RightUpperArm,
LeftUpperLeg, RightUpperLeg, LeftWing, RightWing, Tail, LeftEar, RightEar, Antenna.
Hierarchy (in the built model): LowerTorso > (legs, Tail), UpperTorso > (Head, arms, wings), Head > (ears, Antenna).
"""
import itertools
import math

PARENT = {
    "LowerTorso": None, "UpperTorso": "LowerTorso", "Head": "UpperTorso",
    "LeftUpperArm": "UpperTorso", "RightUpperArm": "UpperTorso",
    "LeftWing": "UpperTorso", "RightWing": "UpperTorso",
    "LeftUpperLeg": "LowerTorso", "RightUpperLeg": "LowerTorso", "Tail": "LowerTorso",
    "LeftEar": "Head", "RightEar": "Head", "Antenna": "Head",
}
MIRROR = {"Left": "Right", "Right": "Left"}


def hexc(c):
    if isinstance(c, tuple):
        return c
    c = c.lstrip("#")
    return tuple(int(c[i:i + 2], 16) for i in (0, 2, 4))


def shade(c, f):
    r, g, b = hexc(c)
    return "#%02x%02x%02x" % tuple(max(0, min(255, int(v * f))) for v in (r, g, b))


def lua_value(v):
    """Python value -> Luau literal for the Kit table (Color3 for '#rrggbb' strings and RGB tuples)."""
    if isinstance(v, bool):
        return "true" if v else "false"
    if isinstance(v, (int, float)):
        return f"{v:g}"
    if isinstance(v, str):
        if v.startswith("#") and len(v) == 7:
            return f'Color3.fromHex("{v[1:]}")'
        return '"' + v.replace('"', '\\"') + '"'
    if isinstance(v, tuple) and len(v) == 3:
        return "Color3.fromRGB(%d, %d, %d)" % v
    if isinstance(v, (list, tuple)):
        return "{ " + ", ".join(lua_value(x) for x in v) + " }"
    if isinstance(v, dict):
        return "{ " + ", ".join(f"{k} = {lua_value(x)}" for k, x in v.items()) + " }"
    raise TypeError(v)


def mirror_part(p):
    for a, b in MIRROR.items():
        if p.startswith(a):
            return b + p[len(a):]
    return p


class Monster:
    def __init__(self, name, rig="Walk", height=5.0, boss=False, notes=""):
        self.name, self.rig, self.height, self.boss, self.notes = name, rig, height, boss, notes
        self.v = {}          # (x,y,z) -> (hex, part)
        self.pivots = {}     # part -> (x,y,z) in voxel units (corner coords)
        self.extra = {}      # extra kit options (Glow, Anims hint...)
        self.neon = set()    # colours drawn in Material.Neon (glowing eyes, lava, crystals)

    # ---------- shapes (all ranges inclusive) ----------
    def _set(self, x, y, z, c, part):
        self.v[(x, y, z)] = (c, part)

    def box(self, x0, y0, z0, x1, y1, z1, c, part="UpperTorso"):
        for x in range(min(x0, x1), max(x0, x1) + 1):
            for y in range(min(y0, y1), max(y0, y1) + 1):
                for z in range(min(z0, z1), max(z0, z1) + 1):
                    self._set(x, y, z, c, part)
        return self

    def ell(self, cx, cy, cz, rx, ry, rz, c, part="UpperTorso", y_min=None, y_max=None):
        for x in range(math.floor(cx - rx), math.ceil(cx + rx) + 1):
            for y in range(math.floor(cy - ry), math.ceil(cy + ry) + 1):
                if y_min is not None and y < y_min: continue
                if y_max is not None and y > y_max: continue
                for z in range(math.floor(cz - rz), math.ceil(cz + rz) + 1):
                    if ((x - cx) / rx) ** 2 + ((y - cy) / ry) ** 2 + ((z - cz) / rz) ** 2 <= 1.0:
                        self._set(x, y, z, c, part)
        return self

    def cyl(self, cx, cz, y0, y1, r, c, part="UpperTorso", rz=None):
        rz = rz or r
        for x in range(math.floor(cx - r), math.ceil(cx + r) + 1):
            for z in range(math.floor(cz - rz), math.ceil(cz + rz) + 1):
                if ((x - cx) / r) ** 2 + ((z - cz) / rz) ** 2 <= 1.0:
                    for y in range(y0, y1 + 1):
                        self._set(x, y, z, c, part)
        return self

    def cone(self, cx, cz, y0, y1, r0, r1, c, part="UpperTorso"):
        """Round cone / frustum along Y from radius r0 at y0 to r1 at y1."""
        for y in range(y0, y1 + 1):
            t = 0 if y1 == y0 else (y - y0) / (y1 - y0)
            r = r0 + (r1 - r0) * t
            if r <= 0.35:
                self._set(round(cx), y, round(cz), c, part)
                continue
            self.cyl(cx, cz, y, y, r, c, part)
        return self

    def line(self, a, b, c, part="UpperTorso", r=0):
        """Thick voxel line from a to b (3D), radius r (0 = single voxel)."""
        n = int(max(abs(b[i] - a[i]) for i in range(3))) + 1
        for i in range(n):
            t = i / max(1, n - 1)
            p = [a[k] + (b[k] - a[k]) * t for k in range(3)]
            if r <= 0:
                self._set(round(p[0]), round(p[1]), round(p[2]), c, part)
            else:
                self.ell(p[0], p[1], p[2], r + 0.01, r + 0.01, r + 0.01, c, part)
        return self

    def paint(self, x0, y0, z0, x1, y1, z1, c, only=None):
        """Recolour existing voxels in a box (optionally only those with colour `only`)."""
        for (x, y, z), (oc, p) in list(self.v.items()):
            if min(x0, x1) <= x <= max(x0, x1) and min(y0, y1) <= y <= max(y0, y1) and min(z0, z1) <= z <= max(z0, z1):
                if only is None or oc == only:
                    self.v[(x, y, z)] = (c, p)
        return self

    def face(self, x0, y0, x1, y1, c, depth=1, part=None):
        """Paint onto the front surface (lowest z per x,y column) - eyes, mouths, emblems."""
        for x in range(min(x0, x1), max(x0, x1) + 1):
            for y in range(min(y0, y1), max(y0, y1) + 1):
                zs = sorted(z for (vx, vy, z) in self.v if vx == x and vy == y)
                for z in zs[:depth]:
                    oc, p = self.v[(x, y, z)]
                    self.v[(x, y, z)] = (c, part or p)
        return self

    def carve(self, x0, y0, z0, x1, y1, z1):
        for x in range(min(x0, x1), max(x0, x1) + 1):
            for y in range(min(y0, y1), max(y0, y1) + 1):
                for z in range(min(z0, z1), max(z0, z1) + 1):
                    self.v.pop((x, y, z), None)
        return self

    def mirror_x(self, parts=None, about=0):
        """Copy voxels with x > about (right side, +X) to the left side, swapping Left/Right part names.
        Use symmetric centring: the model's centre line is between `about-0.5` and `about+0.5`... we use
        x -> 2*about - x (mirror about the voxel column `about`)."""
        for (x, y, z), (c, p) in list(self.v.items()):
            if parts and p not in parts:
                continue
            if x > about:
                self.v[(2 * about - x, y, z)] = (c, mirror_part(p))
        return self

    def pivot(self, part, x, y, z):
        self.pivots[part] = (x, y, z)
        return self

    def set_part(self, x0, y0, z0, x1, y1, z1, part):
        for k, (c, p) in list(self.v.items()):
            x, y, z = k
            if min(x0, x1) <= x <= max(x0, x1) and min(y0, y1) <= y <= max(y0, y1) and min(z0, z1) <= z <= max(z0, z1):
                self.v[k] = (c, part)
        return self

    # ---------- export ----------
    def main_color(self):
        """Most common visible colour that isn't Neon or near-black (death poof, enemy Color)."""
        import colorsys
        from collections import Counter
        neon = {c.lower() for c in (self.neon or ())}
        cnt = Counter()
        for k in self.exposed():
            c = self.v[k][0].lower()
            r, g, b = hexc(c)
            if c in neon or colorsys.rgb_to_hls(r / 255, g / 255, b / 255)[1] < 0.12:
                continue
            cnt[c] += 1
        return cnt.most_common(1)[0][0] if cnt else "#c8c8c8"

    def bounds(self):
        xs = [k[0] for k in self.v]; ys = [k[1] for k in self.v]; zs = [k[2] for k in self.v]
        return min(xs), min(ys), min(zs), max(xs), max(ys), max(zs)

    def exposed(self):
        """Voxels that can ever be seen: an empty neighbour, or a neighbour in another body part (parts move
        apart when animated, so joint faces count as visible)."""
        V = self.v
        out = set()
        for k, (_, p) in V.items():
            x, y, z = k
            for q in ((x + 1, y, z), (x - 1, y, z), (x, y + 1, z), (x, y - 1, z), (x, y, z + 1), (x, y, z - 1)):
                w = V.get(q)
                if w is None or w[1] != p:
                    out.add(k)
                    break
        return out

    def _greedy_variant(self, exp, order, wild, best_box):
        V = self.v
        left = dict(V)
        hidden = {k for k in left if k not in exp}

        def ok(k, val):
            w = left.get(k)
            if w is None:
                return False
            return w == val or (wild and k in hidden and w[1] == val[1])

        def grow(key, val, order):
            a0, a1, a2 = order
            start = list(key)
            while True:  # slide back over hidden voxels along the first axis
                q = list(start); q[a0] -= 1; q = tuple(q)
                if q in hidden and ok(q, val):
                    start = list(q)
                else:
                    break
            def at(i, j, k):
                p = list(start); p[a0] += i; p[a1] += j; p[a2] += k
                return tuple(p)
            n0 = 1
            while ok(at(n0, 0, 0), val):
                n0 += 1
            n1 = 1
            while all(ok(at(i, n1, 0), val) for i in range(n0)):
                n1 += 1
            n2 = 1
            while all(ok(at(i, j, n2), val) for i in range(n0) for j in range(n1)):
                n2 += 1
            size = [0, 0, 0]
            size[a0], size[a1], size[a2] = n0, n1, n2
            return tuple(start), size

        boxes = []
        a0, a1, a2 = order
        for key in sorted(exp, key=lambda k: (k[a2], k[a1], k[a0])):
            if key not in left:
                continue
            val = left[key]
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
        """Merge voxels into as few boxes as possible, per (part, colour). Tries every growth order, with and
        without letting boxes swallow hidden voxels of the same part (any colour: nobody can see them), and keeps
        the smallest result. Hidden voxels left over are dropped.
        Returns list of (part, colour, x, y, z, sx, sy, sz)."""
        if getattr(self, "_greedy_cache", None) and self._greedy_cache[0] == len(self.v):
            return self._greedy_cache[1]
        exp = self.exposed()
        best = None
        variants = [(o, w, False) for o in itertools.permutations((0, 1, 2)) for w in (True, False)]
        variants += [((0, 2, 1), True, True), ((1, 0, 2), True, True)]
        for order, wild, bb in variants:
            b = self._greedy_variant(exp, order, wild, bb)
            if best is None or len(b) < len(best):
                best = b
        # safety: every visible voxel is covered exactly once by a box of its own colour and part
        cov = {}
        for (p, c, x, y, z, sx, sy, sz) in best:
            for i in range(sx):
                for j in range(sy):
                    for k in range(sz):
                        q = (x + i, y + j, z + k)
                        assert q not in cov and q in self.v and self.v[q][1] == p, (self.name, q)
                        cov[q] = (c, p)
        for q in exp:
            assert cov.get(q) == self.v[q], (self.name, "uncovered", q)
        self._greedy_cache = (len(self.v), best)
        return best

    def flip_x(self):
        """Mirror the whole monster left <-> right about the same centre plane mirror_x uses (voxel column x ->
        -x, corner coordinate px -> 1 - px), swapping Left/Right part names and pivots."""
        self.v = {(-x, y, z): (c, mirror_part(p)) for (x, y, z), (c, p) in self.v.items()}
        self.pivots = {mirror_part(p): (1 - px, py, pz) for p, (px, py, pz) in self.pivots.items()}
        self._greedy_cache = None
        return self

    def check(self):
        parts = {p for (_, p) in self.v.values()}
        bad = [p for p in parts if p not in PARENT]
        assert not bad, f"{self.name}: unknown parts {bad}"
        for p in parts:
            if p not in self.pivots:
                # default pivot: centre-top of a leg/arm, centre of others
                pts = [k for k, (_, q) in self.v.items() if q == p]
                xs = [k[0] for k in pts]; ys = [k[1] for k in pts]; zs = [k[2] for k in pts]
                cx, cz = (min(xs) + max(xs) + 1) / 2, (min(zs) + max(zs) + 1) / 2
                if "Leg" in p or "Arm" in p or "Ear" in p or p == "Antenna":
                    cy = max(ys) + 1
                elif "Wing" in p or p == "Tail":
                    cy = (min(ys) + max(ys) + 1) / 2
                    # attach at the edge nearest the body centre
                    cx = min(xs) if "Right" in p else (max(xs) + 1 if "Left" in p else cx)
                    if p == "Tail": cz = min(zs)
                elif p == "Head":
                    cy = min(ys)
                elif p == "LowerTorso":
                    cy = (min(ys) + max(ys) + 1) / 2
                else:
                    cy = min(ys)
                self.pivots[p] = (cx, cy, cz)
        return parts

    def to_lua(self):
        parts = self.check()
        boxes = self.greedy()
        pal = []
        for b in boxes:
            if b[1] not in pal:
                pal.append(b[1])
        x0, y0, z0, x1, y1, z1 = self.bounds()
        out = []
        out.append(f"-- {self.name}: generated by tools/voxel (do not edit by hand). {len(self.v)} voxels, {len(boxes)} boxes.")
        out.append("return {")
        out.append(f'\tName = "{self.name}", Rig = "{self.rig}", Height = {self.height}, Boss = {str(self.boss).lower()},')
        out.append(f"\tBounds = {{ {x0}, {y0}, {z0}, {x1 + 1}, {y1 + 1}, {z1 + 1} }},")
        out.append("\tPalette = { " + ", ".join(f'"{c.lstrip("#")}"' for c in pal) + " },")
        out.append("\tPivots = {")
        for p in sorted(parts):
            px, py, pz = self.pivots[p]
            out.append(f"\t\t{p} = {{ {px:g}, {py:g}, {pz:g} }},")
        out.append("\t},")
        neon = sorted(pal.index(c) + 1 for c in pal if c.lower() in {n.lower() for n in (getattr(self, "neon", None) or ())})
        if neon:
            out.append("\tNeon = { " + ", ".join(str(i) for i in neon) + " }, -- palette entries drawn in Neon")
        if self.extra:
            out.append("\tKit = { " + ", ".join(f"{k} = {lua_value(v)}" for k, v in self.extra.items()) + " },")
        out.append("\t-- part, palette index, x, y, z, sizeX, sizeY, sizeZ (voxel corners)")
        out.append("\tBoxes = {")
        for (p, c, x, y, z, sx, sy, sz) in boxes:
            out.append(f'\t\t{{ "{p}", {pal.index(c) + 1}, {x}, {y}, {z}, {sx}, {sy}, {sz} }},')
        out.append("\t},")
        out.append("}")
        return "\n".join(out) + "\n", len(boxes)

    # ---------- preview ----------
    def render(self, path=None, size=300, yaw=32, pitch=24, **kw):
        """Preview as Roblox shows it, from the concept sheets' angle (front-left: the monster's LEFT side, -X,
        is the side face on the image's right). yaw=0 is straight front, yaw=180 from behind."""
        from render import render_voxels
        img = render_voxels(self.v, size=size, yaw=yaw, pitch=pitch, glow=getattr(self, "neon", None), **kw)
        if path:
            img.save(path)
        return img
