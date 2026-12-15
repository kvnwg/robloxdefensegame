import math
from vox import Monster
from monsters._group_S import stack, chain

# sheet palette (base colours; the renderer shades the sides darker)
MANTLE, MANTLE_T, MANTLE_TT = "#7c5478", "#8e5f86", "#a46c90"     # mantle, lighter towards the crown
SPOT = "#ac779c"
BAND, NECK_C = "#2a1a2c", "#86587a"
TENT, TENT_D = "#6a486c", "#5a3c5c"
PINK = "#e8a8c6"
RING, IRIS, PUPIL, GLINT = "#b8862c", "#f2c040", "#211c2c", "#fff4dc"

MY = 26              # mantle rows are relative to this row (y = row + MY); row -3 is the dark band
MANTLE_ROWS = [(-3, -3, 10.75), (-2, 7, 11.75), (8, 12, 10.75), (13, 15, 9.75), (16, 17, 8.75), (18, 19, 7.75),
               (20, 21, 6.25), (22, 23, 4.25)]
MN = 2.6             # superellipse exponent: a little flatter than a circle (cheaper outlines, still round)
SPOTS = [(3.1, 31, -11.6, 3.0), (-10.8, 36, 0, 3.0), (10.8, 36, 0, 3.0)]
# pale spots: (x, y, z, radius) spheres that recolour the mantle's skin, centred on its flat faces (cheap)
HUB = [(4, 11, 6.75)]          # LowerTorso core under the neck (rounded square)
NECK = [(12, 22, 8.75)]        # UpperTorso neck behind the eyes
E = 13                         # eye bottom row


def pink_under(m, vox, ymax=1):
    """Pink suckers: tentacle voxels low on the ground with nothing under them."""
    for k in vox:
        if k[1] <= ymax and (k[0], k[1] - 1, k[2]) not in m.v:
            m.v[k] = (PINK, m.v[k][1])


def mantle_col(y):
    o = y - MY
    return BAND if o == -3 else MANTLE if o < 13 else MANTLE_T if o < 18 else MANTLE_TT


# tentacles: (control points (voxel centres), widths); blocks are centred, widths odd. A 5-wide tentacle lies on
# the ground at y = 2 (rows 0..4), a 7-wide one at y = 3.
# arms: arches rising beside the mantle: out along the ground, up a bulging outer leg, over a round crown, and the tip
# hanging down beside the mantle (x = +-15 keeps a one-voxel gap to it)
ARCH_W = [7, 7, 7, 7, 7, 5, 5, 5, 5, 5, 5, 5, 5, 3, 3]
ARCH_R = ([(8, 7, 0), (11, 3, 0), (15, 3, 0), (19.5, 5, 0), (23, 9, 0), (24.5, 17, 0), (25, 26, 0), (24.5, 33, 0),
           (23, 39, 0), (20.5, 43, 0), (17.5, 44.5, 0), (15.5, 42.5, 0), (15, 38, 0), (15, 33, 0), (15, 29, 0)], ARCH_W)
ARCH_L = ([(-8, 7, 0), (-11, 3, 0), (-15, 3, 0), (-19, 5, 0), (-22, 9, 0), (-23.5, 16, 0), (-24, 24, 0), (-23.5, 30, 0),
           (-22, 35.5, 0), (-19.5, 39.5, 0), (-17, 41, 0), (-15.5, 39, 0), (-15, 35, 0), (-15, 31, 0), (-15, 27, 0)], ARCH_W)
# legs: front tentacles. Right: out to the side along the ground, the tip rising; left: forward, the tip rolling up
# into an open hook; side: out to the left, the tip curling up and back. They lie at y = 3 (rows 1..5), the arches'
# feet at y = 3 (rows 0..6).
LEG_R = ([(4, 6, -6), (7, 3, -9), (11, 3, -9), (16, 3, -9), (19, 5, -9), (20.5, 9, -9), (20, 12.5, -9), (18, 13.5, -9),
          (17, 12, -9)],
         [7, 5, 5, 5, 5, 5, 3, 3, 3])
LEG_L = ([(-3, 6, -7), (-4, 3, -10), (-4, 3, -18), (-4, 4.5, -22), (-4, 8.5, -24), (-4, 12, -23), (-4, 13.5, -20.5),
          (-4, 12.5, -17.5), (-4, 10.5, -16.5)],
         [7, 5, 5, 5, 5, 3, 3, 3, 3])
