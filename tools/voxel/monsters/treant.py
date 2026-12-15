from vox import Monster
from monsters._group_B import oct_slab, lump

BARK, BARK_D, BARK_L = "#6e4526", "#4e2f18", "#85573a"
LEAF, LEAF_D, LEAF_L = "#5fae3a", "#3f8a2a", "#7cc84a"
EYE, SOCKET, MOUTH = "#ffb627", "#2a1a10", "#2a1a10"


def build():
    m = Monster("Treant", rig="Walk", height=12, boss=True)
    # root legs with toes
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
    # leaf tuft on the right shoulder, red mushroom on the left side
    m.box(7, 26, -2, 10, 28, 2, LEAF, "RightUpperArm")
    m.box(8, 29, -1, 9, 29, 1, LEAF_L, "RightUpperArm")
    m.box(-8, 15, 1, -7, 16, 2, "#d9442f", "UpperTorso")
    m.box(-7, 14, 1, -7, 14, 2, "#efe1bd", "UpperTorso")
    # canopy (Head): lumpy cluster of leaf blobs
    for (cx, y0, cz, rx, rz, h) in [(0, 27, 0, 11, 8, 9), (-5, 31, -2, 7, 6, 12), (5, 30, 2, 7, 6, 12),
                                    (0, 37, -3, 5, 5, 8), (9, 28, -3, 4, 4, 7), (-9, 28, 3, 4, 4, 7)]:
        lump(m, cx, y0, cz, rx, rz, h, LEAF, "Head")
    m.paint(-15, 27, -15, 15, 28, 15, LEAF_D)
    for (cx, cy, cz) in [(-5, 42, -2), (0, 44, -3), (9, 34, -3)]:
        m.paint(cx - 3, cy, cz - 3, cx + 3, cy + 3, cz + 3, LEAF_L)
    m.box(-1, 27, -1, 1, 28, 1, BARK, "Head")                     # neck into the canopy
    m.face(-6, 34, -5, 35, "#f08ab0")                              # blossom
    m.face(4, 31, 4, 31, "#f08ab0")
    m.pivot("Head", 0.5, 27, 0.5)
    return m
