from monsters._group_C import CMonster as Monster
from monsters._group_B import lump

GREY, GREY_L, GREY_D = "#8b919a", "#a6acb4", "#6d737c"
BROW, WHITE = "#1e1e26", "#f2f0ea"
BOLT, BOLT_D = "#f2b632", "#d4932a"
SPARK, TIP = "#78e6ff", "#a6dcf2"
PUFF = (0.7, 0.95, 1.0, 1.0, 0.85, 0.6)     # cloud puff: rounded bottom, domed top
BODY = (0.75, 0.95, 1.0, 1.0, 1.0, 1.0, 1.0, 0.95, 0.9)
DOME = (0.85, 1.0, 1.0, 0.92, 0.78, 0.55, 0.3)


def decal(m, x0, y0, x1, y1, c):
    """Paint on the front, one voxel proud of the surface (a raised face keeps the wall behind it one box).
    Re-painting a spot recolours the raised voxel instead of stacking another one."""
    for x in range(min(x0, x1), max(x0, x1) + 1):
        for y in range(min(y0, y1), max(y0, y1) + 1):
            col = sorted((z, k) for k in m.v for z in [k[2]] if k[0] == x and k[1] == y)
            z, k = col[0]
            part = m.v[k][1]
            if getattr(m, "_decal", None) is None:
                m._decal = set()
            if k in m._decal:
                m.v[k] = (c, part)
            else:
                m._set(x, y, z - 1, c, part)
                m._decal.add((x, y, z - 1))


def puff(m, cx, y0, cz, rx, rz, h, part, profile, cap=True):
    """A rounded cloud puff; with cap, its top 40% is drawn lighter (the light catches the top of each billow)."""
    tmp = Monster("tmp")
    lump(tmp, cx, y0, cz, rx, rz, h, GREY, part, profile=profile)
    for (x, y, z) in tmp.v:
        lit = cap and y >= y0 + h * 0.6
        m._set(x, y, z, GREY_L if lit else GREY, part)


def build():
    m = Monster("StormElemental", rig="Float", height=5.5,
                notes="Neon: lightning bolt stem (#f2b632), spark bolt (#78e6ff), arm tip (#a6dcf2).")
    # zig-zag lightning bolt it rides on (LowerTorso)
    m.box(0, 0, 0, 1, 1, 1, BOLT_D, "LowerTorso")
    m.box(0, 2, -1, 2, 3, 1, BOLT, "LowerTorso")
    m.box(-2, 4, -1, 1, 5, 1, BOLT, "LowerTorso")
    m.box(-2, 6, -1, 0, 6, 1, BOLT, "LowerTorso")
    m.box(-1, 7, -1, 2, 8, 1, BOLT, "LowerTorso")
    m.box(1, 2, -1, 2, 2, -1, BOLT_D, "LowerTorso")
    m.pivot("LowerTorso", 0.5, 8, 0.5)
    # storm-cloud body: a tall rounded mass (as tall as it is wide, like the sheet), bulging low on both sides
    puff(m, 0, 9, 0, 8, 6, 9, "UpperTorso", BODY, cap=False)
    puff(m, 7, 10, -1, 3, 4, 5, "UpperTorso", PUFF, cap=False)
    puff(m, -7, 10, -1, 3, 4, 5, "UpperTorso", PUFF, cap=False)
    m.paint(-15, 9, -8, 15, 9, 8, GREY_D)
    m.pivot("UpperTorso", 0.5, 9, 0.5)
    # head = the billowing top: a big round crown and two smaller domes poking up, each lit on top
    puff(m, 0, 16, 0, 7, 5, 7, "Head", DOME)
    puff(m, -4, 20, -1, 4, 3, 5, "Head", DOME)
    puff(m, 4, 19, 1, 4, 4, 5, "Head", DOME)
    m.pivot("Head", 0.5, 16, 0.5)
    # big angry face, raised one voxel off the cloud (so the cloud stays whole): tall white eyes split by black,
    # slanted brows, frown
    decal(m, -4, 12, -2, 15, WHITE); decal(m, 2, 12, 4, 15, WHITE)
    decal(m, -2, 12, -2, 14, BROW); decal(m, 2, 12, 2, 14, BROW)
    decal(m, -5, 17, -4, 17, BROW); decal(m, -4, 16, -1, 16, BROW); decal(m, -1, 15, -1, 15, BROW)
    decal(m, 4, 17, 5, 17, BROW); decal(m, 1, 16, 4, 16, BROW); decal(m, 1, 15, 1, 15, BROW)
    decal(m, -3, 10, 3, 10, BROW)                                     # frown
    decal(m, -4, 11, -4, 11, BROW); decal(m, 4, 11, 4, 11, BROW)
    # right cloud arm, reaching out and down with a glowing tip
    m.box(9, 10, -3, 12, 13, 2, GREY, "RightUpperArm")
    m.box(13, 9, -2, 14, 11, 1, GREY_L, "RightUpperArm")
    m.box(15, 9, -2, 15, 10, 0, TIP, "RightUpperArm")
    m.pivot("RightUpperArm", 9, 12, 0.5)
    # left cloud arm raised, holding a crackling spark bolt
    m.box(-12, 13, -3, -9, 17, 2, GREY, "LeftUpperArm")
    m.box(-14, 16, -2, -13, 19, 1, GREY_L, "LeftUpperArm")
    m.box(-15, 20, -1, -14, 21, 0, SPARK, "LeftUpperArm")
    m.box(-14, 22, -1, -13, 23, 0, SPARK, "LeftUpperArm")
    m.box(-15, 24, -1, -14, 25, 0, SPARK, "LeftUpperArm")
    m.box(-14, 26, -1, -14, 27, 0, SPARK, "LeftUpperArm")
    m.pivot("LeftUpperArm", -8, 15, 0.5)
    m.neon = {"#f2b632", "#78e6ff", "#a6dcf2"}  # glowing details (Roblox Neon)
    # built against the old mirrored preview: flip so the game matches the sheet (held items in the right hands)
    m.flip_x()
    return m
