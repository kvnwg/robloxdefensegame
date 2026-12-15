from vox import Monster

# skeleton family colours (same as skeleton_mage.py)
BONE, BONE_D, DARK = "#ebe4cc", "#cbc1a2", "#2a2233"
GLINT = "#ffa53a"                                   # eye glints (Neon)
HELM, HELM_D, CREST = "#aab3c0", "#7d8696", "#c9433a"
BLADE, GOLD, GRIP = "#b9c3d0", "#d19a35", "#6e3f22"
WOOD, WOOD_D, IRON = "#b5763f", "#7d4723", "#6f7c8e"


def cross(m, cx, cy, z, r, cut, c, part):
    """Flat octagon (two crossed boxes) in the x/y plane at depth z: radius r, corners cut by `cut`."""
    m.box(cx - r, cy - r + cut, z, cx + r, cy + r - cut, z, c, part)
    m.box(cx - r + cut, cy - r, z, cx + r - cut, cy + r, z, c, part)


def slab(m, y0, y1, hx, z0, z1, cut, c):
    """Helmet layer: rectangle x -hx..hx, z z0..z1 with its corners cut by `cut`."""
    m.box(-hx, y0, z0 + cut, hx, y1, z1 - cut, c, "Head")
    m.box(-hx + cut, y0, z0, hx - cut, y1, z1, c, "Head")


def build():
    m = Monster("SkeletonWarrior", rig="Walk", height=5.5, notes="Neon: eye glints (#ffa53a).")
    # ---- bony legs (right side, mirrored): foot, leg bone, knee cap ----
    m.box(2, 0, -3, 3, 1, 0, BONE_D, "RightUpperLeg")
    m.box(2, 2, -1, 3, 8, 0, BONE, "RightUpperLeg")
    m.box(2, 5, -2, 3, 6, -2, BONE_D, "RightUpperLeg")          # knee cap
    m.pivot("RightUpperLeg", 3, 9, -0.5)
    # ---- thin bone arm (right) ----
    m.box(4, 13, -1, 5, 18, 0, BONE, "RightUpperArm")
    m.pivot("RightUpperArm", 5, 19, 0)
    m.mirror_x()
    m.pivot("LeftUpperLeg", -2, 9, -0.5)
    m.pivot("LeftUpperArm", -4, 19, 0)

    # ---- pelvis ----
    m.box(-3, 9, -2, 3, 11, 1, BONE_D, "LowerTorso")
    m.pivot("LowerTorso", 0.5, 10.5, 0)
    # ---- ribcage: bone ribs over recessed dark gaps, sternum down the front; neck bone ----
    for y0, y1 in ((12, 12), (14, 14), (16, 18)):
        m.box(-3, y0, -2, 3, y1, 1, BONE, "UpperTorso")
    for y in (13, 15):
        m.box(-2, y, -1, 2, y, 0, DARK, "UpperTorso")
    m.box(0, 12, -3, 0, 16, -3, BONE, "UpperTorso")             # sternum
    m.box(-1, 19, 0, 1, 20, 1, BONE_D, "UpperTorso")
    m.pivot("UpperTorso", 0.5, 12, 0)

    # ---- skull: tall square cranium over a narrower jaw that juts forward ----
    m.box(-6, 21, -6, 6, 29, 5, BONE, "Head")
    m.box(-4, 19, -7, 4, 20, -1, BONE, "Head")
    m.pivot("Head", 0.5, 19, 0)
    # sockets with orange glints (inner side), nose hole, teeth gaps through the jaw
    for s in (1, -1):
        m.face(min(2 * s, 4 * s), 24, max(2 * s, 4 * s), 26, DARK)
        m.face(2 * s, 26, 2 * s, 26, GLINT)
    m.face(0, 22, 0, 23, DARK)
    for x in (-2, 0, 2):
        m.box(x, 19, -7, x, 20, -1, DARK, "Head")

    # ---- iron helmet: dark brim band (front skull corners peek out), rounded dome, red crest rising to the back ----
    m.box(-7, 28, -5, 7, 29, 6, HELM_D, "Head")
    m.box(-5, 28, -7, 5, 29, -6, HELM_D, "Head")
    slab(m, 30, 31, 6, -6, 5, 2, HELM)
    m.box(-5, 32, -4, 5, 32, 3, HELM, "Head")
    m.box(-3, 33, -3, 3, 33, 2, HELM, "Head")
    m.box(0, 33, -4, 0, 33, -4, CREST, "Head")
    m.box(0, 34, -3, 0, 35, 2, CREST, "Head")
    m.box(0, 36, 0, 0, 37, 2, CREST, "Head")

    # ---- sword in the right hand (+X), held upright beside the hip; the blade reaches the helmet brim as on the
    # sheet, so the attack (a negative Chop, tools/voxel/kits.py) brings its tip over and down in front ----
    m.box(5, 11, -1, 8, 12, 0, BONE_D, "RightUpperArm")        # fist
    m.box(7, 9, -1, 8, 10, -1, GRIP, "RightUpperArm")
    m.box(7, 8, -2, 8, 8, 0, GOLD, "RightUpperArm")            # pommel
    m.box(5, 13, -2, 11, 13, -1, GOLD, "RightUpperArm")        # cross guard
    m.box(7, 14, -2, 8, 27, -1, BLADE, "RightUpperArm")

    # ---- round wooden shield held out on the left (-X): iron rim, dark plank band, steel boss ----
    m.box(-5, 10, -2, -4, 12, -2, BONE_D, "LeftUpperArm")      # hand on the grip
    cx, cy = -8, 11
    cross(m, cx, cy, -3, 5, 2, IRON, "LeftUpperArm")
    m.box(cx - 4, cy - 4, -3, cx + 4, cy + 4, -3, IRON, "LeftUpperArm")
    cross(m, cx, cy, -4, 4, 2, WOOD, "LeftUpperArm")
    m.box(cx - 4, cy, -5, cx + 4, cy, -5, WOOD_D, "LeftUpperArm")         # plank band in front of the wood
    m.box(cx - 1, cy - 1, -5, cx + 1, cy + 1, -5, BLADE, "LeftUpperArm")  # steel boss over the band
    m.box(cx, cy, -6, cx, cy, -6, BLADE, "LeftUpperArm")                  # its domed centre
    m.neon = {GLINT}
    return m
