from vox import Monster
from monsters._group_B import oct_slab

ROBE, ROBE_D, ROBE_L = "#7a3fb0", "#56288a", "#9050c8"
GOLD, GOLD_D, BONE, BONE_D = "#f2b632", "#c88a1a", "#ece6d0", "#c9c2a8"
DARK, GLOW, METAL, WOOD, WOOD_D = "#2a2030", "#7cf0a0", "#4a4f5a", "#8a5a2b", "#6a4220"


def build():
    m = Monster("Lich", rig="Float", height=14, boss=True)
    # robe skirt (LowerTorso), flaring to a ragged hem
    oct_slab(m, 0, 4, 7, 5, 2, ROBE, "LowerTorso")
    oct_slab(m, 5, 9, 6, 4, 2, ROBE, "LowerTorso")
    oct_slab(m, 10, 14, 5, 4, 1, ROBE, "LowerTorso")
    m.paint(-9, 0, -9, 9, 0, 9, ROBE_D)
    m.pivot("LowerTorso", 0.5, 14, 0.5)
    # chest (UpperTorso) with high collar
    oct_slab(m, 15, 25, 5, 3, 1, ROBE, "UpperTorso")
    m.box(2, 24, 3, 6, 31, 3, ROBE_D, "UpperTorso")                  # collar behind the skull
    m.pivot("UpperTorso", 0.5, 15, 0.5)
    # sleeves with dark pauldrons, bony hands
    m.box(6, 14, -2, 8, 23, 1, ROBE, "RightUpperArm")
    m.box(6, 14, -2, 8, 15, 1, ROBE_L, "RightUpperArm")
    m.box(6, 23, -3, 8, 27, 2, METAL, "RightUpperArm")
    m.box(9, 24, -2, 9, 26, 1, METAL, "RightUpperArm")
    m.box(6, 12, -2, 8, 13, 0, BONE, "RightUpperArm")
    m.pivot("RightUpperArm", 7.5, 25, -0.5)
    m.pivot("LeftUpperArm", -6.5, 25, -0.5)
    # skull
    m.box(0, 26, -4, 3, 33, 2, BONE, "Head")
    m.box(0, 26, -4, 2, 26, 1, BONE_D, "Head")
    m.pivot("Head", 0.5, 26, -0.5)
    m.mirror_x()
    # gold trim down the robe front and around the hem
    m.face(-7, 1, 7, 1, GOLD)
    m.face(0, 2, 0, 14, GOLD)
    m.face(-4, 2, -4, 9, ROBE_D); m.face(4, 2, 4, 9, ROBE_D)
    for x in (-2, 2):
        m.face(x, 15, x, 24, GOLD)
    # open chest: ribcage and spine
    m.face(-1, 15, 1, 24, DARK)
    for y in (17, 19, 21, 23):
        m.face(-1, y, 1, y, BONE)
    m.face(0, 15, 0, 24, BONE)
    # skull face: dark sockets with green glow, nose, teeth
    m.face(-3, 30, -1, 31, DARK); m.face(1, 30, 3, 31, DARK)
    m.face(-3, 30, -2, 30, GLOW); m.face(2, 30, 3, 30, GLOW)
    m.face(0, 29, 0, 29, DARK)
    m.face(-2, 27, 2, 27, DARK)
    for x in (-2, 0, 2):
        m.face(x, 27, x, 27, BONE)
    # crown
    m.box(-4, 34, -5, 4, 35, 3, GOLD, "Head")
    m.carve(-3, 35, -4, 3, 35, 2)
    m.box(-4, 34, -5, 4, 34, 3, GOLD_D, "Head")
    for (x0, z0, x1, z1, h) in [(-4, -4, -3, -4, 3), (-1, -4, 1, -4, 4), (3, -4, 4, -4, 3), (-4, 2, -3, 3, 3),
                                (3, 2, 4, 3, 3), (-1, 3, 1, 3, 2), (-4, -1, -4, 0, 3), (4, -1, 4, 0, 3)]:
        m.box(x0, 36, z0 - (1 if z0 == -4 else 0), x1, 35 + h, z1 - (1 if z0 == -4 else 0), GOLD, "Head")
    # staff in the left hand with a glowing orb; green magic in the right hand
    m.box(-8, 1, -3, -8, 33, -3, WOOD, "LeftUpperArm")
    m.box(-8, 12, -3, -8, 14, -3, WOOD_D, "LeftUpperArm")
    m.box(-9, 31, -3, -7, 32, -3, WOOD_D, "LeftUpperArm")
    m.box(-9, 34, -4, -7, 36, -2, GLOW, "LeftUpperArm")
    m.box(6, 10, -3, 8, 11, -1, GLOW, "RightUpperArm")
    m.neon = {"#7cf0a0"}  # glowing details (Roblox Neon)
    # built against the old mirrored preview: flip so the game matches the sheet (held items in the right hands)
    m.flip_x()
    return m
