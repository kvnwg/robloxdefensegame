from vox import Monster
from monsters._group_D import legs4

FUR, FUR_D, FUR_L = "#8c5833", "#6f4226", "#a06a40"
TAN, NOSE, CLAW, EYE = "#ecc98e", "#2a1e1c", "#efe8d8", "#1c1618"
L = 8


def build():
    m = Monster("CaveBear", rig="Walk", height=7.0)
    legs4(m, x0=2, x1=5, front_z=-7, back_z=4, depth=4, top=L, color=FUR_D)
    m.paint(-9, L - 3, -20, 9, L - 1, 20, FUR)                    # upper legs body-coloured
    for z0 in (-7, 4):                                            # cream claws at the front of each paw
        part = "RightUpperArm" if z0 < 0 else "RightUpperLeg"
        for x in (2, 4):
            m.box(x, 0, z0 - 1, x, 0, z0 - 1, CLAW, part)
        m.box(5, 0, z0 - 1, 5, 0, z0 - 1, CLAW, part)
    # tall heavy body with a shoulder hump
    m.box(-5, L, -8, 5, L + 9, 8, FUR, "UpperTorso")
    m.box(-4, L + 10, -7, 4, L + 10, 3, FUR, "UpperTorso")
    m.box(-3, L + 11, -6, 3, L + 11, 0, FUR_L, "UpperTorso")       # hump
    m.box(-5, L + 6, -8, -5, L + 6, 8, FUR_D, "UpperTorso")        # darker fur bands on the flanks
    m.box(5, L + 6, -8, 5, L + 6, 8, FUR_D, "UpperTorso")
    m.box(5, L + 2, -3, 5, L + 2, 6, FUR_D, "UpperTorso")
    m.set_part(-6, L - 1, 3, 6, L + 12, 9, "LowerTorso")
    m.pivot("UpperTorso", 0.5, L, 0.5)
    m.pivot("LowerTorso", 0.5, L + 5, 6)
    # big boxy head at the front top
    m.box(-5, L + 5, -14, 5, L + 14, -8, FUR, "Head")
    m.box(-4, L + 15, -13, 4, L + 15, -9, FUR_L, "Head")
    # tan muzzle, black nose, mouth
    m.box(-3, L + 5, -16, 3, L + 9, -15, TAN, "Head")
    m.box(-1, L + 8, -17, 1, L + 9, -17, NOSE, "Head")
    m.pivot("Head", 0.5, L + 7, -8)
    # round ears, tan fronts
    m.box(3, L + 16, -12, 5, L + 17, -11, FUR, "RightEar")
    m.box(3, L + 16, -12, 5, L + 17, -12, TAN, "RightEar")
    m.pivot("RightEar", 4, L + 16, -11.5)
    # stubby tail
    m.box(0, L + 7, 9, 0, L + 8, 9, FUR_D, "Tail")
    m.pivot("Tail", 0.5, L + 7.5, 9)
    m.mirror_x()
    m.pivot("LeftEar", -3, L + 16, -11.5)
    # mouth + eyes
    m.face(0, L + 6, 0, L + 7, NOSE)
    m.face(-1, L + 6, 1, L + 6, NOSE)
    m.face(-4, L + 11, -3, L + 12, EYE); m.face(3, L + 11, 4, L + 12, EYE)
    m.face(-4, L + 12, -4, L + 12, "#ffffff"); m.face(4, L + 12, 4, L + 12, "#ffffff")
    return m
