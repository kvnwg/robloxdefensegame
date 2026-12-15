"""Green slime (sheet 1, row 0, col 0): a squat round apple with a flat bottom, lighter green on the domed top, a
two-leaf sprout on a short stem, big glossy eyes, a tiny smile and pink cheeks. Base body and face layout are
shared with the rest of the slime family (monsters/_group_slime.py)."""
from vox import Monster
from monsters._group_slime import TOP, body, cute_face

BODY, LIGHT, BASE = "#72c454", "#a6de7e", "#58a83e"
STEM, LEAF, LEAF_L = "#478136", "#6aa948", "#97cf63"
EYE, SHINE, MOUTH, CHEEK = "#241c2e", "#f5f0e0", "#6e293c", "#f0a0b8"


def build():
    m = Monster("SlimeGreen", rig="Hop", height=3.5)
    body(m, lambda y: LIGHT if y >= 12 else (BASE if y == 0 else BODY))
    cute_face(m, EYE, SHINE, MOUTH, CHEEK)
    # sprout (Head: it nods with the hop): a 2x2 stem, one leaf to each side with a lighter tip curling up.
    # The leaves are offset front / back so both stand clear of the stem from the sheet's three-quarter view.
    t = TOP
    m.box(-1, t, -1, 0, t + 2, 0, STEM, "Head")
    m.box(1, t + 2, -2, 4, t + 3, -1, LEAF, "Head")        # +X leaf, toward the front
    m.box(3, t + 4, -2, 4, t + 4, -1, LEAF_L, "Head")
    m.box(-4, t + 2, 0, -2, t + 3, 1, LEAF, "Head")        # -X leaf, toward the back
    m.box(-4, t + 4, 0, -3, t + 4, 1, LEAF_L, "Head")
    m.pivot("Head", 0, t, 0)
    return m
