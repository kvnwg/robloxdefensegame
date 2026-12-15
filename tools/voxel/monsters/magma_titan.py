from vox import Monster
from monsters._group_F import crack

ROCK, ROCK_D, ROCK_L, BLACK = "#4a4847", "#383636", "#62605d", "#16141a"
LAVA_Y, LAVA_O, LAVA_R = "#ffc83a", "#ff8a24", "#e0442a"


def build():
    m = Monster("MagmaTitan", rig="Walk", height=16, boss=True,
                notes="Neon: lava cracks, chest core, shoulder tops, eyes glow, head flame (yellow/orange/red)")
    # legs
    m.box(2, 0, -3, 6, 6, 2, ROCK, "RightUpperLeg")
    m.box(2, 0, -4, 6, 1, 2, ROCK_D, "RightUpperLeg")
    m.pivot("RightUpperLeg", 4.5, 7, 0); m.pivot("LeftUpperLeg", -3.5, 7, 0)
    # hips + torso
    m.box(0, 7, -3, 7, 9, 3, ROCK_D, "LowerTorso")
    m.pivot("LowerTorso", 0.5, 8.5, 0.5)
    m.box(0, 10, -4, 8, 23, 4, ROCK, "UpperTorso")
    m.box(0, 22, -4, 8, 23, 4, ROCK_L, "UpperTorso")
    m.pivot("UpperTorso", 0.5, 10, 0.5)
    # arms: huge blocks, lava pooled on the shoulder tops, big fists
    m.box(9, 9, -4, 15, 26, 3, ROCK, "RightUpperArm")
    m.box(10, 26, -3, 14, 26, 2, LAVA_Y, "RightUpperArm")
    m.box(9, 2, -5, 16, 9, 3, ROCK_D, "RightUpperArm")
    m.pivot("RightUpperArm", 12.5, 24, 0); m.pivot("LeftUpperArm", -11.5, 24, 0)
    # head (sits low between the shoulders)
    m.box(0, 23, -5, 6, 31, 3, ROCK, "Head")
    m.box(0, 31, -5, 6, 31, 3, ROCK_L, "Head")
    m.pivot("Head", 0.5, 23, 0)
    m.mirror_x()
    # face: dark slit eyes over a glow, glowing mouth
    m.face(-5, 28, -2, 28, BLACK); m.face(2, 28, 5, 28, BLACK)
    m.face(-4, 27, -2, 27, LAVA_Y); m.face(2, 27, 4, 27, LAVA_Y)
    m.face(-3, 24, 3, 25, LAVA_Y); m.face(-1, 25, 1, 25, LAVA_O)
    # chest core: red ring, orange, yellow heart
    m.face(-3, 13, 3, 20, LAVA_R)
    m.face(-4, 14, 4, 19, LAVA_R)
    m.face(-2, 14, 2, 19, LAVA_O); m.face(-3, 15, 3, 18, LAVA_O)
    m.face(-1, 15, 1, 18, LAVA_Y); m.face(-2, 16, 2, 17, LAVA_Y)
    # lava cracks running out of the core and over the body
    crack(m, "front", [(4, 17), (6, 15), (8, 12)], LAVA_Y)
    crack(m, "front", [(-4, 18), (-6, 21), (-8, 22)], LAVA_Y)
    crack(m, "front", [(0, 13), (-1, 11), (-3, 10)], LAVA_O)
    crack(m, "front", [(2, 20), (4, 22)], LAVA_Y)
    crack(m, "front", [(11, 20), (12, 17), (14, 15)], LAVA_Y)
    crack(m, "front", [(-12, 21), (-11, 18), (-13, 16)], LAVA_Y)
    crack(m, "front", [(-10, 7), (-12, 5)], LAVA_Y)
    crack(m, "front", [(13, 8), (15, 6)], LAVA_O)
    crack(m, "front", [(3, 4), (4, 2)], LAVA_Y)
    crack(m, "front", [(-5, 5), (-4, 3)], LAVA_Y)
    crack(m, "left", [(-3, 22), (-1, 19), (2, 17)], LAVA_Y)
    crack(m, "left", [(-4, 13), (-2, 11), (1, 11)], LAVA_Y)
    crack(m, "right", [(-2, 20), (1, 16)], LAVA_Y)
    crack(m, "left", [(-2, 24), (0, 21)], LAVA_Y)
    crack(m, "front", [(10, 13), (11, 11)], LAVA_R)
    crack(m, "back", [(-3, 20), (0, 17), (2, 13)], LAVA_Y)
    crack(m, "back", [(12, 22), (11, 18)], LAVA_Y)
    crack(m, "back", [(-11, 15), (-13, 12)], LAVA_O)
    crack(m, "top", [(-2, -4), (1, -2)], LAVA_O)
    crack(m, "front", [(-4, 30), (-3, 29)], LAVA_O)
    # glowing feet (lava licking up the toes)
    m.face(-6, 0, -2, 0, LAVA_R); m.face(2, 0, 6, 0, LAVA_R)
    m.face(-5, 1, -4, 1, LAVA_O); m.face(4, 1, 5, 1, LAVA_O)
    # light speckles
    for (x, y) in [(-6, 12), (13, 22), (-10, 14)]:
        m.face(x, y, x, y, ROCK_L)
    # flame mohawk (Antenna)
    m.box(-1, 32, -3, 1, 34, 2, LAVA_R, "Antenna")
    m.box(-1, 35, -3, 1, 37, 0, LAVA_O, "Antenna")
    m.box(-1, 32, -4, 1, 38, -3, LAVA_Y, "Antenna")
    m.box(0, 38, -3, 1, 40, -2, LAVA_Y, "Antenna")
    m.box(-1, 35, 1, 0, 37, 2, LAVA_R, "Antenna")
    m.box(-1, 41, -3, -1, 41, -3, LAVA_O, "Antenna")
    m.pivot("Antenna", 0.5, 32, -1)
    m.neon = {"#ffc83a", "#ff8a24"}  # glowing details (Roblox Neon)
    return m
