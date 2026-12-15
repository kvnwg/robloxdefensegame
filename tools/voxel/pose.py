"""Pose simulator: checks a voxel monster's rig the way the game will move it, without Studio.

It rebuilds what VoxelMonsterBuilder + MonsterKitPrep make (one bone per body-part group at its pivot, R15-named
Motor6Ds: HumanoidRootPart -Root-> LowerTorso -Waist-> UpperTorso -> Head / arms / wings, LowerTorso -> legs / tail,
Head -> ears / antenna) and applies EnemyAnimController's procedural joint math (Body bob per rig kind, Swing for
arms and legs, the hit lunge with the arm chop, Nod, Flap, Sway). Then it draws the posed voxels.

    python3 tools/voxel/pose.py goblin wolf --out DIR      # pose strip per monster (+ walk GIF with --gif)

Poses in the strip: rest, walk (left foot forward), walk (right foot forward), hit (attack peak), walk from the
side, wings up/down + tail swayed. A good rig: limbs swing from shoulders / hips (no detaching, no limb sweeping
through the body), the head nods on the neck, wings hinge at the back, nothing pops apart in the attack.
"""
import importlib, math, os, sys
from PIL import Image, ImageDraw

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
from vox import PARENT  # noqa: E402
from render import camera, _rgb, BG  # noqa: E402

TAU = math.pi * 2
# EnemyAnimController / MonsterKitPrep constants
LUNGE_PITCH = 0.32
FLOAT_LIFT = 0.2  # studs a Float rig always hovers above its rest height
ATTACK_ARM = 1.9
EXTRA = [("Wing", "Flap", 0.55), ("Tail", "Sway", 0.35), ("Ear", "Sway", 0.12), ("Antenna", "Sway", 0.2)]
R15 = {"UpperTorso", "LowerTorso", "Head", "LeftUpperArm", "RightUpperArm", "LeftUpperLeg", "RightUpperLeg"}


# ---------- tiny CFrame math (3x3 rotation + translation) ----------
def mat_mul(a, b):
    return [[sum(a[i][k] * b[k][j] for k in range(3)) for j in range(3)] for i in range(3)]


def mat_vec(a, v):
    return (a[0][0] * v[0] + a[0][1] * v[1] + a[0][2] * v[2],
            a[1][0] * v[0] + a[1][1] * v[1] + a[1][2] * v[2],
            a[2][0] * v[0] + a[2][1] * v[1] + a[2][2] * v[2])


I3 = [[1, 0, 0], [0, 1, 0], [0, 0, 1]]


def rx(t):
    c, s = math.cos(t), math.sin(t)
    return [[1, 0, 0], [0, c, -s], [0, s, c]]


def ry(t):
    c, s = math.cos(t), math.sin(t)
    return [[c, 0, s], [0, 1, 0], [-s, 0, c]]


def rz(t):
    c, s = math.cos(t), math.sin(t)
    return [[c, -s, 0], [s, c, 0], [0, 0, 1]]


def angles(x, y, z):  # Roblox CFrame.Angles(rx, ry, rz) = Rx * Ry * Rz
    return mat_mul(mat_mul(rx(x), ry(y)), rz(z))


class CF:
    def __init__(self, r=None, p=(0, 0, 0)):
        self.r = r or I3
        self.p = tuple(p)

    def __mul__(self, o):
        return CF(mat_mul(self.r, o.r), tuple(a + b for a, b in zip(mat_vec(self.r, o.p), self.p)))

    def point(self, v):
        q = mat_vec(self.r, v)
        return (q[0] + self.p[0], q[1] + self.p[1], q[2] + self.p[2])


def T(x, y, z):
    return CF(I3, (x, y, z))


def R(x=0, y=0, z=0):
    return CF(angles(x, y, z))


# ---------- rig ----------
def extra_of(name):
    for e in EXTRA:
        if e[0] in name:
            return e
    return None


JOINT_NAME = {"UpperTorso": "Waist", "Head": "Neck", "LeftUpperArm": "LeftShoulder", "RightUpperArm": "RightShoulder",
              "LeftUpperLeg": "LeftHip", "RightUpperLeg": "RightHip"}


