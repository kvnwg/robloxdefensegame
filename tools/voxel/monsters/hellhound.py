from vox import Monster
from monsters._group_D import legs4

HIDE, HIDE_D, HIDE_L = "#48435e", "#36324a", "#5a5574"
EYE, HORN, MOUTH, FANG = "#f5b830", "#d9cf9e", "#8a2030", "#f1ead8"
RED, ORANGE, YELLOW = "#d6382a", "#f07a28", "#fbc444"
L = 7


def build():
    m = Monster("Hellhound", rig="Walk", height=5.0)
    legs4(m, x0=2, x1=4, front_z=-5, back_z=2, depth=3, top=L, color=HIDE, paw=HIDE_D, paw_h=2, paw_fwd=1)
    # short sturdy body
    m.box(-4, L, -6, 4, L + 5, 5, HIDE, "UpperTorso")
    m.set_part(-5, L - 1, 1, 5, L + 7, 6, "LowerTorso")
    m.pivot("UpperTorso", 0.5, L, 0.5)
    m.pivot("LowerTorso", 0.5, L + 3, 3)
    # big boxy head held high, broad snout
    m.box(-5, L + 3, -12, 5, L + 11, -6, HIDE, "Head")
    m.box(-3, L + 3, -15, 3, L + 6, -13, HIDE_L, "Head")        # snout
    m.box(-1, L + 6, -16, 1, L + 7, -15, HIDE_D, "Head")        # nose
    m.box(-3, L + 3, -15, 3, L + 3, -12, MOUTH, "Head")         # red mouth line / jaw
    m.box(2, L + 2, -14, 2, L + 2, -14, FANG, "Head")
    m.pivot("Head", 0.5, L + 4, -6)
    # horns rising from the top corners of the head, curving outward
    m.box(3, L + 12, -11, 5, L + 14, -9, HORN, "Head")
    m.box(4, L + 15, -10, 6, L + 17, -9, HORN, "Head")
    m.box(6, L + 18, -10, 6, L + 19, -9, HORN, "Head")
    # flame crest from the back of the head down the spine: red outside, orange, yellow tips
    m.box(-2, L + 12, -8, 2, L + 13, -6, RED, "Head")
    m.box(-1, L + 14, -8, 1, L + 15, -7, ORANGE, "Head")
    m.box(-2, L + 6, -5, 2, L + 10, 1, RED, "UpperTorso")
    m.box(-1, L + 11, -5, 1, L + 14, -1, ORANGE, "UpperTorso")
    m.box(0, L + 15, -4, 0, L + 17, -2, YELLOW, "UpperTorso")
    m.box(-2, L + 6, 2, 2, L + 8, 5, RED, "LowerTorso")
    m.box(-1, L + 9, 2, 1, L + 10, 4, ORANGE, "LowerTorso")
    # flaming tail rising behind
    m.box(-1, L + 4, 6, 1, L + 6, 7, HIDE, "Tail")
    m.box(-1, L + 7, 7, 1, L + 9, 8, RED, "Tail")
    m.box(-1, L + 10, 8, 1, L + 13, 9, ORANGE, "Tail")
    m.box(-1, L + 14, 8, 1, L + 18, 9, YELLOW, "Tail")
    m.box(0, L + 19, 8, 0, L + 20, 8, YELLOW, "Tail")
    m.pivot("Tail", 0.5, L + 5, 6)
    m.mirror_x()
    # glowing yellow eyes with dark brows
    m.face(-5, L + 7, -2, L + 8, EYE); m.face(2, L + 7, 5, L + 8, EYE)
    m.face(-5, L + 9, -2, L + 9, HIDE_D); m.face(2, L + 9, 5, L + 9, HIDE_D)
    m.neon = {"#fbc444", "#f5b830", "#f07a28"}  # glowing details (Roblox Neon)
    return m
