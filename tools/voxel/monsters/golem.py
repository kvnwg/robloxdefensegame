import random
from vox import Monster

STONE, STONE_D, STONE_DD, STONE_L = "#8a8a80", "#6c6c64", "#4a4a46", "#a0a096"
MOSS, MOSS_D, RUNE, RUNE_D = "#7ab544", "#5a9433", "#5fe0f5", "#2a7f9a"


def speckle(m, n, seed, region, c):
    rnd = random.Random(seed)
    x0, y0, x1, y1 = region
    for _ in range(n):
        x, y = rnd.randint(x0, x1), rnd.randint(y0, y1)
        m.face(x, y, x, y, c)


def build():
    m = Monster("Golem", rig="Walk", height=12, boss=True)
    # stubby legs
    m.box(2, 0, -4, 6, 6, 3, STONE, "RightUpperLeg")
    m.box(2, 0, -5, 6, 1, 3, STONE_D, "RightUpperLeg")
    m.pivot("RightUpperLeg", 4.5, 7, 0.5)
    m.pivot("LeftUpperLeg", -3.5, 7, 0.5)
    # hips (dark band) + barrel chest
    m.box(0, 7, -3, 7, 8, 3, STONE_D, "LowerTorso")
    m.pivot("LowerTorso", 0.5, 8, 0.5)
    m.box(0, 9, -5, 8, 21, 5, STONE, "UpperTorso")
    m.box(0, 9, -5, 8, 9, 5, STONE_D, "UpperTorso")
    m.box(4, 21, -5, 8, 21, 1, MOSS, "UpperTorso")                # moss on the shoulder line
    m.pivot("UpperTorso", 0.5, 9, 0.5)
    # arms: huge shoulder block, dark upper arm, giant fist
    m.box(9, 16, -5, 14, 25, 4, STONE, "RightUpperArm")
    m.box(9, 25, -5, 13, 25, 0, MOSS, "RightUpperArm")
    m.box(11, 26, -3, 13, 26, -1, MOSS_D, "RightUpperArm")
    m.box(10, 10, -3, 13, 15, 2, STONE_DD, "RightUpperArm")
    m.box(9, 1, -5, 15, 9, 4, STONE, "RightUpperArm")
    m.box(9, 1, -5, 15, 1, 4, STONE_D, "RightUpperArm")
    m.box(15, 4, -5, 15, 9, -5, STONE_D, "RightUpperArm")
    m.box(9, 9, -5, 15, 9, -2, MOSS, "RightUpperArm")
    m.pivot("RightUpperArm", 12, 22, 0)
    m.pivot("LeftUpperArm", -11, 22, 0)
    # head: small block sunk between the shoulders, visor with glowing eyes
    m.box(0, 22, -6, 5, 27, 2, STONE, "Head")
    m.box(0, 28, -5, 3, 28, 0, MOSS, "Head")
    m.box(0, 27, -6, 5, 27, 2, MOSS, "Head")
    m.pivot("Head", 0.5, 22, -1)
    m.mirror_x()
    m.face(-5, 23, 5, 25, STONE_DD)
    m.face(-4, 24, -1, 25, RUNE); m.face(1, 24, 4, 25, RUNE)
    m.paint(-1, 28, -5, 2, 29, -3, MOSS_D)
    m.paint(-5, 27, -6, -3, 27, -6, STONE)
    # chest rune: glowing diamond with a split
    for x in range(-5, 6):
        for y in range(10, 21):
            d = abs(x) + abs(y - 15)
            if d in (4, 5):
                m.face(x, y, x, y, RUNE)
    m.face(0, 12, 0, 18, RUNE)
    m.face(-1, 13, -1, 17, RUNE_D); m.face(1, 13, 1, 17, RUNE_D)
    # shoulder runes (crosses)
    for sx in (-11, 11):
        m.face(sx, 18, sx + 1, 21, RUNE)
        m.face(sx - 1, 19, sx + 2, 20, RUNE)
    # mossy patches and stone speckles
    m.paint(-14, 23, -5, -12, 24, -5, MOSS)
    m.paint(6, 19, -5, 8, 20, -5, MOSS)
    m.paint(-8, 16, -5, -6, 17, -5, MOSS_D)
    m.paint(-15, 4, -5, -15, 8, -2, MOSS_D)
    speckle(m, 22, 7, (-8, 10, 8, 20), STONE_D)
    speckle(m, 10, 8, (-14, 3, 14, 9), STONE_D)
    speckle(m, 8, 9, (-6, 0, 6, 6), STONE_L)
    m.neon = {"#5fe0f5"}  # glowing details (Roblox Neon)
    return m
