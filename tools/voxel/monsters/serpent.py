from vox import Monster
from monsters._group_D import octo

GREEN, GREEN_D, GREEN_L = "#8cc63c", "#6aa52c", "#a6d856"
TOP, BELLY, BROW, PUPIL, TONGUE = "#5f9a2a", "#ecc994", "#f2a628", "#1c1a1e", "#ec7896"
H = 16  # head bottom


def build():
    m = Monster("Serpent", rig="Slither", height=4.5)
    # coiled body: a mound of stacked rings spiralling up toward the back right
    tiers = ((0, 2, 9, 0, 3, GREEN_D), (3, 5, 8, 0, 3, GREEN), (6, 8, 7, 0, 4, GREEN_L),
             (9, 11, 5, 0, 4, GREEN), (12, 13, 3, 0, 5, GREEN_L))
    for y0, y1, r, cx, cz, c in tiers:
        octo(m, cx, cz, y0, y1, r, c, "LowerTorso")
    m.pivot("LowerTorso", 0.5, 5, 3)
    # tail end sticking out of the bottom coil at the back right
    m.box(5, 0, 9, 7, 1, 11, GREEN, "Tail")
    m.box(7, 0, 12, 8, 0, 13, GREEN_D, "Tail")
    m.pivot("Tail", 5.5, 1, 9)
    # neck rising from the front of the coil, cream belly scales in front
    m.box(-2, 8, -5, 2, H, -1, GREEN, "UpperTorso")
    m.box(-1, 8, -6, 1, H, -6, BELLY, "UpperTorso")
    m.pivot("UpperTorso", 0.5, 8, -3)
    # head on top: long snout, dark top
    m.box(-5, H + 1, -9, 5, H + 6, -1, GREEN, "Head")
    m.box(-4, H + 7, -8, 4, H + 7, -2, TOP, "Head")
    m.box(-4, H + 1, -12, 4, H + 3, -10, GREEN_L, "Head")     # snout
    m.box(-4, H, -12, 4, H, -2, BELLY, "Head")                # cream jaw
    m.box(2, H + 6, -9, 5, H + 7, -7, BROW, "Head")          # orange brow ridges
    m.mirror_x()
    m.box(0, H + 1, -14, 0, H + 1, -13, TONGUE, "Head")       # tongue hanging out
    m.box(0, H - 1, -15, 0, H, -14, TONGUE, "Head")
    m.pivot("Head", 0.5, H + 1, -3)
    # face: black eyes on the front under the brows, nostrils, mouth line
    m.face(-3, H + 4, -3, H + 5, PUPIL); m.face(3, H + 4, 3, H + 5, PUPIL)
    m.face(-4, H + 5, -4, H + 5, PUPIL); m.face(4, H + 5, 4, H + 5, PUPIL)
    m.face(-3, H + 1, 3, H + 1, GREEN_D)
    return m
