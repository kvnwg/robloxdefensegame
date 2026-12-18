"""Goblin Chief (Grasslands boss, wave 30, and with the Orc Warlord at wave 90; docs/design-review/monster-variety/
PLAN.md): the Goblin Raider (goblin.py) made a warlord. Same body, head and walk, with what makes him the chief at
boss size: a horned iron helmet with a gold crown band and a red stone, angry brows over glowing eyes, a grey wolf-fur
mantle and cape, a crimson war tunic with a red loincloth and gold buckle, a big iron cleaver in his right fist, and
his war banner standing up from his back (red, gold trim, a gold skull), so he reads as the leader of the warband
even in a crowd of goblins.
"""
import kits
from vox import Monster
from monsters import goblin as G
from monsters._group_goblinoid import GOB_SKIN_D

kits.KITS.setdefault("goblin_chief", dict(kits.BOSS_BIPED, Height=kits.BOSS_HEIGHT, Glow="#ffd24a",
                                          Joints=kits.arms(1.6)))

TUNIC, PANTS = "#8e2f2a", "#3e2a22"                 # crimson war tunic, dark breeches
IRON, IRON_L = "#5f6674", "#838b9b"                 # helmet
HORN, HORN_D = "#efe6cf", "#cbbf9c"
GOLD, GOLD_D = "#f0b43c", "#c88a1a"
GEM, EYE = "#ff3b3b", "#ffb02a"                     # Neon
FUR, FUR_D = "#c3baa9", "#9a9182"                   # grey wolf pelt
CLOTH, CLOTH_D = "#c0362f", "#8e2424"               # banner and loincloth red
WOOD, WOOD_D = "#6b4426", "#4a2c17"
STEEL, STEEL_D, EDGE = "#a9b2c0", "#6f7888", "#e3e8ef"

# horn rows, right side (x0, x1, y, z0, z1): out of the helmet's sides, out and up, the tips curling in
HORN_ROWS = ((7, 8, 22, -2, 0), (8, 10, 23, -2, 0), (10, 11, 24, -2, 0), (11, 12, 25, -2, -1), (11, 12, 26, -2, -1),
             (11, 11, 27, -2, -1), (10, 10, 28, -2, -2))