def hit_curve(u):
    """EnemyAnimController.hitCurve: (body lunge, joint swing) at u = 0..1 of the hit."""
    if u < 0.2:
        k = math.sin(u / 0.2 * math.pi / 2)
        return -0.15 * k, -0.3 * k
    if u < 0.4:
        k = (u - 0.2) / 0.2
        k = 1 - (1 - k) * (1 - k)
        return -0.15 + 1.15 * k, -0.3 + 1.3 * k
    k = (u - 0.4) / 0.6
    k = 1 - k * k * (3 - 2 * k)
    return k, k


class Rig:
    """Bones and Motor6Ds as MonsterKitPrep makes them (voxel units, model centred like VoxelMonsterBuilder), with the
    monster's kit options (m.extra, tools/voxel/kits.py) applied the same way."""

    def __init__(self, m):
        m.check()
        self.m = m
        x0, y0, z0, x1, y1, z1 = m.bounds()
        self.cx, self.cz = (x0 + x1 + 1) / 2, (z0 + z1 + 1) / 2
        self.height_vox = y1 + 1 - y0
        kit = getattr(m, "extra", {}) or {}
        self.kit_height = float(kit.get("Height", m.height))
        self.studs_per_vox = self.kit_height / self.height_vox
        parts_with_vox = {p for (_, p) in m.v.values()}
        need = set()
        for p in parts_with_vox:
            q = p
            while q:
                need.add(q)
                q = PARENT[q]
        for p in m.pivots:
            need.add(p)
        self.groups = need
        self.bone = {}
        for g in need:
            if g in m.pivots:
                self.bone[g] = tuple(m.pivots[g])
            else:
                self.bone[g] = (self.cx, y0, self.cz)
        self.swing = float(kit.get("Swing", 0.5))
        self.arm_swing = float(kit.get("ArmSwing", 0.4))
        joints = kit.get("Joints", {}) or {}
        lower = "LowerTorso" if "LowerTorso" in need else None
        upper = "UpperTorso" if "UpperTorso" in need else None
        self.root = lower or upper
        self.parent = {}
        self.anim = {}
        PROC = {
            "Head": dict(Anim="Nod", Amp=0.08),
            "LeftUpperArm": dict(Anim="Swing", Amp=self.arm_swing, Ph=0), "RightUpperArm": dict(Anim="Swing", Amp=self.arm_swing, Ph=math.pi),
            "LeftUpperLeg": dict(Anim="Swing", Amp=self.swing, Ph=math.pi), "RightUpperLeg": dict(Anim="Swing", Amp=self.swing, Ph=0),
        }
        # MonsterKitPrep: chop from opts.Chop for upper arms, then opts.Joints overrides; EnemyAnimController: Shoulder
        # joints without Chop chop ATTACK_ARM
        root_anim = dict(Anim="Body", Amp=float(kit.get("Bob", 0.12)))
        root_anim.update(joints.get("Root", {}))
        self.body_anim = root_anim
        for g in need:
            if g == self.root:
                continue
            if g == upper and lower:
                par = lower
            else:
                par = PARENT[g]
                while par and par not in need:
                    par = PARENT[par]
                if par == lower and upper and not ("Leg" in g or "Foot" in g or "Tail" in g):
                    par = upper
            self.parent[g] = par or self.root
            a = dict(PROC[g]) if g in PROC else None
            ex = extra_of(g)
            if not a and ex and g not in R15:
                a = dict(Anim=ex[1], Amp=ex[2], Ph=0.3)
                if ex[1] == "Flap":
                    a["Freq"] = 9
                    a["Dir"] = -1 if self.bone[g][0] - self.cx < 0 else 1
            if "Chop" in kit and g in ("LeftUpperArm", "RightUpperArm"):
                a = dict(a or {}); a["Chop"] = kit["Chop"]
            if g in joints:
                a = dict(a or {}); a.update(joints[g])
            if a is not None:
                a.setdefault("Amp", 0.5); a.setdefault("Ph", 0); a.setdefault("Dir", 1)
                if "Chop" not in a and "Shoulder" in JOINT_NAME.get(g, ""):
                    a["Chop"] = ATTACK_ARM
                self.anim[g] = a
        self.order = []  # parents before children
        seen = set()

        def visit(g):
            if g in seen:
                return
            if g in self.parent:
                visit(self.parent[g])
            seen.add(g)
            self.order.append(g)
        for g in sorted(need):
            visit(g)

    # body pose (EnemyAnimController bodyPose), translation converted from studs to voxels (enemy Size 1)
    def body(self, w, tt, move, lunge, heavy=False, phase=0.0):
        kind = self.m.rig
        j = self.body_anim
        s = 1.0 / self.studs_per_vox
        amp = j["Amp"]
        if kind == "Walk":
            step = abs(math.sin(w))
            breathe = math.sin(tt * 2) * 0.03
            if heavy:
                bob = (1 - (1 - step) ** 2) * amp * 1.6 * move
                cf = T(0, (bob + breathe) * s, 0) * R(-j.get("Lean", 0.06) * move, 0, math.sin(w) * j.get("Roll", 0.05) * move)
            else:
                cf = T(0, (step * amp * move + breathe) * s, 0) * R(-j.get("Lean", 0.04) * move, 0, math.sin(w) * j.get("Roll", 0.09) * move)
        elif kind == "Hop":
            air = math.sin(phase * math.pi)
            cf = T(0, air * amp * move * s, 0) * R((phase - 0.5) * 0.3 * move, 0, 0)
        elif kind == "Fly":
            cf = T(0, math.sin(tt * 2.2) * 0.35 * s, 0) * R(math.sin(tt * 1.7) * 0.06 - 0.12 * move, 0, math.sin(tt * 1.3) * 0.08)
        elif kind == "Float":
            cf = T(0, (FLOAT_LIFT + (0.5 + 0.5 * math.sin(tt * 1.6)) * 0.45) * s, 0) * R(-0.12 * move, 0, math.sin(tt * 1.1) * 0.1)
        elif kind == "Slither":
            cf = T(0, abs(math.sin(tt * 5)) * amp * s, 0) * R(0, math.sin(tt * 5 + 1.2) * 0.15 * (0.35 + 0.65 * move), 0)
        else:
            cf = CF()
        if lunge != 0:
            cf = cf * T(0, 0, -0.35 * lunge * s) * R(-j.get("LungePitch", LUNGE_PITCH) * lunge, 0, 0)
        return cf

    def joint(self, a, w, tt, move, chop):
        k = a["Anim"]
        x = CF()
        if k == "Swing":
            x = R(math.sin(w + a["Ph"]) * a["Amp"] * move, 0, 0)
        elif k == "Skitter":
            x = R(0, math.sin(w * 2 + a["Ph"]) * a["Amp"] * move, 0)
        elif k == "Nod":
            x = R(math.sin(w * 2 + a["Ph"]) * a["Amp"] * move + math.sin(tt * 2) * 0.04, 0, 0)
        elif k == "Flap":
            x = R(0, 0, math.sin(tt * a.get("Freq", 6) + a["Ph"]) * a["Amp"] * a["Dir"])
        elif k == "Sway":
            v = math.sin(tt * a.get("Freq", 3) + a["Ph"]) * a["Amp"] * (0.4 + 0.6 * move)
            ax = a.get("Axis")
            x = R(v, 0, 0) if ax == "X" else R(0, 0, v * a["Dir"]) if ax == "Z" else R(0, v, 0)
        elif k == "Chomp":
            x = R((0.5 - 0.5 * math.cos(tt * a.get("Freq", 5) + a["Ph"])) * a["Amp"], 0, 0)
        elif k == "Twist":
            x = R(0, -math.sin(w + a["Ph"]) * a["Amp"] * move, 0)
        if chop != 0 and a.get("Chop"):
            c = a["Chop"] * (chop * a.get("ChopWind", 1) if chop < 0 else chop)
            ax = a.get("ChopAxis")
            x = x * (R(0, c, 0) if ax == "Y" else R(0, 0, c) if ax == "Z" else R(c, 0, 0))
        return x

    def pose(self, w=0.0, tt=0.0, move=1.0, hit=None, heavy=False, phase=0.0):
        """World transforms (rest -> posed) per group, in voxel space. hit = u (0..1) of an attack, or None."""
        lunge, chop = hit_curve(hit) if hit is not None else (0.0, 0.0)
        world = {}
        hrp = T(*self.bone[self.root])
        for g in self.order:
            if g == self.root:
                W = hrp * self.body(w, tt, move, lunge, heavy, phase)
                a = self.anim.get(g)
            else:
                par = self.parent[g]
                Wp = world[par]
                off = tuple(a_ - b_ for a_, b_ in zip(self.bone[g], self.bone[par]))
                a = self.anim.get(g)
                x = self.joint(a, w, tt, move, chop) if a else CF()
                W = Wp * T(*off) * x
            world[g] = W
        return {g: (world[g], self.bone[g]) for g in self.groups}


