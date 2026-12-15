"""Shadow slime (sheet 2, row 0, col 1): the slime family body in deep purple with a lighter terraced dome and a
dark base ring. Dark eye frames with glowing green slits, a fanged mouth slot at the bottom of the face, two
small tan horns bending outward and a green ghost flame hooking back toward -X.

Neon (m.neon): GLOW (eye slits and flame)."""
from vox import Monster
from monsters._group_slime import TOP, body, px, sym

PURP, PURP_L, PURP_D = "#6442a8", "#7a58b8", "#33284e"
FRAME, GLOW, FANG = "#2a2134", "#98f8b0", "#ece2d2"
HORN = "#cbb98d"


def build():
    m = Monster("SlimeShadow", rig="Hop", height=3.6)
    # dark base ring under the face (the bottom discs), purple body, lighter dome
    body(m, lambda y: PURP_D if y <= 3 else PURP_L if y >= 12 else PURP)
    # eyes: dark 3 x 4 frames with a glowing 1 x 2 slit, all flush with the face
    for x in (3, 4, 5):
        for y in range(6, 10):
            px(m, x, y, FRAME)
    for y in range(7, 9):
        px(m, 4, y, GLOW)
    # mouth: a 6-wide slot along the bottom of the face, just under the eyes (it only meets their corners),
    # two fangs standing in its lower row
    for x in range(0, 3):
        px(m, x, 5, FRAME)
    px(m, 0, 4, FRAME)
    px(m, 2, 4, FRAME)
    px(m, 1, 4, FANG)
    # horns on the dome's shoulders: a 2 x 2 stub, its upper half stepping one voxel outward
    for s in (1, -1):
        xa, xb = (4, 5) if s > 0 else (sym(5), sym(4))
        xc, xd = (5, 6) if s > 0 else (sym(6), sym(5))
        m.box(xa, 15, -1, xb, 16, 0, HORN)
        m.box(xc, 17, -1, xd, 18, 0, HORN)
    # ghost flame (Head: it sways with the hop): a 3 x 3 base, then it narrows and hooks back toward -X
    t = TOP
    m.box(-2, t, -1, 0, t + 2, 1, GLOW, "Head")
    m.box(-2, t + 3, 0, -1, t + 4, 1, GLOW, "Head")
    m.box(-3, t + 5, 0, -2, t + 6, 1, GLOW, "Head")
    m.pivot("Head", 0, t, 0)
    m.neon = {GLOW}
    return m
