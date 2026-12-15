from vox import Monster
from monsters._group_E import rsq

YEL, YEL_D = "#f2b632", "#d9951f"
BLK, BLK_L = "#262233", "#3a3448"
RED, RED_D, WHITE = "#d8412f", "#a82a22", "#ffffff"
WING, WING_L = "#b9d9ef", "#dcecf8"


def build():
    m = Monster("Wasp", rig="Fly", height=4.0, notes="Yellow wasp, red eyes, striped abdomen on Tail, pale wings")
    # thorax (UpperTorso) dark with yellow collar, hip block (LowerTorso)
    m.box(-3, 5, -3, 3, 6, 2, BLK, "LowerTorso")
    rsq(m, 7, 12, 4, BLK, "UpperTorso", ch=1, rz=3, cz=0)
    m.box(-4, 11, -3, 4, 12, -2, YEL, "UpperTorso")
    # head: big yellow block, red compound eyes on the sides, black mouth
    rsq(m, 6, 14, 5, YEL, "Head", ch=0, rz=4, cz=-8)
    m.carve(-5, 14, -12, 5, 14, -12); m.carve(-5, 6, -12, 5, 6, -12)
    m.box(3, 8, -13, 6, 12, -8, RED, "Head")
    m.box(4, 11, -13, 4, 11, -13, WHITE, "Head")
    m.face(-1, 8, 1, 8, BLK)
    # antennae
    m.box(2, 15, -10, 2, 17, -10, BLK, "Antenna")
    m.box(3, 18, -11, 6, 18, -11, BLK, "Antenna")
    m.box(7, 16, -11, 7, 17, -11, BLK, "Antenna")
    # abdomen (Tail): striped, tapering backwards
    rsq(m, 5, 11, 4, YEL, "Tail", ch=1, rz=3, cz=6)
    rsq(m, 6, 10, 3, YEL, "Tail", ch=1, rz=2, cz=10)
    m.box(0, 7, 13, 0, 8, 13, BLK, "Tail")
    for z in (4, 8, 11):
        m.paint(-5, 5, z, 5, 11, z, BLK)
    # wings: big pale paddles raised up and back
    m.box(3, 13, -1, 4, 14, 5, WING, "RightWing")
    m.box(5, 15, -1, 6, 16, 8, WING, "RightWing")
    m.box(7, 17, 0, 8, 18, 10, WING, "RightWing")
    m.box(9, 19, 1, 10, 20, 10, WING_L, "RightWing")
    m.box(11, 21, 2, 12, 22, 9, WING_L, "RightWing")
    # legs: three dark pairs hanging down
    m.box(2, 0, -4, 3, 4, -3, BLK, "RightUpperArm")
    m.box(3, 1, -1, 4, 4, 0, BLK, "RightUpperLeg")
    m.box(2, 2, 2, 3, 4, 3, BLK, "RightUpperLeg")
    m.mirror_x()
    m.pivot("RightWing", 3, 13, 2); m.pivot("LeftWing", -2, 13, 2)
    m.pivot("RightUpperArm", 3, 5, -3); m.pivot("LeftUpperArm", -2, 5, -3)
    m.pivot("RightUpperLeg", 3.5, 5, 1); m.pivot("LeftUpperLeg", -2.5, 5, 1)
    m.pivot("Tail", 0.5, 8, 3)
    m.pivot("Head", 0.5, 9, -4)
    m.pivot("Antenna", 0.5, 15, -8.5)
    m.pivot("UpperTorso", 0.5, 7, 0.5)
    m.pivot("LowerTorso", 0.5, 6, 0.5)
    return m
