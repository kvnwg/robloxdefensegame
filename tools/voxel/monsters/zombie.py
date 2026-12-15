from monsters._group_C import CMonster as Monster

GREEN, GREEN_D = "#7ab365", "#5c9a4b"
BLUE, BLUE_D = "#4f87c8", "#3c6aa8"
BROWN, PATCH = "#6b3c20", "#9a5a32"
WHITE, BLACK = "#f0eee4", "#1c1a26"


def build():
    m = Monster("Zombie", rig="Walk", height=5.0)
    # legs: blue trousers, brown shoes
    m.box(1, 0, -2, 3, 4, 1, BLUE_D, "RightUpperLeg")
    m.box(1, 0, -3, 3, 1, 1, BROWN, "RightUpperLeg")
    m.pivot("RightUpperLeg", 2.5, 5, -0.5)
    # hips + overalls torso
    m.box(0, 5, -2, 3, 5, 2, BLUE_D, "LowerTorso")
    m.pivot("LowerTorso", 0.5, 5.5, 0.5)
    m.box(0, 6, -2, 3, 10, 2, BLUE, "UpperTorso")
    m.pivot("UpperTorso", 0.5, 6, 0.5)
    # green arms stretched straight forward
    m.box(4, 8, -2, 5, 10, 1, GREEN, "RightUpperArm")
    m.box(4, 8, -6, 5, 10, -3, GREEN, "RightUpperArm")
    m.box(4, 7, -7, 5, 10, -6, GREEN_D, "RightUpperArm")
    m.pivot("RightUpperArm", 5, 9.5, -0.5)
    # huge cube head
    m.box(0, 11, -4, 5, 20, 4, GREEN, "Head")
    m.pivot("Head", 0.5, 11, 0.5)
    m.mirror_x()
    m.pivot("LeftUpperLeg", -1.5, 5, -0.5)
    m.pivot("LeftUpperArm", -4, 9.5, -0.5)
    # neck shadow + overall patch
    m.box(-2, 10, -3, 2, 10, -3, GREEN, "UpperTorso")
    m.face(-1, 8, 0, 9, PATCH)
    # face: mismatched eyes, crooked mouth with a tooth, forehead stitches
    m.face(-4, 14, -2, 16, WHITE); m.face(-4, 15, -4, 15, BLACK)
    m.face(2, 14, 3, 15, WHITE); m.face(3, 14, 3, 14, BLACK)
    m.face(1, 16, 4, 16, GREEN_D)
    m.face(-3, 12, 1, 12, BLACK); m.face(-1, 11, -1, 11, BLACK); m.face(2, 12, 2, 12, WHITE)
    for x in (-1, 1, 3):
        m.face(x, 17, x, 19, BLACK)
    # hair tufts (Head)
    m.box(-2, 21, -2, 0, 22, 0, BROWN, "Head")
    m.box(2, 21, -4, 4, 21, -3, BROWN, "Head")
    return m
