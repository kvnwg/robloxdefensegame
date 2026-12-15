from vox import Monster
from monsters._group_E import rsq, top_y

PINK, PINK_D = "#f08cc0", "#d46aa6"
TENT, TENT_D = "#d873b0", "#b05094"
SPOT = "#7fd8f0"
EYE, WHITE = "#2a1a2e", "#ffffff"


def build():
    m = Monster("Jellyfish", rig="Float", height=4.0, notes="Pink jelly bell with blue spots, tentacles on Tail")
    b = 10  # rim height
    # bell profile: flared rim skirt, tall rounded dome
    rsq(m, b, b, 7, PINK_D, "LowerTorso", ch=3)
    rsq(m, b + 1, b + 7, 6, PINK, "UpperTorso", ch=2)
    rsq(m, b + 8, b + 9, 5, PINK, "UpperTorso", ch=2)
    rsq(m, b + 10, b + 10, 4, PINK, "UpperTorso", ch=2)
    rsq(m, b + 11, b + 11, 2, PINK, "UpperTorso", ch=1)
    # big blue spots on the dome
    for (x, z) in ((-3, -3), (1, -2), (-1, 2)):
        y = top_y(m, x, z)
        m.paint(x, y, z, x + 1, y, z + 1, SPOT)
    m.paint(5, b + 7, -4, 6, b + 7, -3, SPOT); m.paint(-6, b + 7, 2, -5, b + 7, 3, SPOT)
    # face: big dark eyes with a shine, little mouth
    m.face(-4, b + 3, -3, b + 6, EYE); m.face(3, b + 3, 4, b + 6, EYE)
    m.face(-3, b + 5, -3, b + 6, WHITE); m.face(3, b + 5, 3, b + 6, WHITE)
    m.face(-1, b + 2, 1, b + 2, PINK_D)
    # tentacles: 2-wide roots, wavy 1-wide strands of different lengths
    for (x, z, L, d) in ((-4, -3, 10, -1), (2, -3, 9, 1), (-4, 2, 9, -1), (3, 2, 10, 1), (-1, -4, 8, 0)):
        top = b - 1
        m.box(x, top - 3, z, x + 1, top, z, TENT, "Tail")
        xx = x + (1 if d > 0 else 0)
        m.box(xx, top - 6, z, xx, top - 4, z, TENT, "Tail")
        m.box(xx + d, top - L + 1, z, xx + d, top - 7, z, TENT_D, "Tail")
    m.pivot("LowerTorso", 0.5, b + 0.5, 0.5)
    m.pivot("UpperTorso", 0.5, b + 1, 0.5)
    m.pivot("Tail", 0.5, b, 0.5)
    return m
