"""Hellhound Alpha (Volcano boss, wave 40, and with the Magma Drake at wave 80; it calls Magma Hounds): the
Hellhound (hellhound.py), the Magma Hounds' own model, grown into their pack leader. A lion's mane of fire round its
head (tongues of flame, red at the root, orange, yellow at the tips, licking out and up), big swept horns, a taller
flame tail. Same hide, face and flame crest as its hounds, so it reads as theirs, and nothing like the winged Magma
Drake it fights beside at wave 80.

Neon (m.neon): as the hellhound (eyes, orange and yellow flames)."""
import kits
from monsters import hellhound as HH

kits.KITS.setdefault("hellhound_alpha", dict(kits.KITS["hellhound"], Height=kits.BOSS_HEIGHT, Glow="#ff7a28"))

L = HH.L
HORN, HORN_D = HH.HORN, "#b8ad80"
R, O, Y = HH.RED, HH.ORANGE, HH.YELLOW

# flame tongues of the mane, right side (mirrored): (x0, x1, y0, y1, colour) at the back of the head (z -6..-5)
MANE = [
    # the ruff under the jaw
    (0, 6, L + 1, L + 2, R),
    (2, 5, L, L, O),
    # lower cheek tongue, licking out
    (6, 7, L + 2, L + 7, R), (8, 8, L + 3, L + 7, O), (9, 9, L + 5, L + 7, Y), (10, 10, L + 7, L + 8, Y),
    # upper tongue beside the ear, licking out and up
    (6, 7, L + 8, L + 13, R), (8, 8, L + 9, L + 14, O), (9, 9, L + 12, L + 15, Y), (10, 10, L + 15, L + 16, Y),
    # over the head, behind the crest and the horns' roots
    (0, 5, L + 12, L + 13, R), (2, 4, L + 14, L + 15, O), (3, 3, L + 16, L + 17, Y),
]


def build():
    m = HH.build()
    m.name, m.height, m.boss = "HellhoundAlpha", kits.BOSS_HEIGHT, True
    m.notes = "Hellhound Alpha: the hellhound with a mane of fire, big horns and a taller flame tail."
    # bigger horns in place of the hound's: out, back and up from the head's top corners
    for k in [k for k, (c, p) in m.v.items() if c == HH.HORN and p == "Head" and k[1] >= L + 12]:
        del m.v[k]
    for s in (1, -1):
        m.box(3 * s, L + 12, -11, 5 * s, L + 14, -8, HORN_D, "Head")
        m.box(5 * s, L + 15, -10, 7 * s, L + 16, -7, HORN, "Head")
        m.box(7 * s, L + 17, -8, 8 * s, L + 18, -5, HORN, "Head")
        m.box(8 * s, L + 19, -6, 8 * s, L + 21, -4, HORN, "Head")
        m.box(8 * s, L + 22, -4, 8 * s, L + 22, -3, HORN, "Head")
    # the mane of fire, round the back of the head
    for (x0, x1, y0, y1, c) in MANE:
        m.box(x0, y0, -6, x1, y1, -5, c, "Head")
        m.box(-x0, y0, -6, -x1, y1, -5, c, "Head")
    # a taller, wider flame tail
    m.box(-2, L + 10, 8, 2, L + 13, 10, O, "Tail")
    m.box(-2, L + 14, 8, 2, L + 19, 10, Y, "Tail")
    m.box(-1, L + 20, 8, 1, L + 23, 9, Y, "Tail")
    m.box(0, L + 24, 8, 0, L + 25, 8, Y, "Tail")
    return m
