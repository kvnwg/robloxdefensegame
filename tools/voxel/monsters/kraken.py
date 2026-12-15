from vox import Monster
from monsters._group_S import stack, sweep, belly

# sheet palette (base colours; the renderer shades the sides darker)
MANTLE, MANTLE_T, MANTLE_TT = "#7c5478", "#8e5f86", "#a46c90"     # mantle, lighter towards the crown
SPOT = "#a0688e"
BAND, COLLAR = "#2a1a2c", "#8a5c78"
NECK = "#6f4a6c"
TENT, TENT_D = "#6a486c", "#5a3c5c"
PINK = "#e8a8c6"
RING, IRIS, PUPIL, GLINT = "#b8862c", "#f2c040", "#211c2c", "#fff4dc"

Y_BAND = 15          # dark band under the mantle (Head starts here)
MY = 23              # mantle rows are relative to its widest row (y = row + MY)
MANTLE_ROWS = [(-7, -5, 11.5), (-4, 7, 12.75), (8, 10, 11.75), (11, 13, 10.75), (14, 15, 9.75), (16, 16, 8.75),
               (17, 18, 7.75), (19, 19, 6.5), (20, 20, 5.25), (21, 21, 3.75)]
MN = 2.8             # superellipse exponent: a little flatter than a circle (cheaper outlines, still round)


def build():
    m = Monster("Kraken", rig="Float", height=14, boss=True,
                notes="Boss. Head = mantle (nods), UpperTorso = neck + gold eyes, arms = front tentacles (rear up on "
                      "hit), legs = side arches, Tail = back tentacles. Neon: iris gold (#f2c040).")
    # ---- body base (LowerTorso): squat disk the tentacles grow from ----
    stack(m, [(0, 5, 9.25)], TENT_D, "LowerTorso", n=MN)
    m.pivot("LowerTorso", 0.5, 3, 0.5)
    # ---- neck (UpperTorso) with a light collar under the band ----
    stack(m, [(6, 12, 9.75), (13, 14, 10.75)], lambda y: COLLAR if y >= 13 else NECK, "UpperTorso", n=MN)
    m.pivot("UpperTorso", 0.5, 6, 0.5)
    # ---- mantle (Head): dark band, tall egg, lighter crown ----
    stack(m, [(Y_BAND, Y_BAND, 10.75)], BAND, "Head", n=MN)
    stack(m, [(a + MY, b + MY, r) for (a, b, r) in MANTLE_ROWS],
          lambda y: MANTLE if y < MY + 14 else MANTLE_T if y < MY + 18 else MANTLE_TT, "Head", n=MN)
    m.pivot("Head", 0.5, Y_BAND, 0.5)
    # ---- eyes: octagonal gold rings, bulging bright iris, black slit, glint ----
    for (y, a, b) in [(5, 3, 8), (6, 2, 9), (7, 1, 10), (11, 1, 10), (12, 2, 9), (13, 3, 8)]:
        pass
    rows = {5: (3, 8), 6: (2, 9), 13: (3, 8), 12: (2, 9)}
    for y in range(5, 14):
        a, b = rows.get(y, (1, 10))
        m.box(a, y, -11, b, y, -5, RING, "UpperTorso")
    for y in range(6, 13):
        a, b = (3, 8) if y in (6, 12) else (2, 9)
        m.box(a, y, -12, b, y, -12, IRIS, "UpperTorso")
    m.box(3, 8, -12, 8, 9, -12, PUPIL, "UpperTorso")
    m._set(7, 11, -12, GLINT, "UpperTorso")
    # ---- tentacles (right side, mirrored) ----
    tents = []
    # front tentacles (arms): forward along the ground, then out to the side; the tips curl up
    tents.append(sweep(m, [(6, 2, -6), (6, 2, -12), (7, 2, -16), (10, 2, -19), (14, 2, -20), (17, 3, -19.5),
                           (18.5, 6, -18), (18, 9, -16)],
                       [6, 6, 5, 5, 4, 4, 3, 2], TENT, "RightUpperArm", hs=[5, 5, 5, 4, 4, 3, 3, 2]))
    m.pivot("RightUpperArm", 6.5, 5, -6)
    # side arches (legs): out, up beside the mantle, over the top and down
    tents.append(sweep(m, [(8, 2.5, 0), (14, 2.5, 0), (19, 5, 0), (21, 11, 0), (21.5, 24, 0), (21, 32, 0),
                           (19, 37, 0), (16, 39, 0), (13.5, 37.5, 0), (13, 34, 0)],
                       [7, 7, 6, 6, 6, 5, 4, 4, 3, 2], TENT, "RightUpperLeg"))
    m.pivot("RightUpperLeg", 9, 3, 0.5)
    # back tentacles (Tail): a riser at each back corner and a ground hook behind
    tents.append(sweep(m, [(7, 2.5, 6), (10, 2.5, 10), (12, 4, 14), (13, 10, 16), (13, 20, 16), (13, 26, 17),
                           (13, 28, 20), (13, 26, 22)],
                       [6, 6, 5, 5, 5, 4, 3, 2], TENT, "Tail"))
    tents.append(sweep(m, [(5, 2, 7), (5, 2, 13), (6, 2, 17), (9, 2, 20), (13, 2, 21), (16, 3, 20.5), (17.5, 6, 19),
                           (17, 9, 17)],
                       [6, 6, 5, 5, 4, 4, 3, 2], TENT, "Tail", hs=[5, 5, 5, 4, 4, 3, 3, 2]))
    m.pivot("Tail", 0.5, 3, 8)
    for vox in tents:
        belly(m, vox, PINK)
    m.mirror_x()
    m.pivot("LeftUpperArm", 1 - 6.5, 5, -6)
    m.pivot("LeftUpperLeg", 1 - 9, 3, 0.5)
    m.neon = {IRIS}
    return m
