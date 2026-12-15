from vox import Monster
from monsters._group_D import octo

WHITE, WHITE_D, VEIN = "#efe9da", "#d9d0bd", "#c8402a"
IRIS, PUPIL, CAP, CAP_D = "#d2462e", "#2a1e22", "#7d4cc4", "#64379f"
HORN, WING_D, MEMB = "#d9cf9e", "#4e2868", "#a274b4"


def build():
    m = Monster("Gazer", rig="Float", height=4.5)
    # big floating eyeball (bottom LowerTorso, middle UpperTorso, purple cap = Head)
    octo(m, 0, 0, 4, 6, 6, WHITE, "LowerTorso", rz=6)
    octo(m, 0, 0, 7, 12, 8, WHITE, "UpperTorso", rz=8)
    octo(m, 0, 0, 13, 15, 8, CAP, "Head", rz=8)
    octo(m, 0, 0, 16, 18, 5, CAP, "Head", rz=5)
    m.box(-6, 6, -8, 6, 12, -8, WHITE, "UpperTorso")             # flat front for the iris
    m.set_part(-9, 3, -9, 9, 6, 9, "LowerTorso")
    m.pivot("LowerTorso", 0.5, 5, 0.5)
    m.pivot("UpperTorso", 0.5, 7, 0.5)
    m.pivot("Head", 0.5, 13, 0.5)
    # three bone horns in a row on top
    m.box(0, 19, -2, 1, 22, -1, HORN, "Head")
    m.box(3, 18, -3, 4, 21, -2, HORN, "Head")
    # bat wings rising outward: dark spar on top, mauve membrane, ragged lower edge
    m.box(8, 16, 0, 13, 17, 1, WING_D, "RightWing")
    m.box(13, 17, 0, 17, 19, 1, WING_D, "RightWing")
    m.box(17, 10, 0, 18, 20, 1, WING_D, "RightWing")
    m.box(9, 8, 1, 16, 15, 1, MEMB, "RightWing")
    m.box(14, 16, 1, 16, 16, 1, MEMB, "RightWing")
    m.box(12, 6, 1, 16, 7, 1, MEMB, "RightWing")
    m.pivot("RightWing", 8, 13, 1)
    m.mirror_x(parts={"RightWing", "UpperTorso", "LowerTorso", "Head"})
    m.pivot("LeftWing", -7, 13, 1)
    # little tentacle tail curling out the back bottom
    m.box(-1, 3, 5, 1, 5, 8, CAP, "Tail")
    m.box(1, 2, 9, 3, 3, 10, CAP_D, "Tail")
    m.pivot("Tail", 0.5, 4, 5)
    # big red iris with a dark pupil, red veins on the white
    m.face(-5, 6, 5, 12, IRIS)
    for x in (-5, 5):
        m.face(x, 6, x, 6, WHITE); m.face(x, 12, x, 12, WHITE)
    m.face(-2, 7, 1, 10, PUPIL)
    m.box(8, 9, -4, 8, 9, -1, VEIN, "UpperTorso"); m.box(-8, 10, -3, -8, 10, 0, VEIN, "UpperTorso")
    return m
