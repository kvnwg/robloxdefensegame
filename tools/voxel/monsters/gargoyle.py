from vox import Monster
from monsters._group_F import rows

STONE, STONE_D, STONE_L, PED, PED_L = "#8b897d", "#6f6d63", "#a3a195", "#4e4c48", "#77756c"
WING, WING_D, MOSS, EYE, MOUTH = "#5f5e59", "#4c4b47", "#7cc040", "#ffb020", "#2a2030"


def build():
    m = Monster("Gargoyle", rig="Hop", height=8, notes="Hops on its plinth (LowerTorso). Neon: eyes (#ffb020)")
    # plinth (LowerTorso)
    m.box(0, 0, -9, 10, 1, 6, PED, "LowerTorso")
    m.box(0, 2, -8, 9, 2, 5, PED_L, "LowerTorso")
    m.pivot("LowerTorso", 0.5, 2, 0.5)
    # crouched legs: thigh up to the knee, clawed foot on the plinth edge
    m.box(2, 3, -4, 5, 8, 1, STONE, "RightUpperLeg")
    m.box(2, 3, -7, 5, 4, -5, STONE_L, "RightUpperLeg")
    m.carve(3, 3, -7, 3, 4, -7)
    m.pivot("RightUpperLeg", 3.5, 8, -1)
    # hunched body
    m.box(0, 7, -3, 5, 14, 3, STONE, "UpperTorso")
    m.box(0, 7, 2, 5, 13, 3, STONE_D, "UpperTorso")
    m.pivot("UpperTorso", 0.5, 7, 0)
    # arms hanging between the knees, hands on the plinth
    m.box(6, 6, -3, 8, 14, 1, STONE, "RightUpperArm")
    m.box(5, 3, -7, 7, 5, -4, STONE_L, "RightUpperArm")
    m.box(6, 5, -4, 7, 6, -2, STONE, "RightUpperArm")
    m.pivot("RightUpperArm", 7, 14, -1)
    # head: big block, jaw jutting forward, horns back
    m.box(0, 15, -6, 5, 22, 2, STONE, "Head")
    m.box(0, 14, -8, 4, 17, -7, STONE, "Head")
    m.box(0, 20, -7, 5, 20, -7, STONE_D, "Head")                         # brow ridge
    m.box(3, 23, -3, 5, 24, 0, WING, "Head")                             # horns
    m.box(4, 25, -2, 5, 27, 1, WING, "Head")
    m.box(5, 28, 0, 5, 29, 2, WING_D, "Head")
    m.pivot("Head", 0.5, 15, -1)
    # wings: tall bat wings with spiky tops
    spec = [(9, 4, 8), (10, 4, 11), (11, 4, 13), (12, 4, 15), (13, 4, 16), (14, 5, 17), (15, 5, 17), (16, 5, 17),
            (17, 6, 17), (18, 6, 17), (19, 6, 17), (20, 7, 16), (21, 7, 16), (22, 7, 11), (22, 13, 16),
            (23, 7, 10), (23, 14, 16), (24, 7, 9), (24, 15, 16), (25, 7, 8), (25, 16, 16), (26, 7, 7)]
    rows(m, "RightWing", 5, [(y + 2, a, b) for (y, a, b) in spec], WING)
    rows(m, "RightWing", 5, [(9, 4, 6), (10, 4, 7)], WING)
    m.box(4, 11, 5, 4, 20, 5, WING_D, "RightWing")
    m.pivot("RightWing", 4, 12, 5.5)
    m.mirror_x()
    m.pivot("LeftWing", -3, 12, 5.5)
    m.pivot("LeftUpperLeg", -2.5, 8, -1); m.pivot("LeftUpperArm", -6, 14, -1)
    # face: dark sockets with glowing eyes, wide grin
    m.face(-4, 18, -2, 19, MOUTH); m.face(2, 18, 4, 19, MOUTH)
    m.face(-3, 18, -3, 18, EYE); m.face(3, 18, 3, 18, EYE)
    m.face(-4, 16, 4, 16, MOUTH)
    m.face(-4, 14, 4, 15, STONE_L)
    # moss
    for (x0, y0, z0, x1, y1, z1) in [(-3, 22, -3, -1, 22, -1), (6, 14, -2, 7, 14, -1),
                                     (-5, 8, -4, -4, 8, -3), (-9, 2, -8, -8, 2, -7), (3, 8, -1, 4, 8, 0)]:
        m.paint(x0, y0, z0, x1, y1, z1, MOSS)
    m.neon = {"#ffb020"}  # glowing details (Roblox Neon)
    return m
