from monsters._group_C import CMonster as Monster
from monsters._group_C import octo

GREY, GREY_L, GREY_D = "#8b919a", "#a6acb4", "#6d737c"
FACE, BROW, WHITE = "#5e636c", "#1e1e26", "#f2f0ea"
BOLT, BOLT_D = "#f2b632", "#d4932a"
SPARK, TIP = "#78e6ff", "#a6dcf2"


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
    # big lumpy storm-cloud body
    octo(m, 9, 9, 6, 3, GREY_D, "UpperTorso", hz=3)
    octo(m, 10, 15, 8, 3, GREY, "UpperTorso", hz=4)
    m.pivot("UpperTorso", 0.5, 9, 0.5)
    # head = upper cloud puffs with the angry face on the front
    octo(m, 16, 17, 7, 3, GREY, "Head", hz=4)
    octo(m, 18, 20, 5, 2, GREY_L, "Head", hz=3, cx=-1)
    octo(m, 18, 18, 3, 1, GREY_L, "Head", hz=3, cx=5)
    octo(m, 21, 22, 2, 1, GREY_L, "Head", hz=2, cx=-2)
    m.pivot("Head", 0.5, 16, 0.5)
    # face
    m.face(-3, 12, -1, 14, WHITE); m.face(1, 12, 3, 14, WHITE)
    m.face(-1, 12, -1, 14, BROW); m.face(1, 12, 1, 14, BROW)
    m.face(-4, 16, -3, 16, BROW); m.face(-3, 15, -1, 15, BROW)       # angry slanted brows
    m.face(3, 16, 4, 16, BROW); m.face(1, 15, 3, 15, BROW)
    m.face(-2, 10, 2, 10, BROW)                                       # frown
    m.face(-3, 11, -3, 11, BROW); m.face(3, 11, 3, 11, BROW)
    # right cloud arm, reaching out with a glowing tip
    m.box(9, 10, -3, 12, 14, 2, GREY, "RightUpperArm")
    m.box(13, 10, -2, 14, 12, 1, GREY_L, "RightUpperArm")
    m.box(15, 10, -2, 15, 11, 0, TIP, "RightUpperArm")
    m.pivot("RightUpperArm", 9, 12.5, 0.5)
    # left cloud arm raised, holding a crackling spark bolt
    m.box(-12, 12, -3, -9, 16, 2, GREY, "LeftUpperArm")
    m.box(-14, 15, -2, -13, 18, 1, GREY_L, "LeftUpperArm")
    m.box(-15, 19, -1, -14, 20, 0, SPARK, "LeftUpperArm")
    m.box(-14, 21, -1, -13, 22, 0, SPARK, "LeftUpperArm")
    m.box(-15, 23, -1, -14, 24, 0, SPARK, "LeftUpperArm")
    m.box(-14, 25, -1, -14, 26, 0, SPARK, "LeftUpperArm")
    m.pivot("LeftUpperArm", -8, 13.5, 0.5)
    return m
