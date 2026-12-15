from vox import Monster
from monsters._group_F import rbox, tube, underside

PURPLE, PURPLE_D, SPOT, PINK, BAND = "#6c3a78", "#55295f", "#a8669f", "#e09ac6", "#2a1a2c"
EYE_R, EYE_Y, PUPIL, WHITE = "#c8901a", "#f0c02a", "#2a1a22", "#fff6d8"
TENTACLES = {"RightUpperLeg", "LeftUpperLeg", "RightUpperArm", "LeftUpperArm", "Tail"}


def build():
    m = Monster("Kraken", rig="Float", height=14, boss=True,
                notes="Neon: eyes (#f0c02a) optional. Tentacles: arms = rising front-side pair, legs = front hooks, "
                      "Tail = rising back pair + back sprawl")
    # hub + lower body (eye section)
    m.box(-5, 5, -4, 5, 8, 6, PURPLE_D, "LowerTorso")
    m.pivot("LowerTorso", 0.5, 7, 0.5)
    rbox(m, -7, 9, -6, 7, 17, 8, PURPLE, "UpperTorso", r=2)
    m.pivot("UpperTorso", 0.5, 9, 0.5)
    # mantle (Head): tall egg with spots, dark band at its rim
    for (y0, y1, w, z0, z1, r) in [(18, 26, 9, -7, 10, 2), (27, 30, 8, -6, 9, 2), (31, 33, 7, -5, 8, 2),
                                   (34, 35, 5, -3, 6, 1), (36, 36, 3, -1, 4, 0)]:
        rbox(m, -w, y0, z0, w, y1, z1, PURPLE, "Head", r=r)
    m.paint(-12, 18, -12, 12, 18, 12, BAND)
    for (x, y) in [(-5, 28), (4, 22), (-7, 21), (1, 32), (5, 29)]:
        m.face(x, y, x + 1, y + 1, SPOT)
    m.pivot("Head", 0.5, 18, 1)
    # eyes: gold frames, dark slit, highlight
    for s in (1, -1):
        x0, x1 = (2, 7) if s > 0 else (-7, -2)
        m.box(x0, 10, -8, x1, 15, -7, EYE_R, "UpperTorso")
        m.box(x0 + 1, 11, -9, x1 - 1, 14, -8, EYE_Y, "UpperTorso")
        m.box(x0 + 1, 12, -9, x1 - 1, 12, -9, PUPIL, "UpperTorso")
        m.box(x0 + 2 if s < 0 else x1 - 2, 13, -9, x0 + 2 if s < 0 else x1 - 2, 13, -9, WHITE, "UpperTorso")
    # front hooks (legs): forward and down to the ground, the tip curls back up
    tube(m, "RightUpperLeg", [(4, 6, -4), (4, 6, -7), (6, 3, -10), (6, 2, -14), (7, 4, -16), (7, 7, -16)],
         [5, 5, 4, 4, 3, 2], PURPLE)
    m.pivot("RightUpperLeg", 4.5, 7, -3.5)
    # front-side tentacles (arms): out, then up beside the mantle, tip curling outward
    tube(m, "RightUpperArm", [(7, 11, -3), (14, 11, -3), (18, 15, -3), (18, 27, -3), (16, 30, -3), (13, 30, -3),
                              (13, 27, -3)], [5, 5, 4, 4, 3, 3, 2], PURPLE)
    m.pivot("RightUpperArm", 7.5, 12, -2.5)
    # back tentacles (Tail): a rising pair at the back sides and a sprawl on the ground
    tube(m, "Tail", [(6, 8, 8), (13, 8, 8), (15, 10, 10), (15, 23, 10), (13, 25, 10), (11, 25, 10)], [4, 4, 3, 3, 2, 2],
         PURPLE)
    tube(m, "Tail", [(3, 5, 7), (3, 2, 10), (3, 2, 16), (5, 2, 18), (8, 2, 18), (8, 4, 18)], [4, 3, 3, 3, 2, 2], PURPLE)
    m.pivot("Tail", 0.5, 7, 6)
    m.mirror_x()
    m.pivot("LeftUpperLeg", -3.5, 7, -3.5); m.pivot("LeftUpperArm", -6.5, 12, -2.5)
    underside(m, TENTACLES, PINK)
    # keep the pink only low down / on the hooks (fewer parts)
    for k, (c, p) in list(m.v.items()):
        if c == PINK and k[1] > 9 or (c == PINK and p == "Tail" and k[1] > 3):
            m.v[k] = (PURPLE, p)
    return m
