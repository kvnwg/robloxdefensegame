"""Blue slime (sheet 1, row 0, col 1): the family body in sky blue under a cream frosting cap, with three glowing
ice crystals standing on top. Same face as the green slime."""
from vox import Monster
from monsters._group_slime import TOP, body, cute_face, surface, recolour

BODY, BASE = "#5aabe6", "#4a90c8"
FROST = "#f2eadb"
ICE, CRYSTAL = "#7cb4dc", "#88f0f8"          # crystal feet, glowing crystals (Neon)
EYE, SHINE, MOUTH, CHEEK = "#241c2e", "#f5f0e0", "#6e293c", "#f0a0b8"


def build():
    m = Monster("SlimeBlue", rig="Hop", height=3.6)
    # frosting covers the dome from row 12 (the disc change, so it costs no extra parts); the blue shoulder ledge
    # shows under it as on the sheet, and the frosting runs one row lower across the front
    body(m, lambda y: FROST if y >= 12 else (BASE if y == 0 else BODY))
    recolour(m, [(x, y, z) for (x, y, z) in surface(m) if y == 11 and z <= -7 and -3 <= x <= 2], FROST)
    cute_face(m, EYE, SHINE, MOUTH, CHEEK)
    # three glowing ice crystals, each on a darker ice foot (Head: they nod with the hop); the tallest in the
    # middle, a shorter one to the +X side and the shortest behind on the -X side, apart as on the sheet
    t = TOP
    m.box(-2, t, -2, -1, t + 1, -1, ICE, "Head")
    m.box(-2, t + 2, -2, -1, t + 4, -1, CRYSTAL, "Head")
    m.box(-2, t + 5, -1, -1, t + 5, -1, CRYSTAL, "Head")
    m.box(2, t, -1, 3, t, 0, ICE, "Head")
    m.box(2, t + 1, -1, 3, t + 2, 0, CRYSTAL, "Head")
    m.box(2, t + 3, 0, 3, t + 3, 0, CRYSTAL, "Head")
    m.box(-4, t, 0, -3, t, 2, ICE, "Head")
    m.box(-4, t + 1, 1, -3, t + 2, 2, CRYSTAL, "Head")
    m.pivot("Head", 0, t, 0)
    m.neon = {CRYSTAL}
    return m
