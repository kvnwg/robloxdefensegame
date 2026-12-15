from monsters._group_C import CMonster as Monster
from monsters._group_C import octo

RED, RED_D = "#d44b2a", "#ad3520"
ORANGE, YELLOW = "#ff9d2e", "#ffd04a"
EYE, WHITE = "#1e1a24", "#ffffff"


def build():
    m = Monster("FireElemental", rig="Float", height=5.5,
                notes="Neon: flame crest, hand flames, collar and chest sun (#ff9d2e/#ffd04a).")
    # wispy tail: the body tapers to a curling point (LowerTorso)
    m.box(1, 0, 2, 1, 1, 2, RED_D, "LowerTorso")
    m.box(0, 2, 1, 1, 3, 2, RED_D, "LowerTorso")
    m.box(-1, 4, 0, 2, 6, 2, RED, "LowerTorso")
    m.box(-2, 7, -1, 2, 8, 2, RED, "LowerTorso")
    m.pivot("LowerTorso", 0.5, 8, 0.5)
    # chest: broad round shoulders, big sun emblem
    octo(m, 9, 10, 4, 2, RED, "UpperTorso", hz=3)
    octo(m, 11, 15, 5, 2, RED, "UpperTorso", hz=3)
    m.pivot("UpperTorso", 0.5, 9, 0.5)
    m.face(-2, 10, 2, 14, ORANGE)
    m.face(-1, 11, 1, 13, YELLOW)
    # glowing collar
    octo(m, 16, 16, 5, 1, ORANGE, "UpperTorso", hz=3)
    # big round head
    octo(m, 17, 22, 4, 2, RED, "Head", hz=4)
    m.pivot("Head", 0.5, 17, 0.5)
    m.face(-3, 19, -2, 21, EYE); m.face(2, 19, 3, 21, EYE)
    m.face(-2, 21, -2, 21, WHITE); m.face(2, 21, 2, 21, WHITE)
    m.face(-1, 18, 1, 18, EYE)                       # grin
    # flame crest: orange hood over the head, red side spikes, yellow core licking up
    octo(m, 23, 24, 4, 2, ORANGE, "Head", hz=4)
    m.box(-2, 25, -2, 2, 27, 2, ORANGE, "Head")
    m.box(-1, 28, -1, 1, 29, 1, ORANGE, "Head")
    m.box(0, 30, -1, 1, 32, 0, YELLOW, "Head")
    m.box(1, 25, -3, 2, 28, -3, YELLOW, "Head")
    m.box(3, 25, -1, 4, 28, 2, RED, "Head")
    m.box(4, 29, 0, 4, 31, 1, RED, "Head")
    m.box(-4, 25, 0, -3, 27, 3, RED, "Head")
    m.box(-4, 28, 1, -4, 29, 2, RED, "Head")
    m.box(-2, 28, 2, -2, 30, 3, RED, "Head")
    # arms reaching out and up, a big flame dancing on each palm
    m.box(6, 12, -1, 8, 14, 1, RED, "RightUpperArm")
    m.box(8, 15, -1, 10, 16, 1, RED_D, "RightUpperArm")
    m.box(8, 17, -1, 10, 18, 1, ORANGE, "RightUpperArm")
    m.box(8, 19, -1, 9, 20, 0, ORANGE, "RightUpperArm")
    m.box(9, 19, -1, 10, 22, -1, YELLOW, "RightUpperArm")
    m.box(10, 23, -1, 10, 24, -1, YELLOW, "RightUpperArm")
    m.pivot("RightUpperArm", 6, 13.5, 0.5)
    m.mirror_x(parts={"RightUpperArm"})
    m.pivot("LeftUpperArm", -5, 13.5, 0.5)
    m.neon = {"#ff9d2e", "#ffd04a"}  # glowing details (Roblox Neon)
    return m
