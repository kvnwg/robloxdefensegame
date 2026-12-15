from monsters._group_C import CMonster as Monster
from monsters._group_C import octo

BONE, BONE_D, DARK = "#ebe4cc", "#cbc1a2", "#2a2233"
PURP, PURP_D, GOLD = "#6a40b2", "#50308c", "#e3a531"
EYE, CRYSTAL = "#4fd2ff", "#8ef0ff"
WOOD, BOOK, PAGE = "#7a4a26", "#d2402e", "#f2d79c"


def build():
    m = Monster("SkeletonMage", rig="Walk", height=6.0,
                notes="Neon: eye lights (#4fd2ff) and staff crystal (#8ef0ff).")
    # bony legs and feet under the robe
    m.box(1, 0, -2, 2, 0, 0, BONE, "RightUpperLeg")
    m.box(1, 1, -1, 2, 3, 0, BONE_D, "RightUpperLeg")
    m.pivot("RightUpperLeg", 2, 4, -0.5)
    # purple robe skirt with a gold belt
    m.box(0, 4, -3, 4, 7, 2, PURP, "LowerTorso")
    m.box(0, 8, -3, 4, 8, 2, PURP, "LowerTorso")
    m.pivot("LowerTorso", 0.5, 6, 0)
    # ribcage
    m.box(0, 9, -2, 3, 13, 1, BONE, "UpperTorso")
    m.pivot("UpperTorso", 0.5, 9, 0)
    # thin bone arms
    m.box(4, 9, -1, 4, 13, 0, BONE, "RightUpperArm")
    m.box(4, 8, -1, 5, 8, 0, BONE_D, "RightUpperArm")
    m.pivot("RightUpperArm", 4.5, 13, -0.5)
    # skull
    m.box(0, 14, -3, 4, 19, 3, BONE, "Head")
    m.pivot("Head", 0.5, 14, 0)
    # wide-brim wizard hat (Head)
    octo(m, 20, 20, 7, 2, PURP, "Head", hz=6)
    octo(m, 21, 21, 5, 1, GOLD, "Head", hz=4)
    octo(m, 22, 23, 4, 1, PURP, "Head", hz=3, cz=1)
    m.box(0, 24, -1, 3, 25, 4, PURP, "Head")
    m.mirror_x()
    m.pivot("LeftUpperLeg", -1, 4, -0.5)
    m.pivot("LeftUpperArm", -3.5, 13, -0.5)
    m.box(-2, 26, 1, 1, 27, 4, PURP, "Head")
    m.box(-1, 28, 3, 0, 29, 5, PURP, "Head")
    m.box(0, 30, 5, 0, 30, 7, PURP_D, "Head")
    m.box(-1, 22, -3, 1, 22, -3, GOLD, "Head"); m.box(0, 23, -3, 0, 23, -3, GOLD, "Head")   # gold star emblem
    # face: dark sockets with blue lights, nose hole, teeth
    m.face(-3, 16, -2, 17, DARK); m.face(2, 16, 3, 17, DARK)
    m.face(-2, 17, -2, 17, EYE); m.face(2, 17, 2, 17, EYE)
    m.face(0, 15, 0, 15, DARK)
    m.face(-2, 14, 2, 14, DARK); m.face(-1, 14, -1, 14, BONE_D); m.face(1, 14, 1, 14, BONE_D)
    # ribs and spine
    m.face(-3, 10, -1, 10, DARK); m.face(1, 10, 3, 10, DARK)
    m.face(-3, 12, -1, 12, DARK); m.face(1, 12, 3, 12, DARK)
    m.box(-1, 8, -4, 1, 8, -4, GOLD, "LowerTorso")                   # belt buckle
    # left hand grips a tall wooden staff tipped with a glowing crystal
    m.box(-6, 0, -2, -6, 21, -2, WOOD, "LeftUpperArm")
    m.box(-5, 8, -2, -4, 8, -1, BONE_D, "LeftUpperArm")
    m.box(-7, 22, -3, -5, 25, -1, CRYSTAL, "LeftUpperArm")
    m.box(-6, 26, -2, -6, 27, -2, CRYSTAL, "LeftUpperArm")
    # right hand holds a red spellbook
    m.box(5, 5, -2, 6, 8, 1, BOOK, "RightUpperArm")
    m.box(5, 5, 2, 6, 8, 2, PAGE, "RightUpperArm")
    m.box(7, 6, -1, 7, 7, 0, GOLD, "RightUpperArm")
    m.neon = {"#8ef0ff", "#4fd2ff"}  # glowing details (Roblox Neon)
    # built against the old mirrored preview: flip so the game matches the sheet (held items in the right hands)
    m.flip_x()
    return m
