"""Magma slime (sheet 2, row 0, col 0): the slime family body as a red ball under a dark rock crust. A black rim
where the crust meets the jelly, grey rock terraces with glowing lava cracks, a lighter rock knob on top and a
stepped flame on it. Grumpy face: tall slit eyes at the edges of the face, a long flat mouth, lava glints in the
eyes' inner top corners; one crack drips over the rim into the -X eye.

Neon (m.neon): LAVA (cracks, drip, glints, flame).

The cracks are painted flush into the crust. Every painted voxel splits the terrace boxes, so the crack paths
were picked by a search for the cheapest look-alike of the sheet's pattern (67 boxes in all)."""
from vox import Monster
from monsters._group_slime import TOP, body, px

RED, RED_D = "#cb4b3f", "#a3382f"
RIM = "#2a1c2e"
ROCK, ROCK_L = "#5f5a55", "#75706a"
LAVA = "#ffc25a"
EYE = "#261c2c"

CRACKS = [
    # front, -X side of the face: from the knob down to the rim above the -X eye
    (-1, 15, -4), (-2, 15, -4), (-2, 14, -5), (-2, 14, -6), (-3, 14, -6), (-4, 14, -6), (-5, 13, -6),
    # its branch along the -X terraces
    (-3, 14, -5), (-4, 14, -5), (-5, 13, -5), (-6, 13, -5), (-6, 14, -4), (-6, 14, -3), (-6, 14, -2),
    # front, +X side
    (1, 15, -4), (2, 15, -4), (2, 14, -5), (3, 14, -5), (4, 13, -5), (5, 13, -5),
    # the drip: out under the rim, down the front into the -X eye's inner top corner
    (-5, 11, -8), (-5, 11, -9), (-5, 10, -9), (-5, 9, -10),
    # glint in the +X eye's inner top corner
    (4, 9, -10),
]


def build():
    m = Monster("SlimeMagma", rig="Hop", height=3.6)
    # red jelly ball, black rim at the shoulder, grey crust terraces; the top terrace is the knob's lower tier
    body(m, lambda y: RED_D if y == 0 else RED if y <= 11 else RIM if y == 12 else ROCK if y <= 14 else ROCK_L)
    # face: tall slit eyes at the edges of the face panel, a long flat mouth along its bottom
    for x in (4, 5):
        for y in range(5, 10):
            px(m, x, y, EYE)
    for x in range(0, 4):
        px(m, x, 4, EYE)
    for p in CRACKS:
        m.v[p] = (LAVA, "UpperTorso")
    # knob and flame (Head: they nod with the hop); the flame steps in and leans back toward -X
    t = TOP
    m.box(-2, t, -2, 1, t, 1, ROCK_L, "Head")
    m.box(-2, t + 1, -1, 0, t + 2, 1, LAVA, "Head")
    m.box(-2, t + 3, 0, -1, t + 4, 1, LAVA, "Head")
    m.box(-2, t + 5, 1, -2, t + 6, 1, LAVA, "Head")
    m.pivot("Head", 0, t, 0)
    m.neon = {LAVA}
    return m
