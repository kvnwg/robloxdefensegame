"""Ash Minotaur (Volcano boss, wave 70; it charges and slams): the Minotaur (minotaur.py) burnt to ash with the fire
still inside. Ash-grey fur with a pale ash muzzle; lava cracks glow through its hide (a branching fissure across its
back, cracks on its chest either side of the strap and on its arms, one down its forehead between the brows); black
iron bracers, kilt plates and axe with a molten edge; ember eyes; a bronze nose ring; a dark crimson kilt; pale
horns (they stay pale so the head reads against the dark ground). The Desert's Sun Minotaur (tawny, gold, lapis) is
the same minotaur; this one is grey, black and burning, nothing alike in colour.

A derived base rather than a colour variant: recoloured alone it read as a plain grey block, too dull for a wave-70
boss; the cracks are what make it a creature of the Volcano. They stand one voxel proud of the hide, magma oozing out
of it: painted into the hide they looked the same but split its big boxes (198 parts against 139).

Neon (m.neon): LAVA (cracks, the axe's edge), EYE (eyes)."""
import kits
from monsters import minotaur as MI

kits.KITS.setdefault("minotaur_ash", dict(kits.KITS["minotaur"], Glow="#ff6a1e"))

LAVA, EYE = "#ff6a1e", "#ff7a22"
COLOURS = {
    MI.FUR: "#5e5456", MI.FUR_D: "#463e40", MI.FUR_DD: "#2e2628",            # ash fur, its shade, brows / belt / strap
    MI.SNOUT: "#9a8c88", MI.NOSTRIL: "#1a1214", MI.RING: "#b8682a",          # pale ash muzzle, bronze ring and buckle
    MI.HORN: "#d8ccb8", MI.HORN_D: "#a89a86",
    MI.EYE: EYE,
    MI.STEEL: "#3a3438", MI.STEEL_D: "#2a2428", MI.STEEL_L: LAVA,           # black iron, the axe's edge molten
    MI.KILT: "#8a2418", MI.HOOF: "#1a1416", MI.WOOD: "#3e2a1c",
}

# cracks, as (x, y) on the torso's front (clear of the strap and the belt) and back
CHEST = [(-7, 19), (-6, 18), (-5, 18), (-4, 17), (-3, 16), (-3, 15), (-5, 17), (-6, 16),
         (2, 15), (3, 14), (4, 14), (5, 13), (6, 12), (7, 12)]
BACK = [(-4, 20), (-3, 19), (-3, 18), (-2, 17), (-1, 16), (0, 15), (0, 14), (1, 13), (2, 12),     # the main fissure
        (-3, 16), (-4, 15), (-5, 15), (-6, 14),                                                   # a branch down-left
        (1, 16), (2, 17), (3, 17), (4, 18),                                                       # a branch up-right
        (6, 15), (6, 14), (5, 13), (6, 12)]                                                       # a short crack
# (y, z) on the outer face of each upper arm (the right one clear of the axe's handle)
ARM = [(19, 0), (18, 0), (17, 1), (16, 1), (15, 0), (14, 0)]
# the forehead: (x, y) down its front between the brows, then (x, z) over the top of the forehead block
BROW = [(0, 31), (0, 30), (-1, 29), (-1, 28)]
CROWN = [(0, -3), (0, -2), (1, -1), (1, 0)]


def _proud(m, part, x, y, z, dx=0, dz=0):
    m._set(x + dx, y, z + dz, LAVA, part)


def build():
    m = MI.build()
    m.name = "MinotaurAsh"
    m.notes = "Ash Minotaur: the minotaur in ash with lava cracks, black iron and a molten axe edge."
    for k, (c, p) in list(m.v.items()):
        m.v[k] = (COLOURS.get(c, c), p)

    def zs(x, y, part):
        return [k[2] for k in m.v if k[0] == x and k[1] == y and m.v[k][1] == part]

    for (x, y) in CHEST:
        _proud(m, "UpperTorso", x, y, min(zs(x, y, "UpperTorso")), dz=-1)
    for (x, y) in BACK:
        _proud(m, "UpperTorso", x, y, max(zs(x, y, "UpperTorso")), dz=1)
    for part, side in (("LeftUpperArm", -1), ("RightUpperArm", 1)):
        for (y, z) in ARM:
            xs = [k[0] for k in m.v if k[1] == y and k[2] == z and m.v[k][1] == part and abs(k[0]) <= 12]
            _proud(m, part, max(xs) if side > 0 else min(xs), y, z, dx=side)
    for (x, y) in BROW:
        _proud(m, "Head", x, y, min(zs(x, y, "Head")), dz=-1)
    top = max(k[1] for k, (c, p) in m.v.items() if p == "Head" and k[0] == 0 and k[2] == -3)
    for (x, z) in CROWN:
        m._set(x, top + 1, z, LAVA, "Head")
    m.neon = {LAVA, EYE}
    return m
