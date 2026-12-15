from vox import Monster
from monsters._group_E import rsq

TAN, TAN_L = "#d9a35e", "#ecc98a"
BRN, BRN_D = "#a8692f", "#7f4c22"
EYE, RED, STING = "#1e1a24", "#cf3a33", "#1e1a24"


def build():
    m = Monster("Scorpion", rig="Walk", height=4.0, notes="Tan scorpion, pincers on arms, curled stinger tail on Tail")
    # abdomen (LowerTorso) and carapace (UpperTorso), low and flat
    rsq(m, 3, 7, 5, BRN, "LowerTorso", ch=2, rz=4, cz=3)
    rsq(m, 3, 7, 5, BRN, "UpperTorso", ch=1, rz=3, cz=-4)
    m.box(-4, 8, -7, 4, 8, -1, TAN_L, "UpperTorso")
    m.box(-3, 8, 0, 3, 8, 5, TAN, "LowerTorso")
    # head with dark eyes and mandibles (Head)
    m.box(-4, 3, -10, 4, 7, -8, TAN, "Head")
    m.box(-3, 8, -9, 3, 8, -8, TAN_L, "Head")
    m.face(-3, 5, -2, 6, EYE); m.face(2, 5, 3, 6, EYE)
    m.face(-3, 6, -3, 6, "#ffffff"); m.face(3, 6, 3, 6, "#ffffff")
    m.face(-4, 7, -2, 7, BRN_D); m.face(2, 7, 4, 7, BRN_D)
    m.face(-1, 3, 1, 4, BRN_D)
    # pincers (arms): brown arm out and forward, big light claw with a dark notch
    m.box(5, 5, -8, 7, 6, -5, BRN, "RightUpperArm")
    m.box(7, 2, -14, 11, 7, -9, TAN, "RightUpperArm")
    m.box(7, 5, -15, 8, 7, -15, TAN, "RightUpperArm")
    m.box(7, 2, -15, 8, 3, -15, TAN, "RightUpperArm")
    m.box(9, 2, -14, 11, 7, -14, TAN_L, "RightUpperArm")
    # walking legs: 4 per side (front 2 on UpperTorso, back 2 on the legs)
    for (part, z, dz) in (("UpperTorso", -4, -1), ("UpperTorso", -1, 0), ("RightUpperLeg", 2, 1), ("RightUpperLeg", 5, 2)):
        m.box(6, 5, z, 8, 6, z + 1, BRN, part)
        m.box(9, 0, z + dz, 9, 6, z + dz + 1, BRN_D, part)
    # tail (Tail): segments rising from the back and curling forward over the body to a red bulb + stinger
    m.box(-2, 5, 7, 2, 8, 9, BRN, "Tail")
    m.box(-1, 9, 9, 1, 12, 11, TAN, "Tail")
    m.box(-1, 13, 10, 1, 16, 12, BRN, "Tail")
    m.box(-1, 17, 9, 1, 19, 11, TAN, "Tail")
    m.box(-1, 18, 5, 1, 20, 8, BRN, "Tail")
    m.box(-1, 16, 2, 1, 18, 4, TAN, "Tail")
    m.box(-2, 13, -1, 2, 15, 2, RED, "Tail")
    m.box(0, 10, -2, 0, 12, -1, STING, "Tail")
    m.mirror_x()
    m.pivot("RightUpperArm", 5, 6, -6.5); m.pivot("LeftUpperArm", -4, 6, -6.5)
    m.pivot("RightUpperLeg", 6, 6, 5); m.pivot("LeftUpperLeg", -5, 6, 5)
    m.pivot("Tail", 0.5, 7, 7)
    m.pivot("Head", 0.5, 5, -7)
    m.pivot("UpperTorso", 0.5, 3, -1)
    m.pivot("LowerTorso", 0.5, 5, 2)
    return m
