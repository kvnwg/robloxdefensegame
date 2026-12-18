"""The dread knight (a boss base) as the base of a REGULAR monster's colour variants (DreadKnightHellfire, the Volcano's
Hellfire Knight). Same voxels and the same Lua module in Studio (Base "DreadKnight"); only the kit differs: a regular
knight's walk (like living_armor), Height 5.5 like the other knights, no boss Glow, Boss = false.

A variant can only add kit options over its base's kit (kits.KITS["dread_knight"] has the boss Glow and walk), so a
regular variant names this module as its base instead. The leading underscore keeps build.py (all_names) from writing
it as a data module of its own: it would overwrite DreadKnight.lua."""
import kits
from monsters import dread_knight

kits.KITS.setdefault("_dread_knight_regular", dict(kits.BIPED, Height=5.5, Swing=0.45, ArmSwing=0.3,
                                                   Joints=kits.arms(kits.WEAPON, 0.7)))  # greatsword right


def build():
    m = dread_knight.build()
    m.boss = False
    return m
