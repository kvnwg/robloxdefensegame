from vox import Monster

# skeleton family colours (same as skeleton_mage.py / skeleton_warrior.py)
BONE, BONE_D, DARK = "#ebe4cc", "#cbc1a2", "#2a2233"
GLINT = "#6ff2c8"                                   # teal eye glints (Neon)
HOOD, HOOD_D = "#6b4529", "#4f321e"
BOW, BOW_D, STRING = "#b47d48", "#7a4d2a", "#e9e6dc"
QUIVER, SHAFT, FLETCH = "#8f5f36", "#c9a36a", "#d0503f"


def build():
    m = Monster("SkeletonArcher", rig="Walk", height=5.5, notes="Neon: eye glints (#6ff2c8).")
    # ---- bony legs (right side, mirrored): foot, leg bone, knee cap ----
    m.box(2, 0, -3, 3, 1, 0, BONE_D, "RightUpperLeg")
    m.box(2, 2, -1, 3, 8, 0, BONE, "RightUpperLeg")
    m.box(2, 5, -2, 3, 6, -2, BONE_D, "RightUpperLeg")
    m.pivot("RightUpperLeg", 3, 9, -0.5)
    # ---- thin bone arm (right) with a fist ----
    m.box(4, 13, -1, 5, 18, 0, BONE, "RightUpperArm")
    m.pivot("RightUpperArm", 5, 19, 0)
    m.mirror_x()
    m.pivot("LeftUpperLeg", -2, 9, -0.5)
    m.pivot("LeftUpperArm", -4, 19, 0)
    m.box(4, 10, -2, 6, 12, 0, BONE_D, "RightUpperArm")

    # ---- pelvis ----
    m.box(-3, 9, -2, 3, 11, 1, BONE_D, "LowerTorso")
    m.pivot("LowerTorso", 0.5, 10.5, 0)
    # ---- ribcage: bone ribs over recessed dark gaps, sternum down the front ----
    for y0, y1 in ((12, 12), (14, 14), (16, 18)):
        m.box(-3, y0, -2, 3, y1, 1, BONE, "UpperTorso")
    for y in (13, 15):
        m.box(-2, y, -1, 2, y, 0, DARK, "UpperTorso")
    m.box(0, 12, -3, 0, 16, -3, BONE, "UpperTorso")             # sternum
    # ---- the hood's cape down the back, quiver of red-fletched arrows behind the left shoulder ----
    m.box(-5, 13, 2, 5, 19, 4, HOOD, "UpperTorso")
    m.box(-8, 12, 5, -6, 21, 7, QUIVER, "UpperTorso")
    m.box(-8, 22, 5, -6, 22, 7, HOOD_D, "UpperTorso")
    m.box(-8, 23, 5, -6, 24, 7, QUIVER, "UpperTorso")
    m.box(-8, 25, 6, -6, 25, 6, SHAFT, "UpperTorso")
    m.box(-9, 26, 5, -8, 28, 7, FLETCH, "UpperTorso")
    m.box(-6, 26, 5, -6, 27, 7, FLETCH, "UpperTorso")
    m.pivot("UpperTorso", 0.5, 12, 0)

    # ---- skull: square cranium over a narrower jaw that juts forward ----
    m.box(-6, 21, -6, 6, 29, 2, BONE, "Head")
    m.box(-4, 19, -7, 4, 20, -1, BONE, "Head")
    m.pivot("Head", 0.5, 19, 0)
    # sockets with teal glints (inner side), nose hole, teeth gaps through the jaw
    for s in (1, -1):
        m.face(min(2 * s, 4 * s), 24, max(2 * s, 4 * s), 26, DARK)
        m.face(2 * s, 25, 2 * s, 25, GLINT)
    m.face(0, 22, 0, 23, DARK)
    for x in (-2, 0, 2):
        m.box(x, 20, -7, x, 20, -1, DARK, "Head")
    # ---- brown hood: brim over the brow (skull corners peek out), rounded crown, sides and back hang down,
    #      the tip curls back ----
    m.box(-7, 21, -1, 7, 29, 4, HOOD, "Head")
    m.box(-7, 28, -5, 7, 29, -2, HOOD, "Head")
    m.box(-5, 28, -7, 5, 30, -6, HOOD, "Head")
    m.box(-6, 20, 3, 6, 20, 4, HOOD, "Head")
    m.box(-6, 30, -3, 6, 31, 2, HOOD, "Head")
    m.box(-4, 30, -5, 4, 31, 4, HOOD, "Head")
    m.box(-4, 32, -3, 4, 32, 2, HOOD, "Head")
    m.box(-2, 33, -2, 2, 33, 1, HOOD, "Head")
    m.box(-1, 34, 0, 0, 35, 1, HOOD, "Head")
    m.box(-1, 36, 1, 0, 36, 3, HOOD, "Head")

    # ---- wooden longbow in the left hand (-X): recurved limbs, dark grip, pale string on the inner side ----
    m.box(-7, 10, -2, -4, 12, 0, BONE_D, "LeftUpperArm")       # fist reaching out to the grip
    m.box(-9, 6, -1, -8, 15, -1, BOW, "LeftUpperArm")
    m.box(-9, 10, -2, -8, 12, -2, BOW_D, "LeftUpperArm")       # leather grip wrap
    m.box(-8, 3, -1, -7, 5, -1, BOW, "LeftUpperArm")
    m.box(-8, 16, -1, -7, 18, -1, BOW, "LeftUpperArm")
    m.box(-7, 1, -1, -6, 2, -1, BOW, "LeftUpperArm")
    m.box(-7, 19, -1, -6, 20, -1, BOW, "LeftUpperArm")
    m.box(-6, 3, -1, -6, 9, -1, STRING, "LeftUpperArm")
    m.box(-6, 13, -1, -6, 18, -1, STRING, "LeftUpperArm")
    m.neon = {GLINT}
    return m