SIDE_L = ([(-6, 6, -5), (-9, 3, -8), (-13, 3, -8), (-17, 3, -8), (-21, 4.5, -8), (-23, 8, -8), (-22.5, 11.5, -8),
           (-20.5, 13, -8), (-18.5, 12, -8)],
          [5, 5, 5, 5, 5, 5, 3, 3, 3])
# Tail: back tentacles, straight back with the tips lifting a little (hidden from the front, so kept cheap)
TAIL_R = ([(3, 6, 7), (4, 3, 10), (4, 3, 16), (4, 4.5, 19.5), (4, 7, 21)], [7, 5, 5, 5, 3])
TAIL_L = ([(-3, 6, 7), (-4, 3, 10), (-4, 3, 15), (-4, 4.5, 18.5), (-4, 7, 20)], [7, 5, 5, 5, 3])
TENTACLES = (("RightUpperArm", ARCH_R), ("LeftUpperArm", ARCH_L), ("RightUpperLeg", LEG_R),
             ("LeftUpperLeg", LEG_L), ("LeftUpperLeg", SIDE_L), ("Tail", TAIL_R), ("Tail", TAIL_L))


def build():
    m = Monster("Kraken", rig="Float", height=14, boss=True,
                notes="Boss. Head = mantle (nods), UpperTorso = neck + gold eyes, arms = the two arches beside the "
                      "mantle (rock, slam forward on a hit), legs = front ground tentacles, Tail = back ones. "
                      "Neon: iris gold (#f2c040).")
    # ---- hub (LowerTorso): the core the tentacles grow from ----
    stack(m, HUB, TENT_D, "LowerTorso", n=4.0)
    m.pivot("LowerTorso", 0.5, 8, 0.5)
    # ---- neck (UpperTorso) under the mantle ----
    stack(m, NECK, NECK_C, "UpperTorso", n=4.0)
    m.pivot("UpperTorso", 0.5, 12, 0.5)
    # ---- mantle (Head): dark band, tall egg, lighter crown ----
    stack(m, [(a + MY, b + MY, r) for (a, b, r) in MANTLE_ROWS], mantle_col, "Head", n=MN)
    m.pivot("Head", 0.5, MY - 3, 0.5)
    # ---- eyes: octagonal gold rings, bulging bright iris, black slit, glint ----
    for y in range(E, E + 9):
        a, b = {0: (3, 8), 1: (2, 9), 7: (2, 9), 8: (3, 8)}.get(y - E, (1, 10))
        m.box(a, y, -11, b, y, -5, RING, "UpperTorso")
    for y in range(E + 1, E + 8):
        a, b = (3, 8) if y in (E + 1, E + 7) else (2, 9)
        m.box(a, y, -12, b, y, -12, IRIS, "UpperTorso")
    m.box(3, E + 3, -13, 8, E + 4, -13, PUPIL, "UpperTorso")      # slit and glint stand proud of the iris
    m._set(7, E + 6, -13, GLINT, "UpperTorso")
    m.mirror_x()
    # ---- pale spots on the mantle (after the mirror: each side has its own) ----
    skin = m.exposed()
    for (sx, sy, sz, sr) in SPOTS:
        for k in skin:
            if m.v[k][1] == "Head" and m.v[k][0] in (MANTLE, MANTLE_T) and math.dist(k, (sx, sy, sz)) <= sr:
                m.v[k] = (SPOT, "Head")
    # ---- tentacles: drawn one by one (not mirrored) so each side curls its own way ----
    tents = []
    for part, (pts, ws) in TENTACLES:
        tents.append(chain(m, pts, ws, TENT, part))
    m.pivot("RightUpperArm", 8.5, 7, 0.5)
    m.pivot("LeftUpperArm", -7.5, 7, 0.5)
    m.pivot("RightUpperLeg", 4.5, 6, -5.5)
    m.pivot("LeftUpperLeg", -3.5, 6, -6.5)
    m.pivot("Tail", 0.5, 6, 7.5)
    for vox in tents:
        pink_under(m, vox)
    m.neon = {IRIS}
    return m
