from vox import Monster
from monsters._group_D import legs4

FUR, FUR_D, FUR_L = "#a9b6c8", "#8592a6", "#c3cdda"
CREAM, PAW, NOSE, EYE = "#ece3cf", "#4e5868", "#26222c", "#f2b632"


def build():
    m = Monster("Wolf", rig="Walk", height=4.5)
    # slim grey legs with dark paws
    legs4(m, x0=1, x1=2, front_z=-5, back_z=3, depth=2, top=6, color=FUR, paw=PAW, paw_h=2, paw_fwd=1)
    # body: front half UpperTorso, rear half LowerTorso
    m.box(-3, 6, -6, 3, 11, 6, FUR, "UpperTorso")
    m.box(-2, 12, -5, 2, 12, 5, FUR_D, "UpperTorso")           # darker ridge along the back
    m.box(-2, 5, -7, 2, 9, -7, CREAM, "UpperTorso")             # cream chest ruff
    m.set_part(-4, 5, 2, 4, 13, 7, "LowerTorso")
    m.pivot("UpperTorso", 0.5, 6, 0.5)
    m.pivot("LowerTorso", 0.5, 9, 4)
    # big head held high and forward
    m.box(-4, 10, -12, 4, 17, -6, FUR, "Head")
    m.box(-4, 10, -12, 4, 11, -7, CREAM, "Head")               # cream cheeks / jaw
    m.box(-2, 10, -15, 2, 12, -13, FUR_L, "Head")              # muzzle
    m.box(-2, 10, -15, 2, 10, -13, CREAM, "Head")
    m.box(-1, 12, -16, 1, 13, -15, NOSE, "Head")               # big black nose
    m.box(-4, 18, -10, 4, 18, -7, FUR_D, "Head")               # brow / top ridge
    m.pivot("Head", 0.5, 11, -6)
    # ears: tall, pointed, cream inside
    m.box(2, 19, -10, 4, 20, -8, FUR_D, "RightEar")
    m.box(3, 21, -10, 4, 22, -9, FUR_D, "RightEar")
    m.box(3, 19, -10, 3, 21, -10, CREAM, "RightEar")
    m.pivot("RightEar", 3.5, 19, -9)
    # tail: rises steeply up and back, cream tip
    m.box(-1, 10, 7, 1, 13, 8, FUR, "Tail")
    m.box(-1, 14, 8, 1, 17, 9, FUR_D, "Tail")
    m.box(-1, 18, 9, 1, 21, 10, FUR, "Tail")
    m.box(-1, 22, 10, 1, 23, 11, CREAM, "Tail")
    m.pivot("Tail", 0.5, 11, 7)
    m.mirror_x()
    m.pivot("LeftEar", -2.5, 19, -9)
    # face: amber eyes with dark pupils, dark mouth line
    m.face(-4, 14, -2, 15, EYE); m.face(2, 14, 4, 15, EYE)
    m.face(-2, 14, -2, 15, NOSE); m.face(2, 14, 2, 15, NOSE)
    m.face(-2, 11, 2, 11, "#5a4a52")
    return m
