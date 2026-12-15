from monsters._group_C import CMonster as Monster

WRAP_A, WRAP_B, WRAP_C = "#dcc79c", "#c9b086", "#ebdcb8"
BAND, EYE = "#2a1f2e", "#ffa53a"
GOLD, GEM = "#e0a83a", "#58e0f0"


def rows(m, x0, y0, z0, x1, y1, z1, part, offset=0):
    """Bandage wrap: alternating horizontal 1-voxel slabs."""
    cols = (WRAP_A, WRAP_B, WRAP_A, WRAP_C)
    for y in range(y0, y1 + 1):
        m.box(x0, y, z0, x1, y, z1, cols[(y + offset) % 4], part)


def build():
    m = Monster("Mummy", rig="Walk", height=5.0,
                notes="Neon: eyes (#ffa53a) and amulet gem (#58e0f0).")
    # legs
    rows(m, 1, 0, -2, 3, 4, 1, "RightUpperLeg")
    m.pivot("RightUpperLeg", 2.5, 5, -0.5)
    # hips + torso
    rows(m, 0, 5, -2, 3, 5, 2, "LowerTorso")
    m.pivot("LowerTorso", 0.5, 5.5, 0.5)
    rows(m, 0, 6, -2, 3, 10, 2, "UpperTorso", 1)
    m.pivot("UpperTorso", 0.5, 6, 0.5)
    # big wrapped head
    rows(m, 0, 11, -4, 4, 19, 4, "Head", 2)
    m.pivot("Head", 0.5, 11, 0.5)
    m.mirror_x()
    m.pivot("LeftUpperLeg", -1.5, 5, -0.5)
    # right arm hangs, a loose bandage end trailing to the ground
    rows(m, 4, 6, -1, 5, 10, 1, "RightUpperArm", 3)
    m.box(5, 1, 0, 6, 5, 0, WRAP_C, "RightUpperArm")
    m.box(5, 0, -1, 6, 1, 0, WRAP_C, "RightUpperArm")
    m.pivot("RightUpperArm", 5, 10, 0)
    # left arm reaches forward
    rows(m, -5, 8, -1, -4, 10, 1, "LeftUpperArm", 1)
    rows(m, -5, 8, -5, -4, 10, -2, "LeftUpperArm", 2)
    m.pivot("LeftUpperArm", -4, 9.5, 0)
    # blindfold-dark eye band with glowing eyes, a few loose wrap ends
    m.box(-4, 15, -4, 4, 16, 4, BAND, "Head")
    m.face(-3, 15, -2, 15, EYE); m.face(2, 15, 3, 15, EYE)
    m.face(-4, 12, -2, 12, WRAP_C); m.face(1, 18, 3, 18, WRAP_B); m.face(-1, 13, 1, 13, WRAP_B)
    m.face(-3, 17, -1, 17, WRAP_C); m.face(2, 7, 3, 7, WRAP_C); m.face(-3, 10, -2, 10, WRAP_C)
    m.paint(-4, 19, -4, 4, 19, 4, WRAP_C)
    m.box(4, 13, -4, 4, 14, -4, WRAP_C, "Head")
    m.box(-3, 20, -2, 0, 20, 1, WRAP_A, "Head")
    # gold amulet with a turquoise gem
    m.face(-1, 8, 1, 9, GOLD); m.face(0, 9, 0, 9, GEM)
    m.neon = {"#ffa53a", "#58e0f0"}  # glowing details (Roblox Neon)
    # built against the old mirrored preview: flip so the game matches the sheet (held items in the right hands)
    m.flip_x()
    return m
