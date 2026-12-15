from vox import Monster

# dark navy-purple spider: big round abdomen with a red mark on top and down the back, small thorax with a head bump,
# glowing yellow eyes (two big, two small) and two pale fangs, eight long legs with high knees
BODY, BUMP = "#4b3f5c", "#56496c"
RED = "#cc4a41"
EYE, SHINE, FANG = "#fbbd45", "#f6ecd2", "#cdbb92"


def oct_slab(m, y0, y1, hx, hz, cut, c, part, cz=0):
    """Octagon prism centred on (0, cz): x -hx..hx, z cz-hz..cz+hz, corners cut by `cut`."""
    m.box(-hx + cut, y0, cz - hz, hx - cut, y1, cz + hz, c, part)
    m.box(-hx, y0, cz - hz + cut, hx, y1, cz + hz - cut, c, part)


# Right legs (+X), mirrored to the left: chains of 2-thick steps (x0, x1, y0, y1, z0, z1) from the side of the thorax
# up to a high knee, then a long shin stepping down and out to a splayed foot (the side legs' shins lean out like the
# sheet's, not straight down). Each pair shares its root block.
# Front pair (RightUpperArm, swings about X): leg 1 reaches forward (its foot held a voxel up, so the swing doesn't
# push it into the ground), leg 2 sideways.
FRONT = (
    (6, 7, 7, 11, -11, -8),
    (8, 10, 10, 13, -12, -10), (11, 12, 7, 13, -13, -11), (11, 12, 3, 8, -16, -14), (12, 13, 1, 4, -18, -17),
    (8, 10, 10, 14, -9, -8), (11, 13, 12, 15, -9, -8), (14, 15, 9, 13, -10, -9), (16, 17, 5, 9, -10, -9),
    (18, 19, 0, 5, -10, -9),
)
# Back pair (RightUpperLeg, sweeps about Y): leg 3 sideways, leg 4 out then back along the abdomen.
BACK = (
    (6, 7, 7, 11, -6, -3),
    (8, 10, 10, 14, -6, -5), (11, 13, 12, 15, -6, -5), (14, 15, 9, 13, -5, -4), (16, 17, 5, 9, -5, -4),
    (18, 19, 0, 5, -5, -4),
    (8, 10, 10, 13, -3, -1), (11, 12, 7, 13, -1, 1), (12, 13, 3, 8, 2, 4), (13, 14, 0, 4, 5, 7),
)


def build():
    m = Monster("Spider", rig="Walk", height=3.0, notes="Front legs = arms (swing), back legs = legs (skitter).")
    # big round abdomen (LowerTorso), red disc on top, red stripe down the back
    for (y0, y1, hx, hz, cut) in ((4, 5, 5, 5, 2), (6, 7, 7, 7, 3), (8, 15, 8, 8, 4), (16, 17, 7, 7, 3),
                                  (18, 19, 5, 5, 2)):
        oct_slab(m, y0, y1, hx, hz, cut, BODY, "LowerTorso", cz=7)
    oct_slab(m, 20, 20, 3, 3, 1, RED, "LowerTorso", cz=7)
    m.box(-1, 9, 16, 1, 15, 16, RED, "LowerTorso")
    m.pivot("LowerTorso", 0.5, 6, -7)   # the root sits where the legs meet, so a lunge tips the body about it
    # thorax (UpperTorso), lower and in front
    oct_slab(m, 4, 10, 5, 5, 1, BODY, "UpperTorso", cz=-7)
    m.box(-3, 11, -7, 3, 11, -3, BODY, "UpperTorso")
    m.pivot("UpperTorso", 0.5, 7, -2)
    # legs
    for part, boxes in (("RightUpperArm", FRONT), ("RightUpperLeg", BACK)):
        for (x0, x1, y0, y1, z0, z1) in boxes:
            m.box(x0, y0, z0, x1, y1, z1, BODY, part)
    m.pivot("RightUpperArm", 6, 9, -10)
    m.pivot("RightUpperLeg", 6, 9, -4)
    m.mirror_x()
    m.pivot("LeftUpperArm", -5, 9, -10)
    m.pivot("LeftUpperLeg", -5, 9, -4)
    # head (after the mirror, so both eye shines sit on the +X corner): bump on top with two small eyes, two big
    # bulging eyes, pale fangs
    m.box(-2, 11, -11, 2, 11, -8, BUMP, "Head")
    m.box(1, 11, -12, 1, 11, -12, EYE, "Head"); m.box(-1, 11, -12, -1, 11, -12, EYE, "Head")
    m.box(1, 6, -13, 3, 9, -13, EYE, "Head"); m.box(-3, 6, -13, -1, 9, -13, EYE, "Head")
    m.box(3, 9, -14, 3, 9, -14, SHINE, "Head"); m.box(-1, 9, -14, -1, 9, -14, SHINE, "Head")
    m.box(1, 1, -12, 2, 3, -12, FANG, "Head"); m.box(-2, 1, -12, -1, 3, -12, FANG, "Head")
    m.pivot("Head", 0.5, 10, -9)
    m.neon = {EYE}
    return m
