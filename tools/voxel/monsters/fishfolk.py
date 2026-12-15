from vox import Monster

BLUE, BLUE_D, BLUE_L, BELLY = "#4b9be2", "#3576c4", "#62afef", "#a9d4f4"
PINK, PINK_D, GRASS, GRASS_D = "#ec7aa0", "#c95680", "#4f9a3e", "#3d7c30"
WHITE, PUPIL, WOOD, GOLD = "#f4f0e6", "#1c1a22", "#7a4a26", "#f2c33a"


def build():
    m = Monster("Fishfolk", rig="Walk", height=5.0)
    # short legs, blue feet
    m.box(1, 0, -1, 2, 3, 1, BLUE_D, "RightUpperLeg")
    m.box(1, 0, -2, 3, 0, 1, BLUE, "RightUpperLeg")
    m.pivot("RightUpperLeg", 2, 4, 0)
    # grass skirt (LowerTorso), ragged hem
    m.box(0, 4, -2, 4, 6, 2, GRASS, "LowerTorso")
    m.box(1, 3, -3, 1, 3, -3, GRASS_D, "LowerTorso")
    m.box(3, 3, -3, 3, 3, -3, GRASS_D, "LowerTorso")
    m.box(4, 3, 0, 4, 3, 0, GRASS_D, "LowerTorso")
    m.pivot("LowerTorso", 0.5, 5.5, 0.5)
    # torso with light belly
    m.box(0, 7, -2, 4, 10, 2, BLUE, "UpperTorso")
    m.pivot("UpperTorso", 0.5, 7, 0.5)
    # arms
    m.box(5, 6, -1, 6, 10, 1, BLUE, "RightUpperArm")
    m.box(5, 6, -1, 6, 6, 1, BLUE_D, "RightUpperArm")
    m.pivot("RightUpperArm", 6, 10, 0)
    # huge fish head
    m.box(0, 11, -4, 5, 19, 3, BLUE, "Head")
    m.box(0, 20, -3, 4, 20, 2, BLUE_L, "Head")
    # side fins
    m.box(6, 13, -1, 6, 17, 1, PINK, "Head")
    m.box(7, 14, 0, 7, 18, 1, PINK_D, "Head")
    m.pivot("Head", 0.5, 11, 0)
    m.mirror_x()
    m.pivot("LeftUpperLeg", -1, 4, 0)
    m.pivot("LeftUpperArm", -5, 10, 0)
    # mohawk crest down the middle of the head
    for i, z in enumerate(range(-2, 4)):                         # striped fin, tallest at the front
        top = 25 - i // 2 - (1 if z >= 2 else 0)
        m.box(0, 21, z, 0, top, z, PINK if i % 2 == 0 else PINK_D, "Head")
    # belly and a pink shell on the skirt
    m.face(-2, 7, 2, 10, BELLY)
    m.box(0, 4, -3, 0, 5, -3, PINK, "LowerTorso")
    # big pink fish lips with a dark mouth and one tooth
    m.box(-3, 10, -6, 3, 13, -5, PINK, "Head")
    m.box(-2, 11, -6, 2, 12, -6, "#5a1a2e", "Head")
    m.box(-2, 11, -6, -2, 11, -6, WHITE, "Head")
    # big eyes with angry brows
    m.face(-4, 15, -1, 17, WHITE); m.face(1, 15, 4, 17, WHITE)
    m.face(-2, 15, -1, 16, PUPIL); m.face(1, 15, 2, 16, PUPIL)
    m.face(-5, 18, -2, 18, BLUE_D); m.face(2, 18, 5, 18, BLUE_D)
    m.face(-5, 17, -5, 17, BLUE_D); m.face(5, 17, 5, 17, BLUE_D)
    # trident in the left hand
    m.box(-7, 0, -2, -7, 23, -2, WOOD, "LeftUpperArm")
    m.box(-9, 23, -3, -5, 24, -2, GOLD, "LeftUpperArm")
    m.box(-9, 25, -3, -8, 26, -2, GOLD, "LeftUpperArm")
    m.box(-7, 25, -3, -7, 28, -2, GOLD, "LeftUpperArm")
    m.box(-6, 25, -3, -5, 26, -2, GOLD, "LeftUpperArm")
    # built against the old mirrored preview: flip so the game matches the sheet (held items in the right hands)
    m.flip_x()
    return m
