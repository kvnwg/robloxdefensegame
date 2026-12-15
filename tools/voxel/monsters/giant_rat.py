from vox import Monster
from monsters._group_D import legs4

FUR, FUR_D, FUR_L = "#8d8d86", "#74746e", "#a3a39b"
PINK, PINK_D, RED, WHISK, TOOTH = "#ec7896", "#d35c7c", "#c93a3a", "#262230", "#f1ead8"
L = 7


def build():
    m = Monster("GiantRat", rig="Walk", height=4.0)
    legs4(m, x0=2, x1=4, front_z=-4, back_z=2, depth=3, top=L, color=FUR_D, paw=PINK, paw_h=2, paw_fwd=1)
    # boxy body, darker back
    m.box(-4, L, -5, 4, L + 6, 6, FUR, "UpperTorso")
    m.box(-3, L + 7, -4, 3, L + 7, 5, FUR_D, "UpperTorso")
    m.set_part(-5, L - 1, 1, 5, L + 8, 7, "LowerTorso")
    m.pivot("UpperTorso", 0.5, L, 0.5)
    m.pivot("LowerTorso", 0.5, L + 3, 4)
    # big head
    m.box(-5, L - 1, -11, 5, L + 7, -6, FUR, "Head")
    m.box(-4, L + 8, -10, 4, L + 8, -7, FUR_D, "Head")
    m.box(-2, L - 1, -13, 2, L + 2, -12, FUR_L, "Head")          # snout
    m.box(-1, L + 1, -14, 1, L + 2, -14, PINK_D, "Head")         # nose
    m.box(-1, L - 3, -12, 1, L - 2, -12, TOOTH, "Head")          # buck teeth
    m.box(4, L, -13, 8, L + 1, -13, WHISK, "Head")               # thick whiskers
    m.pivot("Head", 0.5, L + 3, -6)
    # huge ears, pink inside
    m.box(3, L + 9, -10, 6, L + 15, -9, FUR, "RightEar")
    m.box(4, L + 10, -10, 5, L + 14, -10, PINK, "RightEar")
    m.pivot("RightEar", 4.5, L + 9, -9.5)
    # thick pink tail rising behind
    m.box(-1, L + 3, 7, 1, L + 5, 9, PINK, "Tail")
    m.box(-1, L + 5, 10, 1, L + 7, 12, PINK, "Tail")
    m.box(0, L + 7, 13, 0, L + 9, 15, PINK, "Tail")
    m.box(0, L + 9, 16, 0, L + 9, 17, PINK_D, "Tail")
    m.pivot("Tail", 0.5, L + 4, 7)
    m.mirror_x()
    m.pivot("LeftEar", -3.5, L + 9, -9.5)
    # eyes with red markings
    m.face(-4, L + 4, -2, L + 5, "#f4f0e6"); m.face(2, L + 4, 4, L + 5, "#f4f0e6")
    m.face(-3, L + 4, -2, L + 4, "#1c1820"); m.face(2, L + 4, 3, L + 4, "#1c1820")
    m.face(-5, L + 3, -2, L + 3, RED); m.face(2, L + 3, 5, L + 3, RED)
    m.face(-4, L + 6, -3, L + 6, RED); m.face(3, L + 6, 4, L + 6, RED)
    return m
