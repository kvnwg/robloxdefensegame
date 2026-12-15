from vox import Monster
from monsters._group_E import rsq

RED, RED_D, RED_L = "#e0502f", "#b83a22", "#ee6a43"
NAVY, NAVY_D = "#2c2740", "#211d31"
CREAM, CREAM_D = "#e8dcae", "#cbbd8c"
EYE, WHITE = "#1e1a24", "#ffffff"


def build():
    m = Monster("AntSoldier", rig="Walk", height=4.0,
                notes="Red soldier ant: big head with cream mandibles, dark thorax, big red gaster on Tail")
    # thorax (UpperTorso) dark, small waist block (LowerTorso)
    rsq(m, 5, 9, 3, NAVY, "UpperTorso", ch=1, rz=2, cz=-1)
    m.box(-2, 6, 2, 2, 8, 3, NAVY, "LowerTorso")
    # big round head (Head)
    rsq(m, 3, 11, 6, RED, "Head", ch=1, rz=5, cz=-9)
    rsq(m, 12, 13, 4, RED, "Head", ch=1, rz=3, cz=-9)
    m.face(-5, 7, -3, 10, EYE); m.face(3, 7, 5, 10, EYE)
    m.face(-3, 9, -3, 10, WHITE); m.face(3, 9, 3, 10, WHITE)
    # mandibles: big cream pincers out front, curving in
    m.box(2, 3, -17, 5, 5, -14, CREAM, "Head")
    m.box(0, 3, -19, 3, 4, -18, CREAM_D, "Head")
    # antennae: up, then elbow forward/out
    m.box(2, 14, -9, 2, 16, -9, NAVY, "Antenna")
    m.box(3, 17, -13, 3, 17, -9, NAVY, "Antenna")
    m.box(4, 15, -15, 5, 17, -14, NAVY, "Antenna")
    # gaster (Tail): big red ball behind
    rsq(m, 5, 5, 4, RED_D, "Tail", ch=1, rz=4, cz=10)
    rsq(m, 6, 12, 6, RED, "Tail", ch=2, rz=6, cz=10)
    rsq(m, 13, 13, 5, RED_L, "Tail", ch=2, rz=5, cz=10)
    rsq(m, 14, 14, 3, RED_L, "Tail", ch=1, rz=3, cz=10)
    # legs (thin, dark): out from the thorax, then down; front ones reach forward, back ones back
    def leg(part, z, dz):
        m.box(3, 9, z, 8, 9, z, NAVY, part)
        m.box(9, 9, min(z, z + dz), 9, 9, max(z, z + dz), NAVY, part)
        m.box(10, 0, z + dz, 10, 9, z + dz, NAVY_D, part)
    leg("RightUpperArm", -2, -2)
    leg("UpperTorso", -1, 2)
    leg("RightUpperLeg", 0, 6)
    m.mirror_x()
    m.pivot("RightUpperArm", 3.5, 10, -1.5); m.pivot("LeftUpperArm", -2.5, 10, -1.5)
    m.pivot("RightUpperLeg", 3.5, 10, 0.5); m.pivot("LeftUpperLeg", -2.5, 10, 0.5)
    m.pivot("Head", 0.5, 7, -3)
    m.pivot("Antenna", 0.5, 14, -8.5)
    m.pivot("Tail", 0.5, 8, 4)
    m.pivot("UpperTorso", 0.5, 6, -1)
    m.pivot("LowerTorso", 0.5, 8, 3.5)
    return m
