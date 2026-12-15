from vox import Monster

RED, RED_D, RED_L = "#d8452a", "#a8301f", "#e8603a"
WING, WING_D, BELLY, BELLY_D = "#9a2a22", "#7a1e1a", "#f0d49a", "#d8b878"
HORN, EYE, PUPIL, SPINE, DARK = "#f3ecd8", "#ffcf2a", "#2a1a10", "#f2b632", "#3a1410"


def build():
    m = Monster("Dragon", rig="Walk", height=16, boss=True)
    # body (UpperTorso front half, LowerTorso hips) with cream belly
    m.box(0, 6, -8, 6, 15, 8, RED, "UpperTorso")
    m.box(0, 6, -8, 5, 7, 6, BELLY, "UpperTorso")
    m.box(6, 7, -7, 6, 11, 0, BELLY, "UpperTorso")                 # cream flank
    m.set_part(-6, 6, 2, 6, 15, 8, "LowerTorso")
    m.pivot("UpperTorso", 0.5, 10, -2)
    m.pivot("LowerTorso", 0.5, 10, 5)
    # chest / neck rising to the head, cream chest plate
    m.box(0, 9, -12, 5, 18, -7, RED, "UpperTorso")
    m.box(0, 8, -12, 4, 16, -12, BELLY, "UpperTorso")
    m.box(0, 8, -9, 3, 9, -8, BELLY, "UpperTorso")
    # legs: front = arms, back = legs, white claws
    m.box(3, 0, -8, 7, 9, -4, RED, "RightUpperArm")
    m.box(3, 0, -9, 7, 1, -4, RED_D, "RightUpperArm")
    m.box(3, 0, -10, 3, 0, -9, HORN, "RightUpperArm"); m.box(5, 0, -10, 5, 0, -9, HORN, "RightUpperArm")
    m.box(7, 0, -10, 7, 0, -9, HORN, "RightUpperArm")
    m.pivot("RightUpperArm", 5.5, 10, -6)
    m.pivot("LeftUpperArm", -4.5, 10, -6)
    m.box(4, 0, 2, 8, 11, 7, RED, "RightUpperLeg")
    m.box(4, 0, 1, 8, 1, 7, RED_D, "RightUpperLeg")
    m.box(4, 0, 0, 4, 0, 0, HORN, "RightUpperLeg"); m.box(6, 0, 0, 6, 0, 0, HORN, "RightUpperLeg")
    m.box(8, 0, 0, 8, 0, 0, HORN, "RightUpperLeg")
    m.pivot("RightUpperLeg", 6.5, 11, 4.5)
    m.pivot("LeftUpperLeg", -5.5, 11, 4.5)
    # head: skull, long snout, jaw with teeth, brow, ear frills, horns
    m.box(0, 18, -16, 5, 25, -9, RED, "Head")
    m.box(0, 15, -22, 4, 20, -16, RED, "Head")
    m.box(0, 15, -22, 4, 16, -16, RED_D, "Head")                    # lower jaw
    m.box(0, 17, -22, 4, 17, -17, HORN, "Head")                     # teeth line
    m.box(0, 25, -17, 5, 25, -14, RED_D, "Head")                    # brow ridge
    m.box(6, 20, -12, 6, 24, -10, WING, "Head")                     # ear frill
    m.box(7, 22, -11, 7, 25, -10, WING, "Head")
    m.box(3, 26, -12, 4, 28, -10, HORN, "Head")                     # horns sweeping up and back
    m.line((4, 28, -10), (5, 32, -6), HORN, "Head", r=0)
    m.line((3, 28, -10), (4, 32, -6), HORN, "Head", r=0)
    m.line((5, 32, -6), (5, 33, -4), HORN, "Head")
    m.pivot("Head", 0.5, 18, -11)
    # wings: leading-edge bone rising out and up, membrane hanging below with a scalloped edge
    for z in range(-2, 14):
        top = 35 - int(abs(z - 2) * (1.3 if z >= 2 else 2.5))
        bot = 15 + (3 if z % 4 == 3 else 0) + max(0, z - 9)
        x = 7 + int((z + 2) * 0.7)
        xn = 7 + int((z + 3) * 0.7)
        m.box(x, bot, z, max(x, xn - 1), top - 1, z, WING_D if z in (2, 7, 12) else WING, "RightWing")
        m.box(x, top - 1, z, x + 1, top + 1, z, RED, "RightWing")
    m.box(10, 36, 2, 10, 37, 2, HORN, "RightWing")
    m.box(7, 13, -1, 8, 16, 2, RED, "RightWing")
    m.pivot("RightWing", 7, 14, 0.5)
    m.pivot("LeftWing", -6, 14, 0.5)
    # tail tapering back, cream tip
    m.box(0, 8, 9, 2, 11, 12, RED, "Tail")
    m.box(0, 7, 13, 1, 9, 16, RED, "Tail")
    m.box(0, 6, 17, 0, 7, 20, RED, "Tail")
    m.box(0, 6, 21, 0, 6, 22, HORN, "Tail")
    m.pivot("Tail", 0.5, 9.5, 9)
    m.mirror_x()
    # back spines
    for z in (-8, -5, -2, 1, 4, 7):
        m.box(0, 16, z, 0, 17, z + 1, SPINE, "UpperTorso" if z < 2 else "LowerTorso")
    m.box(0, 19, -8, 0, 20, -7, SPINE, "UpperTorso")
    # face: yellow eyes with dark pupils, nostrils
    m.face(-5, 21, -2, 23, EYE); m.face(2, 21, 5, 23, EYE)
    m.face(-3, 21, -2, 22, PUPIL); m.face(2, 21, 3, 22, PUPIL)
    m.face(-5, 24, -2, 24, RED_D); m.face(2, 24, 5, 24, RED_D)
    m.face(-3, 19, -3, 19, DARK); m.face(3, 19, 3, 19, DARK)
    m.neon = {"#ffcf2a"}  # glowing details (Roblox Neon)
    return m
