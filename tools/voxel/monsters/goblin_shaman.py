from vox import Monster
from monsters._group_goblinoid import (GOB_SKIN_D, GOB_ARM, PUPIL, goblin_head, goblin_ear, mirror_pivots)

ROBE, COLLAR = "#cf4c3e", "#ebe4c1"
BAND = "#c6b48a"
F_RED, F_YELLOW, F_GREEN, F_TIP = "#cf4c3e", "#f1ba3e", "#68a645", "#f6e4c6"
WOOD, BONE, ORB = "#7c5329", "#f0e4c8", "#96fca8"


def build():
    m = Monster("GoblinShaman", rig="Walk", height=5.5)
    # bare green feet shuffling under the long robe
    m.box(1, 0, -4, 3, 0, 0, GOB_SKIN_D, "RightUpperLeg")
    mirror_pivots(m, "RightUpperLeg", 2.5, 4, -1.5)
    # long red robe: a wider skirt to the ankles, chest under the head, cream V collar
    m.box(-5, 1, -3, 5, 5, 2, ROBE, "LowerTorso")
    m.pivot("LowerTorso", 0.5, 5, 0.5)
    m.box(-5, 6, -3, 5, 10, 2, ROBE, "UpperTorso")
    m.box(-6, 10, -1, 6, 10, 1, ROBE, "UpperTorso")                # shoulders under the head
    m.pivot("UpperTorso", 0.5, 6, 0.5)
    # green arms hanging clear of the head, darker hands
    m.box(7, 5, -1, 8, 10, 1, GOB_ARM, "RightUpperArm")
    m.box(7, 5, -1, 8, 6, 1, GOB_SKIN_D, "RightUpperArm")
    mirror_pivots(m, "RightUpperArm", 8, 11, 0.5)
    # the goblin head (a little shorter: the headband sits on top), ears set back so the staff clears them
    goblin_head(m, 11, h=10, fangs=False)
    goblin_ear(m, 7, 15, 2)
    m.mirror_x(parts={"RightUpperLeg", "RightUpperArm", "RightEar"})
    m.box(-1, 9, -4, 1, 9, -4, COLLAR, "UpperTorso")                # cream V collar under the chin
    m.box(0, 8, -4, 0, 8, -4, COLLAR, "UpperTorso")
    # feather headdress: a flat tan band over the head, four feathers with cream tips in a row
    m.box(-5, 21, -6, 5, 22, 4, BAND, "Head")
    m.box(-6, 21, -5, 6, 22, 3, BAND, "Head")
    for (x0, top, c) in ((3, 28, F_RED), (1, 29, F_YELLOW), (-1, 28, F_RED), (-3, 26, F_GREEN)):
        m.box(x0, 23, -4, x0 + 1, top - 1, -4, c, "Head")
        m.box(x0, top, -4, x0 + 1, top, -4, F_TIP, "Head")
    # staff in the right fist: wood from the ground to above the head, a little skull, a glowing orb
    m.box(7, 1, -2, 8, 26, -2, WOOD, "RightUpperArm")
    m.box(7, 27, -3, 9, 29, -1, BONE, "RightUpperArm")
    m.face(7, 28, 7, 28, PUPIL)
    m.face(9, 28, 9, 28, PUPIL)
    m.box(7, 31, -4, 9, 33, 0, ORB, "RightUpperArm")
    m.box(6, 31, -3, 10, 33, -1, ORB, "RightUpperArm")
    m.box(7, 30, -3, 9, 34, -1, ORB, "RightUpperArm")
    m.neon = {ORB}
    return m
