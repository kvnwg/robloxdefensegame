"""Imp (sheet1 row 1 col 3): a little red devil with a big square head, tall curved tan horns, angry yellow eyes, a
fanged grin, small bat wings on its back and a fireball held low in its left hand (image right), ready to toss."""
from vox import Monster

RED, BROW = "#d65a40", "#b0402f"
BELLY = "#f4c186"
LEG, FOOT = "#9a3a2e", "#33212b"
HORN = "#cbb68e"
EYE, DARK, FANG = "#f6b845", "#33202a", "#f3e8d0"
WING_M, WING_B = "#92302c", "#c44c3a"
FIRE, HOT, FLAME = "#fbb95b", "#fff0c4", "#ffd35e"   # fireball (Neon)


def build():
    m = Monster("Imp", rig="Walk", height=4.0,
                notes="Neon: fireball (#fbb95b body, #fff0c4 white-hot cap, #ffd35e flame).")
    # short dark legs and feet (right, mirrored)
    m.box(1, 0, -3, 3, 0, 1, FOOT, "RightUpperLeg")
    m.box(1, 1, -1, 3, 4, 1, LEG, "RightUpperLeg")
    m.pivot("RightUpperLeg", 2.5, 5, 0.5)

    # bat wing (right), hinged behind the head and swept back: bony top edge, dark membrane, scalloped bottom
    m.box(3, 16, 5, 8, 17, 5, WING_B, "RightWing")
    m.box(9, 17, 6, 12, 18, 6, WING_B, "RightWing")
    m.box(13, 18, 7, 13, 19, 7, WING_B, "RightWing")
    m.box(3, 10, 5, 5, 15, 5, WING_M, "RightWing")
    m.box(6, 7, 5, 8, 15, 5, WING_M, "RightWing")
    m.box(9, 9, 6, 10, 16, 6, WING_M, "RightWing")
    m.box(11, 12, 6, 12, 16, 6, WING_M, "RightWing")
    m.box(13, 15, 7, 13, 17, 7, WING_M, "RightWing")
    m.pivot("RightWing", 3, 13, 5.5)

    m.mirror_x()
    m.pivot("LeftUpperLeg", -1.5, 5, 0.5)
    m.pivot("LeftWing", -2, 13, 5.5)

    # body: red pelvis and chest, tan belly
    m.box(-3, 5, -2, 3, 5, 2, RED, "LowerTorso")
    m.pivot("LowerTorso", 0.5, 5.5, 0.5)
    m.box(-3, 6, -2, 3, 8, 4, RED, "UpperTorso")
    m.box(-2, 5, -3, 2, 8, -3, BELLY, "UpperTorso")
    m.pivot("UpperTorso", 0.5, 6, 0.5)

    # big square head
    m.box(-7, 9, -5, 7, 20, 4, RED, "Head")
    m.pivot("Head", 0.5, 9, 0)
    # angry brows sloping down to the middle, yellow eyes glancing to the side, wide fanged grin
    for s in (1, -1):
        m.box(4 * s, 18, -6, 5 * s, 18, -6, BROW, "Head")       # brow ridge stands out of the face
        m.box(2 * s, 17, -6, 3 * s, 17, -6, BROW, "Head")
        m.box(2 * s, 14, -5, 5 * s, 16, -5, EYE, "Head")
        m.box(5 * s, 12, -5, 5 * s, 12, -5, DARK, "Head")       # upturned mouth corner
        m.box(3 * s, 10, -6, 3 * s, 10, -6, FANG, "Head")       # fangs poke out under the lip
    m.box(4, 14, -5, 4, 16, -5, DARK, "Head")                   # pupils both look to the imp's right
    m.box(-3, 14, -5, -3, 16, -5, DARK, "Head")
    m.box(-4, 11, -5, 4, 11, -5, DARK, "Head")
    # tall tan horns stepping in from a broad foot on the head top to a narrow tip over the outer edge
    for s in (1, -1):
        m.box(3 * s, 21, -3, 7 * s, 22, -2, HORN, "Head")
        m.box(5 * s, 23, -3, 7 * s, 25, -2, HORN, "Head")
        m.box(6 * s, 26, -3, 7 * s, 27, -2, HORN, "Head")

    # arms: the right one hangs stubby at the side; the left one reaches out to the fireball
    m.box(4, 5, -1, 5, 7, 0, RED, "RightUpperArm")
    m.pivot("RightUpperArm", 5, 8, 0)
    m.box(-7, 5, -1, -4, 7, 0, RED, "LeftUpperArm")
    m.pivot("LeftUpperArm", -3, 7.5, 0)
    # fireball held low under the shoulder (the hit swings it forward like an underhand throw):
    # rounded orange ball, white-hot cap, a flame licking up
    m.box(-13, 3, -2, -8, 6, 1, FIRE, "LeftUpperArm")
    m.box(-12, 2, -2, -9, 7, 1, FIRE, "LeftUpperArm")
    m.box(-12, 3, -3, -9, 6, 2, FIRE, "LeftUpperArm")
    m.box(-12, 8, -2, -10, 8, 0, HOT, "LeftUpperArm")
    m.box(-12, 9, -2, -11, 9, -1, HOT, "LeftUpperArm")
    m.box(-11, 9, 0, -10, 11, 1, FLAME, "LeftUpperArm")

    m.neon = {FIRE, HOT, FLAME}
    return m
