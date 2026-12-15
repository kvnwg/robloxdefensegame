from vox import Monster
from monsters._group_B import oct_slab, stack, eye

RED, RED_D, SPOT = "#cf3a35", "#a82a2a", "#f3e6cc"
STEM, STEM_D, EYE, BLUSH, MOUTH = "#efe1bd", "#d6c49a", "#1e1e2a", "#f08a9a", "#7a2a2a"


def build():
    m = Monster("Shroomling", rig="Walk", height=3.2)
    # stubby legs
    m.box(1, 0, -2, 3, 1, 1, STEM_D, "RightUpperLeg")
    m.pivot("RightUpperLeg", 2.5, 2, 0)
    m.pivot("LeftUpperLeg", -1.5, 2, 0)
    # stem body
    oct_slab(m, 2, 2, 4, 3, 1, STEM_D, "LowerTorso")
    m.pivot("LowerTorso", 0.5, 2.5, 0.5)
    oct_slab(m, 3, 9, 4, 4, 1, STEM, "UpperTorso")
    m.pivot("UpperTorso", 0.5, 3, 0.5)
    # stubby arms
    m.box(5, 4, -1, 6, 6, 0, STEM, "RightUpperArm")
    m.pivot("RightUpperArm", 6, 7, 0)
    m.pivot("LeftUpperArm", -5, 7, 0)
    # cap (Head): tall dome with a darker rim underneath
    stack(m, [(10, 10, 7, 7, 3), (11, 13, 8, 8, 3), (14, 15, 7, 7, 3), (16, 16, 6, 6, 3), (17, 17, 4, 4, 2)],
          RED, "Head", cz=1)
    oct_slab(m, 10, 10, 7, 7, 3, RED_D, "Head", cz=1)
    m.pivot("Head", 0.5, 10, 0.5)
    m.mirror_x()
    # big cream spots, asymmetric like the art
    for (x0, y0, z0, x1, y1, z1) in [(-2, 17, -2, 1, 17, 1), (-8, 12, -2, -8, 13, 2),
                                     (2, 13, -7, 5, 15, -5), (-6, 11, -7, -3, 12, -6)]:
        m.paint(x0, y0, z0, x1, y1, z1, SPOT, only=RED)
    # face on the stem front
    eye(m, -3, 5, 2, 3, EYE, "#ffffff")
    eye(m, 2, 5, 2, 3, EYE, "#ffffff")
    m.face(0, 4, 0, 4, MOUTH)
    m.face(-4, 4, -4, 4, BLUSH); m.face(4, 4, 4, 4, BLUSH)
    return m
