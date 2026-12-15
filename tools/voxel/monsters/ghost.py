from vox import Monster

# icy little ghost: a soft round bell that bulges at the sides, a stepped dome, a wavy ragged hem, bluer toward the
# bottom, big black slanted eyes with a cream shine, an open "boo" mouth, pink cheeks, one stubby arm raised
TOPS = ("#dff2f7", "#e2f3f8", "#e5f5f9", "#e8f6fa", "#ebf7fb", "#eef9fc")   # dome terraces, lighter toward the top
BODY, HEM = "#ddf0f7", "#aacde2"
EYE, SHINE, MOUTH, CHEEK = "#302a3a", "#fbf2e2", "#271f2f", "#ea9bbb"

# round cross-sections as (half-width x, half-depth z) rectangles; depth runs z -hz..hz-1 (centre z -0.5)
HEM_RECTS = ((4, 10), (6, 9), (8, 7), (10, 4))           # 16-sided hem band, a voxel wider than the body
BODY_RECTS = ((4, 9), (6, 8), (8, 6), (9, 3))            # 16-sided body
DOME = ((19, ((4, 8), (6, 7), (8, 4))), (20, ((4, 8), (6, 6), (7, 3))), (21, ((3, 7), (6, 4))),
        (22, ((3, 6), (5, 3))), (23, ((2, 5), (4, 2))))

# ragged teeth along the hem's edge: x0, x1, z0, z1, lowest y (0 = to the ground, 1 = a short one)
TEETH = (
    (-4, -3, -10, -9, 0), (-1, 0, -10, -9, 1), (1, 1, -10, -9, 0), (3, 4, -10, -9, 1),    # front
    (5, 6, -9, -8, 0), (-6, -5, -9, -8, 1), (7, 8, -7, -6, 1), (-8, -7, -7, -6, 0),
    (9, 10, -4, -3, 0), (9, 10, -1, 1, 1), (-10, -9, -4, -2, 1), (-10, -9, 0, 1, 0),      # sides
    (7, 8, 5, 6, 0), (-6, -5, 7, 8, 0),
    (-4, -2, 8, 9, 1), (0, 1, 8, 9, 0), (3, 4, 8, 9, 0),                                  # back
)


def build():
    m = Monster("Ghost", rig="Float", height=4.5, notes="Arms sway; the body floats as one piece (no head joint).")
    # hem (root): a blue band a voxel wider than the body, with ragged teeth hanging to the ground
    for (hx, hz) in HEM_RECTS:
        m.box(-hx, 2, -hz, hx, 3, hz - 1, HEM, "LowerTorso")
    for (x0, x1, z0, z1, y0) in TEETH:
        m.box(x0, y0, z0, x1, 1, z1, HEM, "LowerTorso")
    m.pivot("LowerTorso", 0.5, 0, -10)   # sway and lunge pivot at the front of the hem: it never dips far into the ground
    # body: a round bell that bulges at the sides, then a stepped dome with a flat top
    for (hx, hz) in BODY_RECTS:
        m.box(-hx, 4, -hz, hx, 18, hz - 1, BODY)
    m.box(-10, 4, -3, 10, 13, 2, BODY)
    for (y, rects), c in zip(DOME, TOPS):
        for (hx, hz) in rects:
            m.box(-hx, y, -hz, hx, y, hz - 1, c)
    m.box(-2, 24, -2, 2, 24, 1, TOPS[5])
    m.pivot("UpperTorso", 0.5, 4, 0)
    # arms, chunky mittens: the right (+X) one raised beside the eyes, the left (-X) one held out, hand tipped up
    m.box(11, 10, -3, 12, 12, 0, BODY, "RightUpperArm")
    m.box(12, 13, -3, 14, 16, 0, BODY, "RightUpperArm")
    m.pivot("RightUpperArm", 11, 11.5, -1)
    m.box(-12, 10, -3, -11, 12, 0, BODY, "LeftUpperArm")
    m.box(-14, 11, -3, -13, 14, 0, BODY, "LeftUpperArm")
    m.pivot("LeftUpperArm", -10, 11.5, -1)
    # face, a voxel proud of the front: tall slanted eyes (bottom-outer corner cut, shine in the top +X corner),
    # open oval mouth, cheeks on the next facet
    for s in (1, -1):
        m.box(2 * s, 14, -10, 3 * s, 18, -10, EYE)
        m.box(4 * s, 15, -10, 4 * s, 18, -10, EYE)
    m.box(4, 18, -10, 4, 18, -10, SHINE); m.box(-2, 18, -10, -2, 18, -10, SHINE)
    m.box(-2, 9, -10, 2, 11, -10, MOUTH)
    m.box(-1, 8, -10, 1, 12, -10, MOUTH)
    m.box(5, 10, -9, 6, 10, -9, CHEEK); m.box(-6, 10, -9, -5, 10, -9, CHEEK)
    return m
