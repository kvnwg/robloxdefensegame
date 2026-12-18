"""Bloater (Swamp regular, Explode: a toxic burst, waves 31-100): the pudge demon's round body (pudge_demon.py) swollen
into a sack of swamp gas. No horns, wings or pitchfork: a fat body of drowned blue-grey skin bulging at the sides and
back, glowing lime pustules all over it, a gas vent on top that glows, small sickly yellow eyes over a wide grimace
with lime drool, stubby arms and feet. Drowned blue-grey so it reads on the warm mud, the green moss and in the fog,
and so it isn't the Mud Hulk's olive (the first yellow-ochre sack read as a small Mud Hulk).
Kit Height 5 (not the pudge's 6), so at Size 0.9 it is a waddling 4.5 studs. The Bloat Lord (pudge_bloat_lord.py)
is this body with a king's regalia.
"""
import kits
from vox import Monster
from monsters._group_D import octo

kits.KITS.setdefault("pudge_bloater", dict(kits.BIPED, Height=5.0, Swing=0.5,
                                           Joints=kits.merge(kits.arms(1.2, 1.2), {"Root": dict(Roll=0.16)})))

SKIN, SKIN_D, BELLY = "#a3afba", "#7c8a98", "#c8d2da"     # drowned blue-grey sack, its shade, the paler belly
PUS = "#c8ff4a"                                           # glowing pustules (Neon)
FEET, MOUTH, EYE, PUPIL, TOOTH = "#3a3a48", "#2a1a10", "#e8e070", "#1c1420", "#f0e8c0"
VENT = "#5a5a28"

# pustules on the sides, back and top: (x, y, z, outward axis) - a 1x2 glowing bump
PUSTULES = [(11, 8, 0, "x"), (-11, 9, 2, "x"), (11, 10, 3, "x"), (-11, 7, -1, "x"), (7, 13, 4, "x"),
            (-10, 11, -3, "x"), (2, 8, 9, "z"), (-4, 7, 9, "z"), (6, 9, 8, "z"), (-1, 11, 8, "z"),
            (-6, 16, 3, "y"), (7, 16, -2, "y")]


def body(m, *, vent=True):
    """The swollen sack: feet, body, head, face, pustules, arms. Returns nothing; parts as the pudge demon's."""
    m.box(2, 0, -4, 5, 2, 1, FEET, "RightUpperLeg")
    m.pivot("RightUpperLeg", 3.5, 3, -1.5)
    octo(m, 0, 0, 3, 4, 7, SKIN_D, "LowerTorso", rz=6)
    octo(m, 0, 0, 5, 11, 9, SKIN, "UpperTorso", rz=7)
    m.box(-10, 6, -2, 10, 10, 4, SKIN, "UpperTorso")             # bulging out at the sides
    m.box(-8, 5, -3, 8, 11, 7, SKIN, "UpperTorso")               # and at the back
    m.box(-5, 6, 8, 5, 10, 8, SKIN, "UpperTorso")
    octo(m, 0, 0, 12, 15, 8, SKIN, "Head", rz=6)
    octo(m, 0, 0, 16, 17, 6, SKIN, "Head", rz=5)
    m.box(-5, 5, -7, 5, 15, -7, SKIN, "Head")                    # flat face plate
    m.set_part(-5, 5, -7, 5, 11, -7, "UpperTorso")
    m.pivot("LowerTorso", 0.5, 4, 0.5)
    m.pivot("UpperTorso", 0.5, 5, 0.5)
    m.pivot("Head", 0.5, 12, 0.5)
    # stubby arms
    m.box(9, 5, -4, 11, 8, -1, SKIN_D, "RightUpperArm")
    m.pivot("RightUpperArm", 10, 9, -2)
    # face: a paler belly under a wide grimace, small sickly eyes, heavy lids, lime drool
    m.face(-6, 5, 6, 10, BELLY, part="UpperTorso")
    m.face(-4, 8, 4, 9, MOUTH)
    m.face(-4, 9, -4, 9, BELLY)
    m.face(4, 9, 4, 9, BELLY)
    for x in (-3, -1, 2):
        m.face(x, 9, x, 9, TOOTH)
    for s in (1, -1):
        m.face(2 * s, 12, 3 * s, 13, EYE)
        m.face(2 * s, 12, 2 * s, 12, PUPIL)
        m.face(1 * s, 14, 4 * s, 14, SKIN_D)                     # heavy lids
    m.box(-2, 6, -8, -2, 7, -8, PUS, "UpperTorso")               # drool
    m.box(-2, 5, -8, -2, 5, -8, PUS, "UpperTorso")
    m.mirror_x(parts={"RightUpperLeg", "RightUpperArm"})
    m.pivot("LeftUpperLeg", -2.5, 3, -1.5)
    m.pivot("LeftUpperArm", -9, 9, -2)
    # glowing pustules
    for (x, y, z, ax) in PUSTULES:
        part = "Head" if y >= 12 else "UpperTorso"
        if ax == "z":
            m.box(x, y, z, x + 1, y, z, PUS, part)
        else:
            m.box(x, y, z, x, y, z + 1, PUS, part)
    if vent:
        # the gas vent on top: a dark collar round a glowing cap
        m.box(-2, 18, -2, 2, 18, 2, VENT, "Head")
        m.box(-1, 19, -1, 1, 19, 1, PUS, "Head")
    m.neon = {PUS}


def build():
    m = Monster("PudgeBloater", rig="Walk", height=5.0,
                notes="Bloater: a swollen drowned blue-grey gas sack with glowing pustules and a vent on top.")
    body(m)
    return m