# ---------- drawing posed voxels ----------
FACES = [((0, 1, 0), 1.0), ((0, 0, -1), 0.87), ((1, 0, 0), 0.8), ((-1, 0, 0), 0.72), ((0, 0, 1), 0.66),
         ((0, -1, 0), 0.52)]


def _corners(x, y, z, n):
    if n == (0, 1, 0): return [(x, y + 1, z), (x + 1, y + 1, z), (x + 1, y + 1, z + 1), (x, y + 1, z + 1)]
    if n == (0, -1, 0): return [(x, y, z), (x + 1, y, z), (x + 1, y, z + 1), (x, y, z + 1)]
    if n == (0, 0, -1): return [(x, y, z), (x + 1, y, z), (x + 1, y + 1, z), (x, y + 1, z)]
    if n == (0, 0, 1): return [(x, y, z + 1), (x + 1, y, z + 1), (x + 1, y + 1, z + 1), (x, y + 1, z + 1)]
    if n == (1, 0, 0): return [(x + 1, y, z), (x + 1, y, z + 1), (x + 1, y + 1, z + 1), (x + 1, y + 1, z)]
    return [(x, y, z), (x, y, z + 1), (x, y + 1, z + 1), (x, y + 1, z)]


def draw_posed(m, tf, size=300, yaw=32, pitch=24, frame=None, bg=BG, ss=2, floor=None):
    """tf: group -> (CF, bone). frame: (x0,y0,z0,x1,y1,z1) world box used for scale/centre (keep poses comparable).
    floor: draw the ground plane at this height (voxels) under the frame, a shade darker than bg."""
    fwd, right, up = camera(yaw, pitch)
    dot = lambda u, w: u[0] * w[0] + u[1] * w[1] + u[2] * w[2]
    V = m.v
    faces = []
    for (x, y, z), (c, p) in V.items():
        cf, b = tf[p]
        col = _rgb(c)
        for n, lt in FACES:
            q = V.get((x + n[0], y + n[1], z + n[2]))
            if q is not None and q[1] == p:
                continue  # inside the same rigid group: never visible
            nn = mat_vec(cf.r, n)
            if dot(nn, fwd) >= -1e-6:
                continue
            pts = [cf.point((a - b[0], bb - b[1], cc - b[2])) for (a, bb, cc) in _corners(x, y, z, n)]
            ctr = tuple(sum(pt[i] for pt in pts) / 4 for i in range(3))
            # world-space light: same table, by the rotated normal's closest axis
            ln = max(FACES, key=lambda f: dot(f[0], nn))[1]
            faces.append((dot(ctr, fwd), pts, tuple(max(0, min(255, int(v * ln))) for v in col)))
    W = size * ss
    if frame is None:
        allp = [pt for f in faces for pt in f[1]]
        xs = [dot(pt, right) for pt in allp]; ys = [dot(pt, up) for pt in allp]
    else:
        x0, y0, z0, x1, y1, z1 = frame
        cs = [(a, b, c) for a in (x0, x1) for b in (y0, y1) for c in (z0, z1)]
        xs = [dot(pt, right) for pt in cs]; ys = [dot(pt, up) for pt in cs]
    span = max(max(xs) - min(xs), max(ys) - min(ys), 1)
    s = W * 0.8 / span
    mx, my = (max(xs) + min(xs)) / 2, (max(ys) + min(ys)) / 2
    img = Image.new("RGB", (W, W), bg)
    d = ImageDraw.Draw(img)
    proj = lambda pt: (W / 2 + (dot(pt, right) - mx) * s, W / 2 - (dot(pt, up) - my) * s)
    if floor is not None and frame is not None:
        # the ground under the monster: the frame's footprint at the rest feet, drawn first
        x0, _, z0, x1, _, z1 = frame
        quad = [(x0, floor, z0), (x1, floor, z0), (x1, floor, z1), (x0, floor, z1)]
        d.polygon([proj(pt) for pt in quad], fill=tuple(int(v * 0.9) for v in bg))
    for depth, pts, col in sorted(faces, key=lambda f: -f[0]):
        d.polygon([(W / 2 + (dot(pt, right) - mx) * s, W / 2 - (dot(pt, up) - my) * s) for pt in pts], fill=col)
    if ss > 1:
        img = img.resize((size, size), Image.LANCZOS)
    return img