def build():
    m = G.build()
    m.name, m.boss, m.height = "GoblinChief", True, kits.BOSS_HEIGHT
    m.notes = "Goblin Chief: horned helmet with a gold crown band, fur mantle, cleaver, war banner on his back."
    # ---- war colours; the topknot, the dagger and the pouch go ----
    for k, (c, p) in list(m.v.items()):
        if c in (G.HAIR, G.HAIR_D) or (p == "RightUpperArm" and c in (G.HILT, G.STEEL)) or c == G.GOLD:
            del m.v[k]
        elif c == G.TUNIC:
            m.v[k] = (TUNIC, p)
        elif c == G.PANTS:
            m.v[k] = (PANTS, p)
    # ---- angry brows (inner ends lowered over the eyes) and glowing eyes ----
    for s in (1, -1):
        m.face(2 * s, 17, 2 * s, 17, GOB_SKIN_D)
        m.face(3 * s, 15, 4 * s, 16, EYE)
    # ---- horned iron helmet: gold crown band round the brow with a red stone, iron dome, ivory horns ----
    m.paint(-7, 21, -8, 7, 22, 6, IRON)
    m.paint(-7, 21, -8, 7, 21, 6, GOLD)
    m.box(-5, 23, -5, 5, 23, 3, IRON, "Head")
    m.box(-3, 24, -3, 3, 24, 1, IRON_L, "Head")
    m.box(-1, 25, -2, 1, 25, 0, IRON, "Head")
    for x in (-4, 0, 4):                                            # gold crown points on the band's front
        m.box(x, 22, -6, x, 22 + (2 if x == 0 else 1), -6, GOLD, "Head")
    m.box(0, 21, -7, 0, 21, -7, GEM, "Head")
    for s in (1, -1):
        for (x0, x1, y, z0, z1) in HORN_ROWS:
            m.box(x0 * s, y, z0, x1 * s, y, z1, HORN_D if y >= 27 else HORN, "Head")
    # ---- grey wolf-fur mantle over the shoulders and a cape down the back ----
    m.box(-9, 10, -3, 9, 10, 3, FUR, "UpperTorso")
    for s in (1, -1):
        m.box(7 * s, 11, -2, 9 * s, 11, 2, FUR, "UpperTorso")
        m.box(9 * s, 9, -3, 9 * s, 9, 3, FUR_D, "UpperTorso")
    m.box(-6, 3, 3, 6, 9, 3, FUR_D, "UpperTorso")
    for x in (-5, -2, 1, 4):
        m.box(x, 2, 3, x + 1, 2, 3, FUR_D, "UpperTorso")             # ragged hem
    # ---- red loincloth with a gold hem under a big gold buckle ----
    m.box(-2, 1, -4, 2, 4, -4, CLOTH, "LowerTorso")
    m.box(-2, 1, -4, 2, 1, -4, GOLD, "LowerTorso")
    m.box(-1, 4, -5, 1, 5, -5, GOLD, "LowerTorso")
    # ---- big iron cleaver held forward in the right fist (like the raider's dagger, but a chief's) ----
    m.box(7, 5, -4, 8, 6, -2, WOOD_D, "RightUpperArm")              # handle out of the fist
    m.box(8, 2, -11, 8, 7, -5, STEEL, "RightUpperArm")
    m.box(8, 7, -11, 8, 7, -5, STEEL_D, "RightUpperArm")            # spine
    m.box(8, 2, -11, 8, 2, -5, EDGE, "RightUpperArm")               # bright edge
    m.box(8, 6, -10, 8, 6, -10, WOOD_D, "RightUpperArm")            # hanging hole
    # ---- war banner on his back (a nobori: the pole up its left edge, a crossbar on top), red with gold trim and a
    # gold skull, so it shows from the front over his helmet and from behind ----
    m.box(-6, 6, 3, -4, 8, 5, WOOD_D, "UpperTorso")                 # holder strapped to the back
    m.box(-6, 6, 5, -6, 37, 5, WOOD, "UpperTorso")                  # pole
    m.box(-6, 36, 5, 6, 36, 5, WOOD, "UpperTorso")                  # crossbar
    m.box(-5, 28, 5, 5, 35, 5, CLOTH, "UpperTorso")                 # flag
    m.box(5, 28, 5, 5, 35, 5, GOLD, "UpperTorso")                   # gold trim on the free edge and the hem
    m.box(-5, 28, 5, 4, 28, 5, GOLD, "UpperTorso")
    m.box(-6, 38, 5, -6, 38, 5, GOLD, "UpperTorso")                 # finials
    m.box(6, 37, 5, 6, 37, 5, GOLD, "UpperTorso")
    m.box(-5, 27, 5, -3, 27, 5, CLOTH, "UpperTorso")                # swallowtail points
    m.box(3, 27, 5, 5, 27, 5, CLOTH, "UpperTorso")
    m.box(-4, 26, 5, -4, 26, 5, CLOTH_D, "UpperTorso")
    m.box(4, 26, 5, 4, 26, 5, CLOTH_D, "UpperTorso")
    # gold skull in the middle of the flag (it shows on both faces)
    m.box(-2, 31, 5, 2, 34, 5, GOLD, "UpperTorso")
    m.box(-1, 30, 5, 1, 30, 5, GOLD, "UpperTorso")
    m.box(-1, 32, 5, -1, 32, 5, CLOTH_D, "UpperTorso")
    m.box(1, 32, 5, 1, 32, 5, CLOTH_D, "UpperTorso")
    m.box(-2, 34, 5, -2, 34, 5, CLOTH, "UpperTorso")
    m.box(2, 34, 5, 2, 34, 5, CLOTH, "UpperTorso")
    m.neon = {GEM, EYE}
    m._greedy_cache = None
    return m
