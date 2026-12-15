from vox import Monster
from monsters._group_F import rbox, rows

HEAD, HEAD_D, EYE, EYE_L, DARK, DARK_L = "#f2b02e", "#d8921e", "#d6363a", "#f07a78", "#2a1e38", "#3e3052"
GOLD, GOLD_D, GEM, GEM_L, WING, VEIN, WHITE = "#f6c93a", "#d6a020", "#6fd8ee", "#c8f6ff", "#bcdcef", "#e6f4fb", "#f4f0e6"


def leg(m, part, pts, c=DARK):
    """2x2 leg through a list of box corners [(x0,y0,z0,x1,y1,z1), ...]."""
    for b in pts:
        m.box(*b, c, part)


def build():
    m = Monster("HiveQueen", rig="Walk", height=14, boss=True,
                notes="Neon: staff crystal + crown gem (#6fd8ee); wings could be semi-transparent")
    # hips, thorax
    m.box(-3, 14, -3, 3, 15, 3, DARK, "LowerTorso")
    m.pivot("LowerTorso", 0.5, 15, 0.5)
    rbox(m, -6, 15, -5, 6, 24, 4, DARK, "UpperTorso", r=2)
    m.box(-1, 22, -6, 1, 23, -6, WHITE, "UpperTorso")                     # collar tuft
    m.pivot("UpperTorso", 0.5, 16, 0.5)
    # abdomen (Tail): striped, behind and below
    rbox(m, -6, 9, 3, 6, 20, 17, HEAD, "Tail", r=2)
    for z0 in (5, 9, 13):
        m.paint(-9, 0, z0, 9, 30, z0 + 1, DARK, only=HEAD)
    m.box(0, 13, 18, 0, 14, 18, DARK, "Tail")                              # stinger
    m.pivot("Tail", 0.5, 16, 3)
    # head: round yellow ball, big red compound eyes on the sides
    rbox(m, -7, 25, -8, 7, 37, 5, HEAD, "Head", r=3)
    m.paint(-9, 25, -9, 9, 25, 9, HEAD_D, only=HEAD)
    rbox(m, 5, 27, -8, 8, 35, -1, EYE, "Head", r=1)
    rbox(m, -8, 27, -8, -5, 35, -1, EYE, "Head", r=1)
    m.box(6, 31, -9, 7, 33, -9, EYE_L, "Head"); m.box(-7, 31, -9, -6, 33, -9, EYE_L, "Head")
    m.face(-1, 28, 1, 28, DARK)
    m.pivot("Head", 0.5, 25, -1.5)
    # crown + gem
    m.box(-4, 37, -5, 4, 39, 1, GOLD, "Head")
    m.box(-4, 37, -5, 4, 37, 1, GOLD_D, "Head")
    for x in (-4, 0, 4):
        m.box(x, 40, -5, x, 42, -5, GOLD, "Head")
    m.box(-4, 40, 1, -4, 40, 1, GOLD, "Head"); m.box(4, 40, 1, 4, 40, 1, GOLD, "Head")
    m.box(-1, 38, -6, 1, 39, -6, GEM, "Head"); m.box(0, 39, -6, 0, 39, -6, GEM_L, "Head")
    # antennae
    for s in (1, -1):
        m.box(3 * s, 38, -1, 3 * s, 41, -1, DARK, "Antenna")
        m.box(4 * s, 42, -2, 5 * s, 42, -2, DARK, "Antenna")
        m.box(6 * s, 43, -3, 7 * s, 43, -3, DARK, "Antenna")
        m.box(8 * s, 42, -4, 8 * s, 42, -5, DARK, "Antenna")
    m.pivot("Antenna", 0.5, 38, -0.5)
    # front legs (walk) and hind legs (static, from the abdomen)
    leg(m, "RightUpperLeg", [(3, 12, -2, 6, 14, -1), (6, 9, -3, 7, 12, -2), (7, 1, -4, 8, 9, -3), (7, 0, -5, 8, 0, -3)])
    m.pivot("RightUpperLeg", 4.5, 15, -1); m.pivot("LeftUpperLeg", -3.5, 15, -1)
    leg(m, "LowerTorso", [(4, 10, 7, 7, 11, 8), (7, 7, 8, 8, 10, 9), (8, 1, 9, 9, 7, 10), (8, 0, 9, 9, 0, 11)])
    leg(m, "LowerTorso", [(4, 12, 1, 8, 13, 2), (8, 10, 2, 10, 12, 3), (10, 1, 3, 11, 9, 4), (10, 0, 2, 11, 0, 4)])
    # right arm (holds the staff)
    leg(m, "RightUpperArm", [(6, 20, -2, 8, 22, -1), (8, 16, -3, 9, 20, -2), (8, 13, -5, 9, 16, -4)])
    m.pivot("RightUpperArm", 7, 22, -1)
    # wings: flat, angled up and out from the back
    spec = []
    for i, y in enumerate(range(22, 40)):
        a = 2 + i // 2 + (0 if i < 4 else i // 3)
        w = [5, 7, 8, 9, 10, 10, 10, 10, 10, 9, 9, 8, 7, 6, 5, 4, 3, 2][i]
        spec.append((y, a, a + w))
    rows(m, "RightWing", 6, spec, WING)
    m.box(2, 21, 5, 4, 23, 5, DARK, "RightWing")
    m.pivot("RightWing", 3, 22, 5)
    m.mirror_x()
    m.pivot("LeftWing", -2, 22, 5)
    # left arm folded in front of the chest
    leg(m, "LeftUpperArm", [(-8, 20, -2, -6, 22, -1), (-9, 17, -4, -8, 20, -3), (-8, 16, -7, -5, 17, -6)])
    m.pivot("LeftUpperArm", -6, 22, -1)
    # staff
    m.box(9, 1, -7, 10, 35, -6, GOLD, "RightUpperArm")
    m.box(9, 1, -7, 10, 2, -6, GOLD_D, "RightUpperArm")
    m.box(8, 14, -6, 11, 15, -4, DARK, "RightUpperArm")                    # gripping hand
    m.box(8, 35, -8, 11, 36, -5, GOLD_D, "RightUpperArm")
    m.box(8, 37, -8, 8, 39, -8, GOLD, "RightUpperArm"); m.box(11, 37, -5, 11, 39, -5, GOLD, "RightUpperArm")
    m.box(9, 37, -7, 10, 41, -6, GEM, "RightUpperArm")
    m.box(9, 38, -8, 10, 40, -8, GEM, "RightUpperArm")
    m.box(9, 40, -8, 9, 41, -8, GEM_L, "RightUpperArm")
    m.neon = {"#6fd8ee", "#c8f6ff"}  # glowing details (Roblox Neon)
    return m
