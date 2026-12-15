from monsters._group_C import CMonster as Monster

BONE, TAN = "#ece6d2", "#cdbf98"
SOCKET, EYE, NOSE = "#2a2030", "#ffb22a", "#1e1a24"
COLLAR, GOLD = "#a8282a", "#e8a830"


def leg(m, x, z, part, top):
    """Thin bone leg: foot pointing forward, knobbly knee, shaft up to the hip/shoulder."""
    m.box(x, 0, z - 1, x + 1, 0, z, BONE, part)          # foot
    m.box(x, 1, z, x, 3, z, BONE, part)                  # shin
    m.box(x, 4, z - 1, x + 1, 5, z, TAN, part)           # knee knob
    m.box(x, 6, z, x, top, z, BONE, part)                # thigh


def build():
    m = Monster("BoneHound", rig="Walk", height=4.5,
                notes="Neon: eye pupils (#ffb22a). Quadruped: front legs = arms.")
    # legs (front = arms, back = legs)
    leg(m, 2, -4, "RightUpperArm", 9)
    m.pivot("RightUpperArm", 2.5, 10, -3.5)
    leg(m, 2, 6, "RightUpperLeg", 9)
    m.pivot("RightUpperLeg", 2.5, 10, 6.5)
    # ribcage: spine on top, open ribs hanging down the sides
    m.box(0, 11, -6, 0, 12, 4, BONE, "UpperTorso")
    for z in (-5, -2, 1):
        m.box(1, 11, z, 2, 11, z, BONE, "UpperTorso")
        m.box(3, 7, z, 3, 11, z, BONE, "UpperTorso")
    m.box(0, 7, -5, 2, 7, 1, TAN, "UpperTorso")           # sternum under the ribs
    m.pivot("UpperTorso", 0.5, 11, -1)
    # pelvis (LowerTorso)
    m.box(0, 9, 4, 3, 11, 7, TAN, "LowerTorso")
    m.box(0, 11, 4, 2, 12, 7, BONE, "LowerTorso")
    m.pivot("LowerTorso", 0.5, 11, 5.5)
    # skull held high on a short neck, long snout
    m.box(0, 13, -12, 3, 18, -7, BONE, "Head")
    m.box(0, 13, -15, 2, 15, -13, BONE, "Head")
    m.box(0, 11, -14, 2, 12, -9, TAN, "Head")             # open lower jaw
    m.pivot("Head", 0.5, 13, -7)
    # tall pointed ears
    m.box(2, 19, -9, 3, 20, -8, TAN, "RightEar")
    m.box(3, 21, -9, 3, 22, -9, TAN, "RightEar")
    m.box(4, 23, -10, 4, 24, -10, TAN, "RightEar")
    m.pivot("RightEar", 3, 19, -8)
    m.mirror_x()
    m.pivot("LeftUpperArm", -1.5, 10, -3.5)
    m.pivot("LeftUpperLeg", -1.5, 10, 6.5)
    m.pivot("LeftEar", -2, 19, -8)
    # face: dark sockets with glowing pupils, black nose, fangs between the jaws
    m.face(-3, 16, -1, 17, SOCKET); m.face(1, 16, 3, 17, SOCKET)
    m.face(-2, 16, -2, 16, EYE); m.face(2, 16, 2, 16, EYE)
    m.face(-1, 15, 1, 15, NOSE)
    m.box(-2, 12, -15, -2, 12, -15, BONE, "Head"); m.box(2, 12, -15, 2, 12, -15, BONE, "Head")
    # red collar with a gold tag
    m.box(-3, 11, -7, 3, 13, -6, COLLAR, "UpperTorso")
    m.box(0, 10, -8, 0, 10, -8, GOLD, "UpperTorso")
    # tail curling up behind, knobbly vertebrae
    m.box(0, 12, 8, 0, 12, 8, BONE, "Tail")
    m.box(0, 13, 9, 0, 15, 9, BONE, "Tail")
    m.box(-1, 16, 9, 1, 16, 10, TAN, "Tail")
    m.box(0, 17, 10, 0, 19, 10, BONE, "Tail")
    m.box(-1, 20, 9, 1, 20, 10, TAN, "Tail")
    m.box(0, 21, 8, 0, 21, 9, BONE, "Tail")
    m.pivot("Tail", 0.5, 12, 8)
    m.neon = {"#ffb22a"}  # glowing details (Roblox Neon)
    return m
