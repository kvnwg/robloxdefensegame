from monsters._group_C import CMonster as Monster
from monsters._group_C import octo

PURP, PURP_L, PURP_D = "#5a3a9c", "#6b4bb4", "#2c2142"
EYE, GLOW, FANG = "#1a1424", "#7af0a6", "#f2ece0"
HORN, HORN_D = "#cdb88c", "#a8946a"


def build():
    m = Monster("SlimeShadow", rig="Hop", height=3.6,
                notes="Neon: eye slits + flame (#7af0a6).")
    # body: dark base, purple bulge, lighter stepped dome
    octo(m, 0, 1, 6, 3, PURP_D)
    octo(m, 2, 6, 7, 4, PURP)
    octo(m, 7, 8, 6, 4, PURP)
    octo(m, 9, 9, 5, 3, PURP_L)
    octo(m, 10, 10, 3, 2, PURP_L)
    # face: dark eye sockets with glowing green slits, fanged mouth
    m.face(2, 3, 4, 6, EYE); m.face(-4, 3, -2, 6, EYE)
    m.face(3, 4, 3, 5, GLOW); m.face(-3, 4, -3, 5, GLOW)
    m.face(-1, 1, 1, 2, EYE)
    m.face(-1, 2, -1, 2, FANG); m.face(1, 2, 1, 2, FANG)
    # stubby horns (Head) at the dome edge, curving out and up
    m.box(4, 10, 0, 5, 11, 1, HORN, "Head")
    m.box(5, 12, 0, 6, 12, 1, HORN, "Head")
    m.box(6, 13, 1, 6, 13, 1, HORN_D, "Head")
    m.mirror_x(parts={"Head"})
    # green ghost flame, flickering to one side
    m.box(-1, 11, -1, 1, 13, 1, GLOW, "Head")
    m.box(0, 14, -1, 1, 15, 0, GLOW, "Head")
    m.box(1, 16, -1, 1, 16, -1, GLOW, "Head")
    m.pivot("Head", 0.5, 11, 0.5)
    m.pivot("UpperTorso", 0.5, 0, 0.5)
    return m
