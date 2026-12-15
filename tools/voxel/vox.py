"""Voxel monster toolkit.

Describe a monster with shapes in voxel units, then:
  - render() a preview PNG (isometric, front-right view) to compare with the concept art
  - to_lua() compact Luau data (greedy-merged boxes per body part and colour) for
    ServerStorage.MapTools.VoxelMonsterBuilder, which makes a model MonsterKitPrep can rig.

Axes: +Y up, the monster faces -Z (Roblox forward). Its RIGHT side is +X.
Body-part groups (MonsterKitPrep names): UpperTorso, LowerTorso, Head, LeftUpperArm, RightUpperArm,
LeftUpperLeg, RightUpperLeg, LeftWing, RightWing, Tail, LeftEar, RightEar, Antenna.
Hierarchy (in the built model): LowerTorso > (legs, Tail), UpperTorso > (Head, arms, wings), Head > (ears, Antenna).
"""
import math
from PIL import Image, ImageDraw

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
    def bounds(self):
        xs = [k[0] for k in self.v]; ys = [k[1] for k in self.v]; zs = [k[2] for k in self.v]
        return min(xs), min(ys), min(zs), max(xs), max(ys), max(zs)

    def exposed(self):
        V = self.v
        return {k for k in V if any((k[0] + dx, k[1] + dy, k[2] + dz) not in V
                for dx, dy, dz in ((1,0,0),(-1,0,0),(0,1,0),(0,-1,0),(0,0,1),(0,0,-1)))}

    def greedy(self):
        """Merge voxels into boxes per (part, colour). Hidden voxels (no open face) are wildcards: they join any
        box of the same part, and hidden voxels left over are dropped (nobody can see them).
        Returns list of (part, colour, x, y, z, sx, sy, sz)."""
        exp = self.exposed()
        left = dict(self.v)
        hidden = {k for k in left if k not in exp}

        def ok(k, val):
            w = left.get(k)
            if w is None:
                return False
            return w == val or (k in hidden and w[1] == val[1])

        boxes = []
        # biggest-first seeds: try seeds in scan order, visible voxels only
        for key in sorted(exp, key=lambda k: (k[1], k[2], k[0])):
            if key not in left or key in hidden:
                continue
            val = left[key]
            x, y, z = key
            # grow +x, then +z, then +y; also allow growing backwards in x/z first for better boxes
            x0 = x
            while ok((x0 - 1, y, z), val) and (x0 - 1, y, z) in hidden:
                x0 -= 1
            sx = x - x0 + 1
            while ok((x0 + sx, y, z), val):
                sx += 1
            sz = 1
            while all(ok((x0 + i, y, z + sz), val) for i in range(sx)):
                sz += 1
            sy = 1
            while all(ok((x0 + i, y + sy, z + k), val) for i in range(sx) for k in range(sz)):
                sy += 1
            for i in range(sx):
                for j in range(sy):
                    for k in range(sz):
                        left.pop((x0 + i, y + j, z + k), None)
            boxes.append((val[1], val[0], x0, y, z, sx, sy, sz))
        return boxes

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
        if self.extra:
            out.append("\tKit = { " + ", ".join(f"{k} = {v}" for k, v in self.extra.items()) + " },")
        out.append("\t-- part, palette index, x, y, z, sizeX, sizeY, sizeZ (voxel corners)")
        out.append("\tBoxes = {")
        for (p, c, x, y, z, sx, sy, sz) in boxes:
            out.append(f'\t\t{{ "{p}", {pal.index(c) + 1}, {x}, {y}, {z}, {sx}, {sy}, {sz} }},')
        out.append("\t},")
        out.append("}")
        return "\n".join(out) + "\n", len(boxes)

    # ---------- preview ----------
    def render(self, path=None, size=300, yaw=-25, pitch=25, bg=(245, 228, 205)):
        """Preview from the front, turned by `yaw` degrees (negative = see the monster's left side, like the
        concept sheets), looking down by `pitch` degrees."""
        if not self.v:
            raise ValueError("empty")
        V = self.v
        a, p = math.radians(yaw), math.radians(pitch)
        # camera forward (from camera toward the model): front view looks toward +Z
        fx, fz = math.sin(a), math.cos(a)
        fwd = (fx * math.cos(p), -math.sin(p), fz * math.cos(p))
        right = (math.cos(a), 0.0, -math.sin(a))
        up = (right[1] * fwd[2] - right[2] * fwd[1], right[2] * fwd[0] - right[0] * fwd[2], right[0] * fwd[1] - right[1] * fwd[0])
        up = tuple(-u for u in up) if up[1] < 0 else up
        dot = lambda u, w: u[0] * w[0] + u[1] * w[1] + u[2] * w[2]
        x0, y0, z0, x1, y1, z1 = self.bounds()
        span = max(x1 - x0, y1 - y0, z1 - z0) + 1
        s = size * 0.62 / span
        cx, cy, cz = (x0 + x1 + 1) / 2, (y0 + y1 + 1) / 2, (z0 + z1 + 1) / 2
        def P(x, y, z):
            q = (x - cx, y - cy, z - cz)
            return (size / 2 + dot(q, right) * s, size / 2 - dot(q, up) * s)
        faces = []  # normal, light, corner fn
        light = {(0, 1, 0): 1.0, (0, 0, -1): 0.88, (-1, 0, 0): 0.76, (1, 0, 0): 0.76, (0, 0, 1): 0.7, (0, -1, 0): 0.5}
        vis = [n for n in light if dot(n, fwd) < -1e-6]
        img = Image.new("RGB", (size, size), bg)
        d = ImageDraw.Draw(img)
        # ground shadow
        sh = [P(x, y0, z) for x in (x0 - 1, x1 + 2) for z in (z0 - 1, z1 + 2)]
        d.ellipse([min(q[0] for q in sh), min(q[1] for q in sh), max(q[0] for q in sh), max(q[1] for q in sh)], fill=(220, 200, 178))
        for k in sorted(V, key=lambda k: -dot((k[0] + .5, k[1] + .5, k[2] + .5), fwd)):
            x, y, z = k
            c = V[k][0]
            for n in vis:
                if (x + n[0], y + n[1], z + n[2]) in V:
                    continue
                if n == (0, 1, 0): q = [(x, y+1, z), (x+1, y+1, z), (x+1, y+1, z+1), (x, y+1, z+1)]
                elif n == (0, -1, 0): q = [(x, y, z), (x+1, y, z), (x+1, y, z+1), (x, y, z+1)]
                elif n == (0, 0, -1): q = [(x, y, z), (x+1, y, z), (x+1, y+1, z), (x, y+1, z)]
                elif n == (0, 0, 1): q = [(x, y, z+1), (x+1, y, z+1), (x+1, y+1, z+1), (x, y+1, z+1)]
                elif n == (1, 0, 0): q = [(x+1, y, z), (x+1, y, z+1), (x+1, y+1, z+1), (x+1, y+1, z)]
                else: q = [(x, y, z), (x, y, z+1), (x, y+1, z+1), (x, y+1, z)]
                d.polygon([P(*t) for t in q], fill=shade(c, light[n]))
        if path:
            img.save(path)
        return img
