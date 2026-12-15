from vox import Monster
from monsters._group_B import oct_slab

BARK, BARK_D, BARK_L = "#6e4526", "#4e2f18", "#85573a"
LEAF, LEAF_D, LEAF_L = "#5fae3a", "#3f8a2a", "#7cc84a"
EYE, SOCKET, MOUTH = "#ffb627", "#2a1a10", "#2a1a10"


def build():
    m = Monster("Treant", rig="Walk", height=12, boss=True)
    # root legs with toes
    m.box(2, 0, -2, 5, 8, 2, BARK, "RightUpperLeg")
    m.box(2, 0, -4, 3, 0, -3, BARK_D, "RightUpperLeg")
    m.box(5, 0, -4, 5, 1, -3, BARK_D, "RightUpperLeg")
    m.box(6, 0, -1, 7, 0, 0, BARK_D, "RightUpperLeg")
    m.box(5, 2, -2, 5, 8, -2, BARK_D, "RightUpperLeg")
    m.pivot("RightUpperLeg", 4, 9, 0.5)
    m.pivot("LeftUpperLeg", -3, 9, 0.5)
    # hips + trunk
    oct_slab(m, 9, 10, 6, 4, 1, BARK, "LowerTorso")
    m.pivot("LowerTorso", 0.5, 10, 0.5)
    oct_slab(m, 11, 26, 6, 4, 1, BARK, "UpperTorso")
    oct_slab(m, 25, 26, 7, 5, 2, BARK, "UpperTorso")             # shoulders flare
    m.pivot("UpperTorso", 0.5, 11, 0.5)
    # bark grooves (vertical dark strips)
    for x in (2, 6):
        m.paint(x, 9, -6, x, 24, 6, BARK_D)
    m.paint(4, 11, 3, 4, 26, 6, BARK_D)
    # branch arms hanging down, twig fingers
    m.box(8, 13, -1, 9, 25, 1, BARK, "RightUpperArm")
    m.box(8, 13, -1, 8, 25, -1, BARK_D, "RightUpperArm")
    m.box(8, 11, -2, 8, 12, -2, BARK_D, "RightUpperArm")
    m.box(9, 11, 0, 10, 12, 0, BARK_D, "RightUpperArm")
    m.box(8, 10, 1, 8, 12, 1, BARK_D, "RightUpperArm")
    m.pivot("RightUpperArm", 8.5, 26, 0.5)
    m.pivot("LeftUpperArm", -7.5, 26, 0.5)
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
    for (cx, cy, cz, rx, ry, rz) in [(0, 33, 0, 11, 6, 8), (-6, 36, -2, 6, 5, 6), (5, 37, 1, 7, 5, 6),
                                     (-1, 40, 0, 6, 3, 5), (8, 32, -3, 4, 4, 4), (-9, 31, 2, 4, 4, 4)]:
        m.ell(cx, cy, cz, rx, ry, rz, LEAF, "Head")
    m.paint(-15, 27, -15, 15, 29, 15, LEAF_D)
    m.paint(-15, 40, -15, 15, 45, 15, LEAF_L)
    m.box(-1, 27, -1, 1, 28, 1, BARK, "Head")                     # neck into the canopy
    m.face(-6, 34, -5, 35, "#f08ab0")                              # blossom
    m.face(4, 31, 4, 31, "#f08ab0")
    m.pivot("Head", 0.5, 27, 0.5)
    return m
