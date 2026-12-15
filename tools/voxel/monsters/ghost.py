from vox import Monster
from monsters._group_B import stack, oct_slab, eye

BODY, BODY_D, BODY_L = "#d8e6f2", "#aac4dc", "#eef5fb"
EYE, BLUSH = "#1e1e2a", "#f0a0b0"


def build():
    m = Monster("Ghost", rig="Float", height=4.5)
    # wavy hem (LowerTorso): sheet with darker tendrils hanging below
    oct_slab(m, 2, 3, 7, 6, 3, BODY, "LowerTorso")
    for (x0, x1, z0, z1) in [(-6, -4, -6, -5), (-1, 1, -6, -5), (4, 6, -6, -5), (6, 7, -1, 2), (-7, -6, -1, 2),
                             (-3, 3, 5, 6)]:
        m.box(x0, 0, z0, x1, 1, z1, BODY_D, "LowerTorso")
    m.pivot("LowerTorso", 0.5, 3, 0.5)
    # body + tall domed head
    oct_slab(m, 4, 9, 7, 6, 3, BODY, "UpperTorso")
    m.pivot("UpperTorso", 0.5, 4, 0.5)
    stack(m, [(10, 14, 6, 5, 2), (15, 16, 4, 4, 2), (17, 17, 2, 2, 1)], BODY, "Head")
    m.pivot("Head", 0.5, 10, 0.5)
    # stubby raised arms
    m.box(7, 9, -1, 8, 11, 1, BODY, "RightUpperArm")
    m.box(8, 12, -1, 9, 13, 1, BODY, "RightUpperArm")
    m.pivot("RightUpperArm", 7.5, 10, 0.5)
    m.pivot("LeftUpperArm", -6.5, 10, 0.5)
    m.mirror_x()
    # face: tall slanted eyes, big open mouth, blush
    eye(m, -4, 10, 2, 4, EYE, "#ffffff")
    eye(m, 2, 10, 2, 4, EYE, "#ffffff", shine_right=True)
    m.face(-2, 12, -2, 13, EYE); m.face(1, 12, 1, 13, EYE)
    m.face(-1, 5, 1, 8, EYE)
    m.face(-5, 8, -4, 8, BLUSH); m.face(4, 8, 5, 8, BLUSH)
    return m
