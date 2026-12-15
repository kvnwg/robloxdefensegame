from vox import Monster
from monsters._group_D import legs4

FUR, FUR_D, FUR_L = "#a9b6c8", "#8592a6", "#c3cdda"
CREAM, PAW, NOSE, EYE = "#ece3cf", "#4e5868", "#26222c", "#f2b632"
L = 8   # leg height: long legs like the sheet (legs ~1.3x the body's height)


def build():
    m = Monster("Wolf", rig="Walk", height=4.5)
    y = L - 6   # everything above the legs was drawn for 6-voxel legs
    # slim grey legs with dark paws
    legs4(m, x0=1, x1=2, front_z=-5, back_z=2, depth=2, top=L, color=FUR, paw=PAW, paw_h=2, paw_fwd=1)
    # body: front half UpperTorso, rear half LowerTorso
    m.box(-3, 6 + y, -6, 3, 11 + y, 5, FUR, "UpperTorso")
    m.box(-2, 12 + y, -5, 2, 12 + y, 4, FUR_D, "UpperTorso")           # darker ridge along the back
    m.box(-2, 5 + y, -7, 2, 9 + y, -7, CREAM, "UpperTorso")             # cream chest ruff
    m.box(-1, 4 + y, -6, 1, 5 + y, -5, CREAM, "UpperTorso")             # ruff tuft under the chest
    m.set_part(-4, 5 + y, 1, 4, 13 + y, 7, "LowerTorso")
    m.pivot("UpperTorso", 0.5, 6 + y, 0.5)
    m.pivot("LowerTorso", 0.5, 9 + y, 3)
    # big head held high and forward
    m.box(-4, 10 + y, -12, 4, 17 + y, -6, FUR, "Head")
    m.box(-4, 10 + y, -12, 4, 11 + y, -7, CREAM, "Head")               # cream cheeks / jaw
    m.box(-2, 10 + y, -15, 2, 12 + y, -13, FUR_L, "Head")              # muzzle
    m.box(-2, 10 + y, -15, 2, 10 + y, -13, CREAM, "Head")
    m.box(-1, 12 + y, -16, 1, 13 + y, -15, NOSE, "Head")               # big black nose
    m.box(-4, 18 + y, -10, 4, 18 + y, -7, FUR_D, "Head")               # brow / top ridge
    m.pivot("Head", 0.5, 11 + y, -6)
    # ears: tall, pointed, cream inside
    m.box(2, 19 + y, -10, 4, 20 + y, -8, FUR_D, "RightEar")
    m.box(3, 21 + y, -10, 4, 22 + y, -9, FUR_D, "RightEar")
    m.box(3, 19 + y, -10, 3, 21 + y, -10, CREAM, "RightEar")
    m.pivot("RightEar", 3.5, 19 + y, -9)
    # tail: a thick brush rising steeply up and back, with a fluffy cream tip
    m.box(-1, 10 + y, 6, 1, 13 + y, 8, FUR, "Tail")
    m.box(-1, 14 + y, 7, 1, 17 + y, 9, FUR_D, "Tail")
    m.box(-1, 18 + y, 8, 1, 20 + y, 10, FUR, "Tail")
    m.box(-2, 21 + y, 8, 2, 23 + y, 11, CREAM, "Tail")
    m.box(-1, 24 + y, 9, 1, 24 + y, 10, CREAM, "Tail")
    m.pivot("Tail", 0.5, 11 + y, 6)
    m.mirror_x()
    m.pivot("LeftEar", -2.5, 19 + y, -9)
    # face: amber eyes with dark pupils, dark mouth line
    m.face(-4, 14 + y, -2, 15 + y, EYE); m.face(2, 14 + y, 4, 15 + y, EYE)
    m.face(-2, 14 + y, -2, 15 + y, NOSE); m.face(2, 14 + y, 2, 15 + y, NOSE)
    m.face(-2, 11 + y, 2, 11 + y, "#5a4a52")
    return m
