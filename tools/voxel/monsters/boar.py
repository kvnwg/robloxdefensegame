from vox import Monster
from monsters._group_D import legs4

HIDE, HIDE_D, MANE = "#8e5a32", "#74462a", "#5e351c"
SNOUT, NOSTRIL, TUSK, HOOF = "#e8789a", "#b84a6e", "#efe6cf", "#2b2233"
L = 6  # leg height: body starts here


def build():
    m = Monster("Boar", rig="Walk", height=4.5)
    legs4(m, x0=2, x1=4, front_z=-5, back_z=3, depth=3, top=L, color=HIDE, paw=HOOF, paw_h=2, paw_fwd=1)
    # bulky barrel body
    m.box(-5, L, -7, 5, L + 7, 7, HIDE, "UpperTorso")
    m.box(-4, L + 8, -6, 4, L + 8, 6, HIDE, "UpperTorso")
    m.set_part(-6, L - 1, 3, 6, L + 10, 8, "LowerTorso")
    m.pivot("UpperTorso", 0.5, L, 0.5)
    m.pivot("LowerTorso", 0.5, L + 4, 5)
    # bristly dark mane along the spine, tallest at the shoulders
    m.box(-1, L + 9, -6, 1, L + 11, -2, MANE, "UpperTorso")
    m.box(-1, L + 9, -1, 1, L + 10, 2, MANE, "UpperTorso")
    m.box(-1, L + 9, 3, 1, L + 9, 6, MANE, "LowerTorso")
    # a few speckles on the flanks
    for (y, z) in ((L + 6, -4), (L + 3, 0), (L + 5, 5)):
        m.box(5, y, z, 5, y, z, MANE, "LowerTorso" if z >= 3 else "UpperTorso")
    # big low head
    m.box(-5, L, -12, 5, L + 7, -8, HIDE, "Head")
    m.box(-4, L + 8, -11, 4, L + 8, -8, HIDE, "Head")
    # big pink snout
    m.box(-3, L - 1, -15, 3, L + 4, -13, SNOUT, "Head")
    m.box(-2, L + 1, -15, -1, L + 2, -15, NOSTRIL, "Head")
    m.box(1, L + 1, -15, 2, L + 2, -15, NOSTRIL, "Head")
    # tusks curving up beside the snout
    m.box(4, L - 1, -15, 5, L + 2, -13, TUSK, "Head")
    m.box(5, L + 3, -16, 6, L + 5, -15, TUSK, "Head")
    m.pivot("Head", 0.5, L + 4, -8)
    # ears
    m.box(3, L + 9, -10, 4, L + 10, -9, MANE, "RightEar")
    m.box(4, L + 11, -10, 5, L + 11, -10, MANE, "RightEar")
    m.pivot("RightEar", 3.5, L + 9, -9.5)
    # stubby tail
    m.box(0, L + 5, 8, 0, L + 7, 9, MANE, "Tail")
    m.pivot("Tail", 0.5, L + 6, 8)
    m.mirror_x()
    m.pivot("LeftEar", -2.5, L + 9, -9.5)
    # eyes: white with black pupil, dark brow
    m.face(-4, L + 5, -3, L + 6, "#f4f0e6"); m.face(3, L + 5, 4, L + 6, "#f4f0e6")
    m.face(-3, L + 5, -3, L + 6, "#1e1a24"); m.face(3, L + 5, 3, L + 6, "#1e1a24")
    m.face(-4, L + 7, -2, L + 7, MANE); m.face(2, L + 7, 4, L + 7, MANE)
    return m