def strip(m, size=260, gif=None):
    rig = Rig(m)
    heavy = bool(m.boss)
    x0, y0, z0, x1, y1, z1 = m.bounds()
    pad = max(x1 - x0, y1 - y0, z1 - z0) * 0.25
    frame = (x0 - pad, y0 - pad * 0.3, z0 - pad, x1 + 1 + pad, y1 + 1 + pad * 0.5, z1 + 1 + pad)
    poses = [
        ("rest", dict(w=0, tt=0, move=0), 32, 20),
        ("walk L fwd", dict(w=math.pi / 2, tt=0.4, move=1, phase=0.5), 32, 20),
        ("walk R fwd", dict(w=3 * math.pi / 2, tt=1.1, move=1, phase=0.25), 32, 20),
        ("hit wind-up", dict(w=0, tt=0, move=0.3, hit=0.2), 90, 8),
        ("hit strike", dict(w=0, tt=0, move=0.3, hit=0.4), 90, 8),
        ("hit strike (3/4)", dict(w=0, tt=0, move=0.3, hit=0.4), 32, 20),
        ("walk, side", dict(w=math.pi / 2, tt=0.4, move=1, phase=0.5), 90, 5),
        ("anims t=0.6", dict(w=0, tt=0.6, move=1, phase=0.5), 32, 20),
    ]
    tiles = []
    for lab, kw, yaw, pitch in poses:
        tf = rig.pose(heavy=heavy, **kw)
        img = draw_posed(m, tf, size=size, yaw=yaw, pitch=pitch, frame=frame)
        ImageDraw.Draw(img).text((5, 4), lab, fill=(80, 40, 40))
        tiles.append(img)
    cols = 4
    rows = (len(tiles) + cols - 1) // cols
    out = Image.new("RGB", (size * cols, size * rows + 20), (250, 240, 228))
    dd = ImageDraw.Draw(out)
    dd.text((5, 4), f"{m.name}  rig={m.rig}  kitH={rig.kit_height}  groups={sorted(rig.groups)}", fill=(60, 30, 30))
    for i, t in enumerate(tiles):
        out.paste(t, ((i % cols) * size, 20 + (i // cols) * size))
    if gif:
        frames = []
        for i in range(20):
            ph = i / 20
            tf = rig.pose(w=ph * TAU, tt=ph * 1.6, move=1, heavy=heavy, phase=ph)
            frames.append(draw_posed(m, tf, size=size, frame=frame).convert("P", palette=Image.ADAPTIVE))
        for i in range(12):  # then a hit (0.4 s)
            u = i / 11
            tf = rig.pose(w=0, tt=1.6 + u * 0.4, move=0.3, hit=u, heavy=heavy)
            frames.append(draw_posed(m, tf, size=size, frame=frame).convert("P", palette=Image.ADAPTIVE))
        frames[0].save(gif, save_all=True, append_images=frames[1:], duration=60, loop=0)
    return out


def world_sheet(world, size=190):
    """One review sheet per world: each enemy (at its rig, not to scale) at rest, mid-stride, winding up and striking.
    world: a dict from worlds.WORLDS. Shows that weapons come down in front and feet stay on the ground."""
    import kits
    import variants
    poses = [
        ("rest", dict(w=0, tt=0, move=0), 32, 20),
        ("walk", dict(w=math.pi / 2, tt=0.4, move=1, phase=0.5), 32, 20),
        ("walk, side", dict(w=math.pi / 2, tt=0.4, move=1, phase=0.5), 90, 6),
        ("wind-up, side", dict(w=0, tt=0, move=0.3, hit=0.2), 90, 6),
        ("strike, side", dict(w=0, tt=0, move=0.3, hit=0.4), 90, 6),
        ("strike", dict(w=0, tt=0, move=0.3, hit=0.4), 32, 20),
    ]
    label_w = 150
    rows = []
    for eid, kit, scale, name in world["enemies"]:
        m = variants.build(kit) if kit in variants.VARIANTS else kits.apply(importlib.import_module("monsters." + kit).build(), kit)
        rig = Rig(m)
        heavy = bool(m.boss)
        x0, y0, z0, x1, y1, z1 = m.bounds()
        pad = max(x1 - x0, y1 - y0, z1 - z0) * 0.25
        frame = (x0 - pad, y0 - pad * 0.3, z0 - pad, x1 + 1 + pad, y1 + 1 + pad * 0.5, z1 + 1 + pad)
        row = Image.new("RGB", (label_w + size * len(poses), size), (250, 240, 228))
        d = ImageDraw.Draw(row)
        d.text((8, size / 2 - 20), eid, fill=(60, 30, 30))
        d.text((8, size / 2 - 4), (name or "") or m.name, fill=(110, 60, 60))
        d.text((8, size / 2 + 12), f"{m.name} x{scale:g}", fill=(140, 100, 90))
        for i, (lab, kw, yaw, pitch) in enumerate(poses):
            img = draw_posed(m, rig.pose(heavy=heavy, **kw), size=size, yaw=yaw, pitch=pitch, frame=frame, floor=y0)
            ImageDraw.Draw(img).text((5, 4), lab, fill=(110, 60, 60))
            row.paste(img, (label_w + i * size, 0))
        rows.append(row)
    head = 26
    sheet = Image.new("RGB", (rows[0].width, head + sum(r.height for r in rows)), (250, 240, 228))
    ImageDraw.Draw(sheet).text((8, 7), f"{world['world']}: walk and strike (each enemy at its own scale)", fill=(60, 30, 30))
    y = head
    for r in rows:
        sheet.paste(r, (0, y))
        y += r.height
    return sheet


if __name__ == "__main__":
    if "--worlds" in sys.argv:
        # python3 pose.py --worlds [World ...]: one walk / strike sheet per world into poses/<World>.png
        import worlds as W
        want = [a for a in sys.argv[1:] if not a.startswith("--")]
        out_dir = os.path.join(HERE, "..", "..", "docs", "design-review", "voxel-monsters", "poses")
        os.makedirs(out_dir, exist_ok=True)
        for w in W.WORLDS:
            if want and w["world"] not in want:
                continue
            world_sheet(w).save(os.path.join(out_dir, w["world"] + ".png"), optimize=True)
            print("ok", w["world"])
        sys.exit(0)
    args = sys.argv[1:]
    out_dir = None
    if "--out" in args:
        out_dir = args[args.index("--out") + 1]
        args.remove("--out"); args.remove(out_dir)
    want_gif = "--gif" in args
    args = [a for a in args if not a.startswith("--")]
    out_dir = out_dir or os.path.join(HERE, "..", "..", "docs", "design-review", "voxel-monsters", "poses")
    os.makedirs(out_dir, exist_ok=True)
    import kits
    for n in args:
        m = kits.apply(importlib.import_module("monsters." + n).build(), n)
        im = strip(m, gif=os.path.join(out_dir, n + ".gif") if want_gif else None)
        im.save(os.path.join(out_dir, n + ".png"))
        print("ok", n)
