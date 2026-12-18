"""Great Lava Wyrm (Volcano boss, wave 20): the Lava Wyrm (serpent_lava.py) grown into a boss. A pair of big ash-grey
horns rooted in obsidian sweeps out and back from its head in a V, an obsidian crest runs down the middle of its
crown and smaller horns flare from its cheeks; white-hot fangs; a lava crack splits the top of its head; lava glows in
every gap of its coil and pools in the coil's crown. Same coil, neck and head as the serpent, at boss height with a
lava glow.

The horns are ash grey, not obsidian: black horns vanished on the dark head and the dark ground.

Neon (m.neon): EMBER (seams, crack, mouth slit, tongue, the pool), HOT (eyes, fang tips)."""
import kits
from monsters import serpent_lava as L

kits.KITS.setdefault("serpent_lava_boss", dict(kits.KITS["serpent"], Height=kits.BOSS_HEIGHT, Glow="#ff6a1e"))

HORN, HORN_L = "#7a6a70", "#a8969a"
FANG = "#f4e6cc"
H = L.H


def build():
    m = L.build(seams=(3, 6, 9, 12))
    m.name, m.height, m.boss = "SerpentLavaBoss", kits.BOSS_HEIGHT, True
    m.notes = "Great Lava Wyrm: the Lava Wyrm with big horns, a crest, fangs and more lava."
    O, OL, E, HOT = L.OBSIDIAN, L.OBSIDIAN_L, L.EMBER, L.HOT
    for s in (1, -1):
        # the big horns: an obsidian root on the head's top corner, then out, up and back to a lighter tip
        m.box(4 * s, H + 7, -4, 5 * s, H + 9, -1, O, "Head")
        m.box(5 * s, H + 10, -3, 7 * s, H + 11, 0, HORN, "Head")
        m.box(7 * s, H + 12, -1, 8 * s, H + 13, 2, HORN, "Head")
        m.box(8 * s, H + 14, 1, 9 * s, H + 15, 3, HORN, "Head")
        m.box(9 * s, H + 16, 3, 9 * s, H + 17, 4, HORN_L, "Head")
        # cheek horns flaring out and back below the eyes
        m.box(6 * s, H + 2, -6, 7 * s, H + 3, -4, O, "Head")
        m.box(8 * s, H + 3, -4, 8 * s, H + 4, -2, OL, "Head")
        # fangs at the corners of the mouth, white-hot tips
        m.box(3 * s, H, -13, 3 * s, H + 1, -13, FANG, "Head")
        m.box(3 * s, H - 1, -13, 3 * s, H - 1, -13, HOT, "Head")
    # crest of three obsidian spines down the middle of the crown
    for (z, h) in ((-6, 2), (-4, 3), (-2, 2)):
        m.box(0, H + 8, z, 0, H + 7 + h, z, O, "Head")
        m.box(0, H + 8 + h, z, 0, H + 8 + h, z, OL, "Head")
    # a lava crack zig-zagging across the top of the head, beside the crest
    for (x, z) in ((2, -8), (2, -7), (1, -7), (1, -6), (2, -5), (2, -4), (3, -3)):
        m.v[(x, H + 7, z)] = (E, "Head")
    # lava pooled in the crown of the coil
    m.box(-1, 13, 2, 1, 13, 4, E, "LowerTorso")
    m.neon = {E, HOT}
    return m
