from vox import Monster
from monsters._group_goblinoid import PUPIL, rbox, vbox, mirror_pivots

SKIN, SKIN_D, ARM = "#74a06a", "#4f7548", "#679161"     # orc greens: head, ear holes / fists, arms
TUNIC = "#5f8c57"
EYE, TUSK, HAIR, TIE = "#f2b630", "#f1e4c8", PUPIL, "#c8402e"
STRAP, BELT, LEG, FLAP, BUCKLE = "#6b4424", "#53371c", "#5e3c22", "#915a37", "#f0b83a"
BOOT = "#4c5262"
STEEL, STEEL_D, STEEL_E = "#adb4c1", "#7c8794", "#75838a"
BONE, WOOD, CAP = "#f0e4c8", "#7c5329", "#4c5361"


def build():
    m = Monster("Orc", rig="Walk", height=6.5)
    # ---- legs: wide dark brown trousers, slate boots poking forward and out ----
    m.box(1, 2, -2, 6, 6, 3, LEG, "RightUpperLeg")
    m.box(1, 0, -4, 7, 1, 3, BOOT, "RightUpperLeg")
    mirror_pivots(m, "RightUpperLeg", 4, 7, 1)
    # ---- hips: trousers top under a dark belt, a leather flap hanging over the thighs ----
    m.box(-7, 7, -3, 7, 7, 2, LEG, "LowerTorso")
    m.box(-8, 8, -4, 8, 8, 3, BELT, "LowerTorso")
    m.box(-3, 2, -4, 3, 7, -4, FLAP, "LowerTorso")
    m.pivot("LowerTorso", 0.5, 8, 0.5)
    # ---- chest: dark green tunic as wide as the head, shoulders under it ----
    vbox(m, -8, 9, -4, 8, 16, 3, TUNIC, "UpperTorso")
    m.box(-10, 17, -3, 10, 17, 2, TUNIC, "UpperTorso")
    m.pivot("UpperTorso", 0.5, 9, 0.5)
    # ---- arms: long, a shade darker, two leather bracer bands, dark fists; a gap from the tunic ----
    m.box(11, 6, -1, 13, 17, 1, ARM, "RightUpperArm")
    for y in (9, 11):
        m.box(11, y, -1, 13, y, 1, BELT, "RightUpperArm")
    m.box(11, 6, -1, 13, 7, 1, SKIN_D, "RightUpperArm")
    mirror_pivots(m, "RightUpperArm", 12.5, 18, 0.5)
    # ---- head: wide chamfered block, heavy brow, deep-set gold eyes, jutting jaw, big tusks ----
    y0 = 18
    rbox(m, -8, y0, -5, 8, y0 + 12, 4, SKIN, "Head")
    m.box(-7, y0 + 7, -6, 7, y0 + 9, -6, SKIN, "Head")            # brow ridge
    m.box(-6, y0 + 1, -6, 6, y0 + 4, -6, SKIN, "Head")            # jaw
    for (xa, xb, xp) in ((3, 5, 4), (-5, -3, -4)):
        m.face(xa, y0 + 5, xb, y0 + 6, EYE)
        m.face(xp, y0 + 5, xp, y0 + 6, PUPIL)
    m.face(-3, y0 + 2, 3, y0 + 3, PUPIL)                         # mouth: a wide dark gap
    m.box(4, y0 + 2, -7, 5, y0 + 5, -7, TUSK, "Head")             # tusks rising from the mouth corners
    m.box(-5, y0 + 2, -7, -4, y0 + 5, -7, TUSK, "Head")
    # small square ears: a ring with a dark hole
    for sx in (9, -9):
        m.box(sx, y0 + 5, -1, sx, y0 + 7, 1, SKIN, "Head")
        m.box(sx, y0 + 6, 0, sx, y0 + 6, 0, SKIN_D, "Head")
    # black topknot (a bun, a tuft set back) with a red tie
    m.box(-2, y0 + 13, -2, 2, y0 + 15, 2, HAIR, "Head")
    m.box(-1, y0 + 16, 0, 1, y0 + 18, 2, HAIR, "Head")
    m.box(-2, y0 + 16, 1, -2, y0 + 17, 1, TIE, "Head")
    m.pivot("Head", 0.5, y0, 0)
    m.mirror_x(parts={"RightUpperLeg", "RightUpperArm"})
    # ---- diagonal strap from the right shoulder to the left hip, gold buckle on the belt ----
    for (y, xa, xb) in ((16, 5, 7), (15, 4, 5), (14, 2, 4), (13, 1, 2), (12, -1, 1), (11, -2, -1), (10, -4, -2),
                        (9, -7, -4)):
        m.box(xa, y, -5, xb, y, -5, STRAP, "UpperTorso")
    m.box(-1, 7, -5, 1, 8, -5, BUCKLE, "LowerTorso")
    # ---- left shoulder: massive steel pauldron with two bone spikes ----
    m.box(-17, 15, -4, -11, 20, 4, STEEL, "LeftUpperArm")
    m.box(-17, 15, -4, -11, 15, 4, STEEL_D, "LeftUpperArm")
    for z in (-2, 1):
        m.box(-15, 21, z, -14, 23, z + 1, BONE, "LeftUpperArm")
        m.box(-15, 24, z, -15, 24, z, BONE, "LeftUpperArm")
    # ---- right fist: double-bladed battle axe on a long haft ----
    m.box(13, 4, -3, 14, 28, -2, WOOD, "RightUpperArm")
    m.box(11, 6, -4, 14, 8, -1, SKIN_D, "RightUpperArm")          # fist around the haft
    m.box(13, 29, -4, 14, 30, -1, CAP, "RightUpperArm")           # cap on the haft top
    m.box(11, 23, -3, 12, 27, -2, STEEL, "RightUpperArm")         # small back blade
    m.box(15, 21, -3, 16, 28, -2, STEEL, "RightUpperArm")         # blade neck
    m.box(17, 17, -3, 19, 29, -2, STEEL, "RightUpperArm")         # blade
    m.box(20, 14, -3, 20, 30, -2, STEEL_E, "RightUpperArm")       # bearded cutting edge, rounded corners
    m.box(21, 15, -3, 21, 29, -2, STEEL_E, "RightUpperArm")
    return m
