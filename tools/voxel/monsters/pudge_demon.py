from vox import Monster
from monsters._group_D import octo

PURP, PURP_D, PURP_L, MAUVE = "#8b52cc", "#6a3aa6", "#9f66dc", "#b37acb"
HORN, HORN_D, RED, YEL, FEET = "#e0d2a4", "#c4b483", "#b8323a", "#f2c232", "#3a2252"
WOOD, IRON = "#7a4a26", "#a8b4c4"


def build():
    m = Monster("PudgeDemon", rig="Walk", height=6.0)
    # stubby dark feet
    m.box(2, 0, -4, 5, 2, 1, FEET, "RightUpperLeg")
    m.pivot("RightUpperLeg", 3.5, 3, -1.5)
    # big round body made of stacked rounded slabs
    octo(m, 0, 0, 3, 4, 6, PURP_D, "LowerTorso", rz=5)
    octo(m, 0, 0, 5, 11, 9, PURP, "UpperTorso", rz=7)
    octo(m, 0, 0, 12, 15, 8, PURP, "Head", rz=6)
    m.box(-5, 5, -7, 5, 15, -7, PURP, "Head")                     # flat face plate
    m.set_part(-5, 5, -7, 5, 11, -7, "UpperTorso")
    octo(m, 0, 0, 16, 17, 5, PURP, "Head", rz=4)
    m.pivot("LowerTorso", 0.5, 4, 0.5)
    m.pivot("UpperTorso", 0.5, 5, 0.5)
    m.pivot("Head", 0.5, 12, 0.5)
    # ram horns curling out and forward from the sides of the head
    m.box(5, 16, -2, 8, 18, 1, HORN, "Head")
    m.box(9, 15, -3, 12, 18, 0, HORN, "Head")
    m.box(11, 12, -5, 12, 14, -2, HORN_D, "Head")
    m.box(10, 11, -6, 11, 11, -5, HORN, "Head")
    # small bat wings on the back, red membrane
    m.box(3, 11, 6, 11, 17, 6, PURP_D, "RightWing")
    m.box(10, 18, 6, 13, 20, 6, PURP_D, "RightWing")
    m.box(5, 12, 7, 10, 16, 7, RED, "RightWing")
    m.box(10, 12, 5, 11, 17, 5, RED, "RightWing")             # membrane edge seen from the front
    m.pivot("RightWing", 3, 14, 6.5)
    # stubby arms
    m.box(8, 6, -3, 10, 9, -1, PURP, "RightUpperArm")
    m.pivot("RightUpperArm", 9, 9, -2)
    m.mirror_x()
    m.pivot("LeftUpperLeg", -2.5, 3, -1.5)
    m.pivot("LeftWing", -2, 14, 6.5)
    m.pivot("LeftUpperArm", -8, 9, -2)
    # pitchfork held in the left hand (the side the concept sheet shows it on)
    m.box(-11, 0, -2, -11, 19, -2, WOOD, "LeftUpperArm")
    m.box(-13, 20, -2, -9, 20, -2, IRON, "LeftUpperArm")
    for x in (-13, -11, -9):
        m.box(x, 21, -2, x, 23, -2, IRON, "LeftUpperArm")
    # face: lighter mauve lower face, wide mouth with fangs, big yellow-rimmed eyes, angry brows
    m.face(-6, 5, 6, 10, MAUVE, part="UpperTorso")
    m.face(-4, 8, 4, 8, "#3a1c3a")
    m.face(-3, 7, -3, 7, "#f4f0e6"); m.face(3, 7, 3, 7, "#f4f0e6")
    for s in (1, -1):
        x0, x1 = (1, 5) if s > 0 else (-5, -1)
        m.face(x0, 11, x1, 14, YEL)
        ix = (2, 4) if s > 0 else (-4, -2)
        m.face(ix[0], 12, ix[1], 13, "#f4f0e6")
        px = 2 if s > 0 else -2
        m.face(px, 12, px, 13, "#1c1420")
        m.face(x0, 15, x1, 15, PURP_D)
    # built against the old mirrored preview: flip so the game matches the sheet (held items in the right hands)
    m.flip_x()
    return m
