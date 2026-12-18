"""Imp King (Volcano boss, wave 30; he calls Cinder Imps and Cinder Bombs): the Imp (imp.py) crowned. A gold crown
with ember gems sits between his horns, a deep violet royal mantle with an ash-white ermine collar and hem hangs from
his shoulders to the ground in place of the bat wings, a gold sceptre with a burning ember gem is in his right hand
and the imp's fireball is his royal orb in the left. Glowing eyes. The same big square head and stubby body as his
imps, so he reads as their king, and nothing like the Caldera Tyrant (a tall winged demon with a trident).

Neon (m.neon): the fireball (FIRE, HOT, FLAME as on the imp), GEM (crown and sceptre), EYE (eyes)."""
import kits
from monsters import imp as I

kits.KITS.setdefault("imp_king", dict(kits.BOSS_BIPED, Height=kits.BOSS_HEIGHT, Glow="#ff8a3a",
                                      Joints=kits.arms(kits.WEAPON, 1.7)))   # sceptre right, the orb thrown left

GOLD, GOLD_D = "#f2c230", "#c8962a"
GEM = "#ff6a1e"
EYE = "#ffd36a"
MANTLE, MANTLE_D = "#6a3a86", "#4e2a64"
ERMINE, SPOT = "#f2ebe0", "#1a1420"


def build():
    m = I.build()
    m.name, m.height, m.boss = "ImpKing", kits.BOSS_HEIGHT, True
    m.notes = "Imp King: the imp with a gold crown, a violet ermine-trimmed mantle, a sceptre and a fire orb."
    # no bat wings: the mantle hangs where they were
    for k in [k for k, (c, p) in m.v.items() if p in ("LeftWing", "RightWing")]:
        del m.v[k]
    m.pivots.pop("LeftWing", None)
    m.pivots.pop("RightWing", None)
    # glowing eyes (the pupils stay: he still glances to his right)
    for k, (c, p) in list(m.v.items()):
        if c == I.EYE:
            m.v[k] = (EYE, p)
    # ---- royal mantle: from under the back of the head to the ground, flaring out at the hem ----
    rows = {8: 5, 7: 6, 6: 6, 5: 7, 4: 7, 3: 8, 2: 8, 1: 9}         # y -> half width
    for y, w in rows.items():
        m.box(-w, y, 5, w, y, 5, MANTLE, "UpperTorso")
        m.box(-w + 1, y, 6, w - 1, y, 6, MANTLE_D, "UpperTorso")     # its thickness, darker
    for s in (1, -1):                                                # the sides sweep forward round the legs
        m.box(8 * s, 1, 1, 9 * s, 3, 4, MANTLE, "UpperTorso")
        m.box(7 * s, 4, 2, 7 * s, 5, 4, MANTLE, "UpperTorso")
    # ermine hem along the bottom, and the collar under the head's back edge, with black tails
    m.box(-9, 0, 5, 9, 0, 6, ERMINE, "UpperTorso")
    for s in (1, -1):
        m.box(8 * s, 0, 1, 9 * s, 0, 4, ERMINE, "UpperTorso")
    m.box(-6, 9, 5, 6, 9, 6, ERMINE, "UpperTorso")
    for x in (-6, -3, 0, 3, 6):
        m.box(x, 0, 5, x, 0, 5, SPOT, "UpperTorso")
    for x in (-4, 4):
        m.box(x, 9, 5, x, 9, 5, SPOT, "UpperTorso")
    for s in (1, -1):
        m.box(9 * s, 0, 2, 9 * s, 0, 2, SPOT, "UpperTorso")
        # ermine shoulder pieces at the sides of the body, under the head
        m.box(4 * s, 8, -3, 5 * s, 8, 4, ERMINE, "UpperTorso")
        m.box(5 * s, 8, 0, 5 * s, 8, 0, SPOT, "UpperTorso")
    # ---- crown: a gold coronet round the top of the head, five points along the front, ember gems ----
    x0, x1, z0, z1 = -7, 7, -5, 4
    for y, c in ((21, GOLD_D), (22, GOLD)):
        m.box(x0, y, z0, x1, y, z0, c, "Head")
        m.box(x0, y, z1, x1, y, z1, c, "Head")
        m.box(x0, y, z0, x0, y, z1, c, "Head")
        m.box(x1, y, z0, x1, y, z1, c, "Head")
    for x, h in ((-7, 2), (-4, 2), (0, 4), (4, 2), (7, 2)):         # front points, the centre one tallest
        m.box(x, 23, z0, x, 22 + h, z0, GOLD, "Head")
    for x in (-7, 0, 7):                                             # lower points at the back
        m.box(x, 23, z1, x, 23, z1, GOLD, "Head")
    m.box(0, 21, z0 - 1, 0, 22, z0 - 1, GEM, "Head")                 # ember gems on the front of the band
    for s in (1, -1):
        m.box(4 * s, 21, z0 - 1, 4 * s, 21, z0 - 1, GEM, "Head")
    # ---- sceptre: the right arm reaches out past the head and holds a tall gold rod; its gold cup and burning
    # ember gem stand as high as the crown's points, beside the head, so they show from the front and over the head
    # from his left (lower, the head hid them) ----
    for k in [k for k, (c, p) in m.v.items() if p == "RightUpperArm"]:
        del m.v[k]
    m.box(4, 5, -1, 9, 7, 0, I.RED, "RightUpperArm")
    m.box(10, 1, -1, 10, 21, -1, GOLD_D, "RightUpperArm")
    m.box(9, 22, -2, 11, 22, 0, GOLD, "RightUpperArm")
    m.box(9, 23, -2, 11, 25, 0, GEM, "RightUpperArm")
    m.box(10, 23, -3, 10, 25, 1, GEM, "RightUpperArm")
    m.box(8, 24, -1, 12, 24, -1, GEM, "RightUpperArm")
    m.box(10, 26, -1, 10, 27, -1, GOLD, "RightUpperArm")
    m.neon = set(m.neon) | {GEM, EYE}
    return m
