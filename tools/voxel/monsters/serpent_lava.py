"""Lava Wyrm (Volcano, the burrower, docs/design-review/monster-variety/PLAN.md): the serpent (monsters/serpent.py)
cooled into black basalt. Lava glows in the gaps between its coils and runs in a seam down the back of its neck; its
eyes, mouth slit and forked tongue burn; obsidian brow ridges and swept-back horns; a molten belly and jaw. Same coil,
neck and head as the serpent, so it slithers, dives and strikes the same way.

The basalt is lighter than the Volcano ground (art direction: a lighter rim so monsters read against the ground);
the glowing gaps are the bottom layer of each upper coil, so from above you see dark coils with lava between them,
not glowing plates.

Neon (m.neon): EMBER (seams, mouth slit, tongue), HOT (eyes)."""
import kits
from monsters import serpent as SP

kits.KITS.setdefault("serpent_lava", dict(kits.KITS["serpent"]))

BASALT_D, BASALT, BASALT_L = "#2e2628", "#463c40", "#5e5256"     # bottom coil, coils, lit coils
HEAD, SNOUT, CROWN = "#544a4d", "#6e6366", "#342c2f"
MOLTEN = "#c8461f"                                               # belly scales and jaw
OBSIDIAN, OBSIDIAN_L = "#1a1420", "#3a2e40"
EMBER, HOT = "#ff6a1e", "#ffc94a"

SEAMS = (3, 6, 9)                     # bottom layer of the coil tiers 3-5, 6-8 and 9-11
H = SP.H


def build(seams=SEAMS):
    m = SP.build()
    m.name = "SerpentLava"
    cmap = {SP.GREEN_D: BASALT_D, SP.GREEN: BASALT, SP.GREEN_L: BASALT_L, SP.TOP: CROWN, SP.BELLY: MOLTEN,
            SP.BROW: OBSIDIAN, SP.PUPIL: HOT, SP.TONGUE: EMBER}
    for k, (c, p) in list(m.v.items()):
        if p in ("Head", "UpperTorso") and c == SP.GREEN:
            nc = HEAD
        elif p == "Head" and c == SP.GREEN_L:
            nc = SNOUT
        else:
            nc = cmap.get(c, c)
        m.v[k] = (nc, p)
    m.face(-3, H + 1, 3, H + 1, EMBER)                       # the mouth slit burns
    for k, (c, p) in list(m.v.items()):                      # lava between the coils
        if k[1] in seams and p == "LowerTorso":
            m.v[k] = (EMBER, p)
    m.box(0, 9, 0, 0, 15, 0, EMBER, "UpperTorso")            # and in a seam down the back of the neck
    for s in (1, -1):                                        # horns swept back from the brow ridges
        m.box(3 * s, H + 7, -4, 4 * s, H + 8, -2, OBSIDIAN, "Head")
        m.box(4 * s, H + 8, -2, 4 * s, H + 9, 0, OBSIDIAN, "Head")
        m.box(4 * s, H + 9, 1, 4 * s, H + 10, 1, OBSIDIAN_L, "Head")
    m.neon = {EMBER, HOT}
    return m
