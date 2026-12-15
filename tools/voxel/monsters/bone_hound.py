from monsters._group_C import CMonster as Monster

BONE, TAN = "#ece6d2", "#cdbf98"
SOCKET, EYE, NOSE = "#2a2030", "#ffb22a", "#1e1a24"
COLLAR, GOLD = "#a8282a", "#e8a830"


def leg(m, x, z, part, top):
    """Thin bone leg: foot pointing forward, knobbly knee, shaft up to the hip/shoulder."""
    m.box(x, 0, z - 1, x + 1, 0, z, BONE, part)          # foot
    m.box(x, 1, z, x, 2, z, BONE, part)                  # shin
    m.box(x, 3, z - 1, x + 1, 4, z, TAN, part)           # knee knob
    m.box(x, 5, z, x, top, z, BONE, part)                # thigh


def build():
    m = Monster("BoneHound", rig="Walk", height=4.0,
                notes="Neon: eye pupils (#ffb22a). Quadruped: front legs = arms.")
    # legs (front = arms, back = legs)
    leg(m, 2, -4, "RightUpperArm", 7)
    m.pivot("RightUpperArm", 2.5, 8, -3.5)
    leg(m, 2, 6, "RightUpperLeg", 7)
    m.pivot("RightUpperLeg", 2.5, 8, 6.5)
    # ribcage: spine on top, open ribs hanging down the sides
    m.box(0, 9, -6, 0, 10, 4, BONE, "UpperTorso")
    for z in (-5, -3, -1, 1):
        m.box(1, 9, z, 2, 9, z, BONE, "UpperTorso")
        m.box(3, 5, z, 3, 9, z, BONE, "UpperTorso")
    m.box(1, 5, -5, 2, 5, 1, TAN, "UpperTorso")           # sternum line under the ribs
    m.pivot("UpperTorso", 0.5, 9, -1)
    # pelvis (LowerTorso)
    m.box(0, 7, 4, 3, 9, 7, TAN, "LowerTorso")
    m.box(0, 9, 4, 2, 10, 7, BONE, "LowerTorso")
    m.pivot("LowerTorso", 0.5, 9, 5.5)
    # skull with a long snout
    m.box(0, 10, -12, 3, 15, -7, BONE, "Head")
    m.box(0, 10, -15, 2, 12, -13, BONE, "Head")
    m.box(0, 8, -14, 2, 9, -9, TAN, "Head")               # open lower jaw
    m.box(2, 10, -15, 2, 10, -15, BONE, "Head")           # fangs
    m.pivot("Head", 0.5, 11, -7)
    # tall pointed ears
    m.box(2, 16, -9, 3, 17, -8, TAN, "RightEar")
    m.box(2, 18, -9, 2, 19, -9, TAN, "RightEar")
    m.box(1, 20, -10, 1, 20, -10, TAN, "RightEar")
    m.pivot("RightEar", 3, 16, -8)
    m.mirror_x()
    m.pivot("LeftUpperArm", -1.5, 8, -3.5)
    m.pivot("LeftUpperLeg", -1.5, 8, 6.5)
    m.pivot("LeftEar", -2, 16, -8)
    # face: dark sockets with glowing pupils, black nose, teeth between the jaws
    m.face(-3, 13, -1, 14, SOCKET); m.face(1, 13, 3, 14, SOCKET)
    m.face(-2, 13, -2, 13, EYE); m.face(2, 13, 2, 13, EYE)
    m.face(-1, 12, 1, 12, NOSE)
    m.box(-1, 10, -15, 1, 10, -15, BONE, "Head")
    m.carve(-1, 10, -15, -1, 10, -15); m.carve(1, 10, -15, 1, 10, -15)
    # red collar with a gold tag
    m.box(-3, 9, -7, 3, 11, -6, COLLAR, "UpperTorso")
    m.box(0, 8, -8, 0, 8, -8, GOLD, "UpperTorso")
    # tail curling up behind
    m.box(0, 10, 8, 0, 10, 8, BONE, "Tail")
    m.box(0, 11, 9, 0, 13, 9, BONE, "Tail")
    m.box(0, 14, 9, 0, 14, 10, TAN, "Tail")
    m.box(0, 15, 10, 0, 17, 10, BONE, "Tail")
    m.box(0, 18, 9, 0, 18, 10, TAN, "Tail")
    m.box(0, 19, 8, 0, 19, 9, BONE, "Tail")
    m.pivot("Tail", 0.5, 10, 8)
    return m
