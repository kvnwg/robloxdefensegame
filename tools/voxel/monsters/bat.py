from vox import Monster

# purple bat: round body with a darker furry cap, big pointed ears, angry yellow eyes, fanged grin,
# huge ribbed wings joined at the back of the body
BODY, CAP = "#7a5384", "#5a3d66"
MEMB, BONE = "#ad6c95", "#46304f"
EAR_IN = "#c27aa3"
EYE, PUPIL, MOUTH, FANG = "#f7bd3a", "#1e1424", "#241827", "#f4ecdc"
FOOT = "#8f7a5c"

# right wing (+X), mirrored for the left wing. Membrane at z 3..4 with its top at y 11: a plateau down to y 5
# and three V-shaped finger tips (x centre, lowest y); finger bones are raised in front of it at z 2.
TIPS = ((8, 0), (13, 0), (20, 1))


def build():
    m = Monster("Bat", rig="Fly", height=2.6, notes="Wings flap on LeftWing/RightWing; ears sway.")
    # round body (UpperTorso): bevelled sides, pillow bottom, stepped furry cap on top
    m.box(-5, 3, -3, 5, 10, 3, BODY, "UpperTorso")
    m.box(-4, 3, -4, 4, 10, 4, BODY, "UpperTorso")
    m.box(-4, 2, -3, 4, 2, 3, BODY, "UpperTorso")
    m.box(-4, 11, -3, 4, 11, 3, CAP, "UpperTorso")
    m.box(-1, 12, -2, 1, 12, 2, CAP, "UpperTorso")             # tuft between the ears
    m.pivot("LowerTorso", 0.5, 2, 0.5)
    m.pivot("UpperTorso", 0.5, 2, 0.5)
    m.pivot("Head", 0.5, 12, 0.5)
    # little feet (legs)
    m.box(2, 0, -1, 3, 1, 0, FOOT, "RightUpperLeg")
    m.pivot("RightUpperLeg", 3, 2, 0)
    # big pointed ear: dark block with a pink inner front, pointed tip set back
    m.box(2, 12, 0, 4, 15, 1, CAP, "RightEar")
    m.box(2, 12, -1, 4, 14, -1, EAR_IN, "RightEar")
    m.box(3, 16, 0, 4, 17, 1, CAP, "RightEar")
    m.pivot("RightEar", 3.5, 12, 0.5)
    # wing membrane: plateau + tapering finger tips (scalloped trailing edge)
    m.box(6, 5, 3, 21, 11, 4, MEMB, "RightWing")
    for (tx, ty) in TIPS:
        m.box(max(6, tx - 2), 4, 3, min(21, tx + 2), 4, 4, MEMB, "RightWing")
        m.box(tx - 1, 2, 3, min(21, tx + 1), 3, 4, MEMB, "RightWing")
        m.box(tx, ty, 3, tx, 1, 4, MEMB, "RightWing")
    # bones: dark arm along the top edge, thumb claw, three fingers fanning from the wrist to the tips
    m.box(6, 12, 3, 20, 12, 4, BONE, "RightWing")
    m.box(21, 11, 2, 22, 13, 4, BONE, "RightWing")
    m.box(8, 1, 2, 8, 11, 2, BONE, "RightWing")
    for (x, y0, y1) in ((9, 10, 11), (10, 8, 9), (11, 5, 7), (12, 3, 4), (13, 1, 2)):
        m.box(x, y0, 2, x, y1, 2, BONE, "RightWing")
    for (x0, y) in ((9, 11), (11, 10), (13, 8), (15, 6), (17, 4), (19, 2)):
        m.box(x0, y if x0 == 9 else y, 2, x0 + 1, y + (0 if x0 <= 11 else 1), 2, BONE, "RightWing")
    m.pivot("RightWing", 6, 11, 3)
    m.mirror_x()
    m.pivot("LeftUpperLeg", -2, 2, 0)
    m.pivot("LeftEar", -2.5, 12, 0.5)
    m.pivot("LeftWing", -5, 11, 3)
    # face (raised a voxel off the body): angry yellow eyes with dark pupils, wide grin with two fangs
    m.box(3, 7, -5, 4, 9, -5, EYE, "UpperTorso"); m.box(-4, 7, -5, -3, 9, -5, EYE, "UpperTorso")
    m.box(2, 7, -5, 2, 8, -5, PUPIL, "UpperTorso"); m.box(-2, 7, -5, -2, 8, -5, PUPIL, "UpperTorso")
    m.box(-3, 5, -5, 3, 5, -5, MOUTH, "UpperTorso"); m.box(-1, 4, -5, 1, 4, -5, MOUTH, "UpperTorso")
    m.box(-2, 4, -5, -2, 4, -5, FANG, "UpperTorso"); m.box(2, 4, -5, 2, 4, -5, FANG, "UpperTorso")
    return m
