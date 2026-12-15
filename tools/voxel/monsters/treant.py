from vox import Monster
from monsters._group_B import oct_slab, lump

BARK, BARK_D, BARK_L = "#6e4526", "#4e2f18", "#85573a"
LEAF, LEAF_D, LEAF_L, LEAF_LL = "#5aa83a", "#3d8429", "#79c64a", "#94d95c"
EYE, SOCKET, MOUTH = "#ffb627", "#1f1d33", "#1f1d33"
BLOSSOM = "#f08ab0"

# canopy lobes (cx, cy, cz, rx, ry, rz): a tall round crown of three big lobes over a low skirt, like the sheet
LOBES = [
    (0, 31, 0, 12, 5, 9),            # skirt that sits on the shoulders
    (6, 37, -2, 8, 7.5, 8),          # right-front lobe (the blossom side)
    (-7, 36, 1, 7.5, 7, 7.5),        # left lobe
    (0, 44, 2, 7.5, 6.5, 7),         # crown, highest, slightly back
    (1, 33, -6, 7, 5, 4.5),          # front bulge over the brow
]
DOME = (0.6, 0.85, 0.96, 1.0, 1.0, 0.97, 0.9, 0.78, 0.6, 0.35)   # lobe radius by height: round top


def canopy(m):
    # lobes as stacked octagon slabs: rounded, and ~150 boxes cheaper than true ellipsoids
    caps = set()
    for i, (cx, cy, cz, rx, ry, rz) in enumerate(LOBES):
        tmp = Monster("tmp")
        h = round(2 * ry)
        lump(tmp, cx, round(cy - ry), cz, rx, rz, h, LEAF, "Head", profile=DOME)
        for k in tmp.v:
            m._set(*k, LEAF, "Head")
            if i and k[1] >= cy + ry * 0.3:          # the top of each lobe catches the light
                caps.add(k)
    for k, (c, p) in list(m.v.items()):
        if p != "Head":
            continue
        if k[1] <= 27:
            m.v[k] = (LEAF_D, p)
        elif k in caps:
            m.v[k] = (LEAF_L, p)


def build():
    m = Monster("Treant", rig="Walk", height=12, boss=True)
    # root legs with splayed toes
    m.box(2, 0, -2, 5, 6, 2, BARK, "RightUpperLeg")
    m.box(2, 0, -4, 3, 0, -3, BARK_D, "RightUpperLeg")
    m.box(5, 0, -4, 5, 1, -3, BARK_D, "RightUpperLeg")
    m.box(6, 0, -1, 7, 0, 0, BARK_D, "RightUpperLeg")
    m.box(5, 2, -2, 5, 6, -2, BARK_D, "RightUpperLeg")
    m.pivot("RightUpperLeg", 4, 7, 0.5)
    m.pivot("LeftUpperLeg", -3, 7, 0.5)
    # hips + trunk
    oct_slab(m, 7, 8, 7, 5, 2, BARK, "LowerTorso")
    m.pivot("LowerTorso", 0.5, 8, 0.5)
    oct_slab(m, 9, 26, 6, 4, 1, BARK, "UpperTorso")
    oct_slab(m, 25, 26, 7, 5, 2, BARK, "UpperTorso")             # shoulders flare
    m.pivot("UpperTorso", 0.5, 9, 0.5)
    # bark grooves (vertical dark strips)
    for x in (2, 6):
        m.paint(x, 7, -6, x, 24, 6, BARK_D)
    # branch arms hanging down, twig fingers
    m.box(7, 22, -3, 10, 25, 0, BARK, "RightUpperArm")            # shoulder
    m.box(8, 12, -3, 10, 21, -1, BARK, "RightUpperArm")
    m.box(10, 12, -3, 10, 21, -3, BARK_D, "RightUpperArm")
    m.box(8, 10, -4, 8, 11, -4, BARK_D, "RightUpperArm")           # twig fingers
    m.box(10, 9, -3, 11, 11, -3, BARK_D, "RightUpperArm")
    m.box(9, 10, -1, 9, 11, -1, BARK_D, "RightUpperArm")
    m.pivot("RightUpperArm", 9, 25, -1.5)
    m.pivot("LeftUpperArm", -8, 25, -1.5)
    m.mirror_x()
    # face: dark sockets with glowing square eyes, heavy brow, slot mouth with teeth
    m.face(-5, 19, -1, 22, SOCKET); m.face(1, 19, 5, 22, SOCKET)
    m.face(-4, 20, -2, 21, EYE); m.face(2, 20, 4, 21, EYE)
    m.box(-6, 23, -5, 6, 23, -5, BARK_D, "UpperTorso")           # brow ridge
    m.box(-1, 17, -5, 1, 19, -5, BARK_L, "UpperTorso")           # nose knot
    m.face(-4, 13, 4, 15, MOUTH)
    for x in (-3, -1, 1, 3):
        m.face(x, 14, x, 14, BARK_L)
    # moss tufts on both shoulders (a short drip on the left one), red mushroom on the right side
    m.box(7, 26, -2, 10, 28, 2, LEAF, "RightUpperArm")
    m.box(8, 29, -1, 9, 29, 1, LEAF_L, "RightUpperArm")
    m.box(-10, 26, -2, -7, 27, 1, LEAF, "LeftUpperArm")
    m.box(-9, 28, -1, -8, 28, 0, LEAF_L, "LeftUpperArm")
    m.box(-11, 23, -2, -11, 26, -1, LEAF_D, "LeftUpperArm")     # a short drip of moss over the shoulder
    m.box(7, 15, 1, 8, 16, 2, "#d9442f", "UpperTorso")
    m.box(7, 14, 1, 7, 14, 2, "#efe1bd", "UpperTorso")
    # canopy (Head) on a short neck
    m.box(-2, 26, -2, 2, 27, 2, BARK, "Head")
    canopy(m)
    # blossoms on the front lobes and the crown
    m.face(6, 38, 7, 39, BLOSSOM)
    m.face(-9, 35, -9, 35, BLOSSOM)
    m.face(1, 46, 2, 46, BLOSSOM)
    m.pivot("Head", 0.5, 27, 0.5)
    m.neon = {EYE}  # glowing details (Roblox Neon)
    return m
