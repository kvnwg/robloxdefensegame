"""Rime Warlord (Snow boss, wave 90, Size 4.5): the orc (orc.py) with the frost-blue skin of the Rime Ogres it calls
in, made their warlord: a dark iron helm with curling ice-bone horns and a crown of glowing ice crystals (the black
topknot goes), a nasal guard, glowing ice eyes, a white bear-pelt mantle over both shoulders, an ice pauldron on each
shoulder with crystal spikes, a steel-blue breastplate, a tattered navy cape, and the battle axe made of ice with a
glowing edge. The Grasslands Orc Warlord is the plain green orc at boss size; the Rime Ogre (OrcFrost) is the plain
orc in frost blue. Same rig and swing as the orc.
"""
import kits
from monsters import orc as O
from monsters._group_goblinoid import rbox

kits.KITS.setdefault("orc_warlord_frost", dict(kits.KITS["orc"], Height=kits.BOSS_HEIGHT, Glow="#7fe6ff"))

SKIN, ARM, SKIN_D = "#7c9ccc", "#6f8bc1", "#426eb9"         # the Rime Ogre's skin, arms, fists
IRON, IRON_D = "#3c4456", "#2a3040"                         # dark iron helm
PLATE = "#56627a"                                           # steel-blue breastplate
LEG, BOOT, BELT, STRAP = "#2c3242", "#1e2230", "#262332", "#302e40"
FUR, FUR_D = "#dfe6f0", "#aab6c8"                           # white bear pelt and its shade
ICE, ICE_D, CRYSTAL = "#8fd0f4", "#4f8fd0", "#bff4ff"       # ice armour, its shade, glowing crystals (Neon)
EYE_GLOW = "#7fe6ff"                                        # Neon
HORN, HORN_D, HORN_T = "#9aa8c4", "#6a7690", "#dfe8f4"       # grey horns, darker roots, pale tips
CAPE, BUCKLE, HAFT, TUSK = "#22305e", "#c8a050", "#38354a", "#eef4ff"

RECOLOR = {O.SKIN: SKIN, O.ARM: ARM, O.SKIN_D: SKIN_D, O.TUNIC: PLATE, O.LEG: LEG, O.BOOT: BOOT, O.BELT: BELT,
           O.STRAP: STRAP, O.FLAP: FUR_D, O.BUCKLE: BUCKLE, O.WOOD: HAFT, O.CAP: IRON_D, O.STEEL: ICE,
           O.STEEL_D: ICE_D, O.STEEL_E: CRYSTAL, O.BONE: CRYSTAL, O.EYE: EYE_GLOW, O.TUSK: TUSK}


def put(m, x, y, z, c, part):
    """Set a voxel only where there is none (the collar and cape wrap round what is already there)."""
    if (x, y, z) not in m.v:
        m.v[(x, y, z)] = (c, part)


def build():
    m = O.build()
    m.name = "OrcWarlordFrost"
    m.height = kits.BOSS_HEIGHT
    m.boss = True
    m.notes = "Rime Warlord: the orc in the Rime Ogre's frost blue with a horned ice-crowned helm, a pelt and ice axe."
    y0 = 18
    for k in [k for k, (c, p) in m.v.items() if p == "Head" and k[1] >= y0 + 13]:
        del m.v[k]                                                    # the topknot goes under the helm
    m.v = {k: (RECOLOR.get(c, c), p) for k, (c, p) in m.v.items()}
    # ---- helm: a dark iron dome over the top of the head, a rim, a nasal guard between the eyes ----
    rbox(m, -8, y0 + 10, -6, 8, y0 + 13, 5, IRON, "Head")
    m.box(-8, y0 + 10, -7, 8, y0 + 10, -7, IRON_D, "Head")          # rim over the brow
    m.box(0, y0 + 5, -7, 0, y0 + 9, -7, IRON_D, "Head")             # nasal guard
    # ---- big grey horns curling out and up from the helm's sides, pale tips turning forward ----
    for s in (1, -1):
        m.box(9 * s, y0 + 9, -2, 11 * s, y0 + 12, 1, HORN_D, "Head")
        m.box(12 * s, y0 + 10, -2, 14 * s, y0 + 13, 1, HORN, "Head")
        m.box(13 * s, y0 + 14, -2, 15 * s, y0 + 16, 0, HORN, "Head")
        m.box(14 * s, y0 + 17, -3, 15 * s, y0 + 18, -1, HORN_T, "Head")
        m.box(14 * s, y0 + 19, -4, 14 * s, y0 + 19, -3, HORN_T, "Head")
    # ---- a crown of ice crystals standing on the helm, tallest in the middle of the brow ----
    m.box(-5, y0 + 14, -5, 5, y0 + 14, -5, ICE_D, "Head")
    for (x0, x1, h) in ((-1, 1, 5), (3, 4, 4), (-4, -3, 4)):
        m.box(x0, y0 + 15, -5, x1, y0 + 14 + h, -5, CRYSTAL, "Head")
    m.box(0, y0 + 20, -5, 0, y0 + 22, -5, CRYSTAL, "Head")
    for x in (3, -3):
        m.box(x, y0 + 19, -5, x, y0 + 19, -5, CRYSTAL, "Head")
    for (x, z, h) in ((6, -3, 2), (-6, -3, 2), (0, 2, 2)):
        m.box(x, y0 + 14, z, x, y0 + 13 + h, z, CRYSTAL, "Head")
    # ---- a white bear pelt round the neck and over the shoulders, shaded underneath ----
    for x in range(-11, 12):
        for z in range(-6, 7):
            for y in range(16, 20):
                if (abs(x) >= 10 or z in (-6, 6)) or y == 19:
                    put(m, x, y, z, FUR_D if y == 16 else FUR, "UpperTorso")
    # ---- an ice pauldron on the right shoulder too (behind the axe), crystal spikes on both ----
    m.box(11, 16, -1, 16, 20, 4, ICE, "RightUpperArm")
    m.box(11, 16, -1, 16, 16, 4, ICE_D, "RightUpperArm")
    for z in (0, 3):
        m.box(13, 21, z, 14, 22, z, CRYSTAL, "RightUpperArm")
        m.box(14, 23, z, 14, 23, z, CRYSTAL, "RightUpperArm")
    # ---- a tattered navy cape down the back ----
    for x in range(-9, 10):
        low = 4 + (2 if x % 4 == 0 else 1 if x % 2 == 0 else 0)
        for y in range(low, 19):
            put(m, x, y, 4, CAPE, "UpperTorso")
    # ---- the axe: an ice crystal on top of the haft, icicles on the blade's top edge ----
    m.box(13, 31, -3, 14, 33, -2, CRYSTAL, "RightUpperArm")
    m.box(13, 34, -3, 13, 34, -3, CRYSTAL, "RightUpperArm")
    for (x, h) in ((17, 2), (19, 1)):
        m.box(x, 30, -3, x, 29 + h, -2, CRYSTAL, "RightUpperArm")
    m.neon = {CRYSTAL, EYE_GLOW}
    m._greedy_cache = None
    return m
