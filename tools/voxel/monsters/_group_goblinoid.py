"""Shared helpers for the goblinoid family (goblin, goblin_shaman, orc).

One family look: the same greens, the same eye style (whites with dark pupils, dark brow bar above), chunky cube heads
with chamfered edges, arms that hang clear of the head so their swing shows.
Coordinates: centre column x = 0 (mirror_x mirrors about the plane x = 0.5), feet at y = 0, the monster faces -Z,
its right side is +X.
"""

# ---- goblin greens (sampled from sheet 1: top-face colour of the head) ----
GOB_SKIN = "#a2c054"
GOB_SKIN_D = "#7a9838"    # brows, hands, feet
GOB_ARM = "#8eae46"       # arms: a shade darker than the head so they read apart from it
EYE_W = "#f3efd9"
PUPIL = "#2a1c30"
EAR_PINK = "#e8708e"
FANG = "#f3efd9"


def rbox(m, x0, y0, z0, x1, y1, z1, c, part):
    """Box with its 12 edges chamfered by one voxel (three overlapping boxes: a cheap rounded cube)."""
    m.box(x0 + 1, y0 + 1, z0, x1 - 1, y1 - 1, z1, c, part)
    m.box(x0, y0 + 1, z0 + 1, x1, y1 - 1, z1 - 1, c, part)
    m.box(x0 + 1, y0, z0 + 1, x1 - 1, y1, z1 - 1, c, part)
    return m


def vbox(m, x0, y0, z0, x1, y1, z1, c, part):
    """Box with only its 4 vertical edges chamfered (front corners rounded, flat top)."""
    m.box(x0 + 1, y0, z0, x1 - 1, y1, z1, c, part)
    m.box(x0, y0, z0 + 1, x1, y1, z1 - 1, c, part)
    return m


def goblin_head(m, y0, *, hw=6, h=12, z0=-6, z1=4, skin=GOB_SKIN, dark=GOB_SKIN_D, eye=EYE_W, pupil=PUPIL,
                fangs=True):
    """The goblin cube head of sheet 1 (13 x 12 x 11), front plane z0. Rows (from the bottom y0): mouth y0+1, fangs
    y0+2, pupils y0+4..y0+5 under a white row y0+6, brow bar y0+7. Chunky nose block over the top of the mouth.
    Returns a dict of key coordinates."""
    y1 = y0 + h - 1
    rbox(m, -hw, y0, z0, hw, y1, z1, skin, "Head")
    # eyes: 4 wide, 3 tall white, 2 x 2 pupil at the bottom centre; brow bar right above
    for sx in (1, -1):
        xa, xb = (2, 5) if sx > 0 else (-5, -2)
        m.face(xa, y0 + 4, xb, y0 + 6, eye)
        pa, pb = (3, 4) if sx > 0 else (-4, -3)
        m.face(pa, y0 + 4, pb, y0 + 5, pupil)
        m.face(xa, y0 + 7, xb, y0 + 7, dark)
    # mouth: a wide dark line near the chin, two little fangs poking up from it
    m.face(-4, y0 + 1, 4, y0 + 1, pupil)
    if fangs:
        m.face(3, y0 + 2, 3, y0 + 2, FANG)
        m.face(-3, y0 + 2, -3, y0 + 2, FANG)
    # nose: a chunky 3 x 3 block between the eyes, 2 deep, hanging down to the top of the mouth (forward and down)
    m.box(-1, y0 + 2, z0 - 2, 1, y0 + 4, z0 - 1, skin, "Head")
    m.pivot("Head", 0.5, y0, (z0 + z1 + 1) / 2)
    return dict(y0=y0, y1=y1, z0=z0, z1=z1, hw=hw)


def goblin_ear(m, x0, yb, z0, *, skin=GOB_SKIN, pink=EAR_PINK, length=8):
    """Long pointy ear on the right side (+X) starting at column x0 (the first column outside the head), base row yb,
    2 deep from z0. Steps outward and up to a thin tip; pink inside on the front face. Mirror for the left ear."""
    z1 = z0 + 1
    p = "RightEar"
    m.box(x0, yb, z0, x0 + 2, yb + 3, z1, skin, p)                 # wide root (4 tall)
    m.box(x0 + 3, yb + 2, z0, x0 + 5, yb + 3, z1, skin, p)         # 2 tall
    m.box(x0 + 6, yb + 3, z0, x0 + length - 1, yb + 4, z1, skin, p)  # tip, a step higher
    m.box(x0, yb + 1, z0, x0 + 2, yb + 2, z0, pink, p)             # pink inner ear on the front face
    m.pivot("RightEar", x0, yb + 2, z0 + 1)
    m.pivot("LeftEar", 1 - x0, yb + 2, z0 + 1)
    return m


def mirror_pivots(m, right, x, y, z):
    """Set a right-side pivot at corner x and its mirror (mirror_x: corner x -> 1 - x)."""
    left = right.replace("Right", "Left")
    m.pivot(right, x, y, z)
    m.pivot(left, 1 - x, y, z)
    return m
