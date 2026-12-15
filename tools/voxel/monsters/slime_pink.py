"""Pink slime (sheet 1, row 0, col 2): the family body in candy pink with a lighter frosted dome, crowned with a
soft-serve swirl of three two-row tiers (dark / light / dark) and a little nub. Same face as the green slime,
without the blush (it would vanish on pink; the sheet has none)."""
from vox import Monster
from monsters._group_slime import TOP, body, cute_face, disc

BODY, LIGHT, BASE = "#e66e9c", "#f2a9c3", "#cf5d88"
SWIRL_D, SWIRL_L = "#e0628f", "#f4b2c9"
EYE, SHINE, MOUTH = "#241c2e", "#f5f0e0", "#6e293c"


def build():
    m = Monster("SlimePink", rig="Hop", height=3.6)
    # the dome's last layer is the lower row of the swirl's first tier
    body(m, lambda y: SWIRL_D if y == TOP - 1 else LIGHT if y >= 12 else (BASE if y == 0 else BODY))
    cute_face(m, EYE, SHINE, MOUTH, None)
    # soft-serve swirl (Head: it wobbles with the hop)
    t = TOP
    disc(m, t, (4, 4, 4, 3), SWIRL_D, "Head")          # dark tier, 8 wide
    for y in (t + 1, t + 2):
        disc(m, y, (3, 3, 2), SWIRL_L, "Head")          # light tier, 6 wide
    for y in (t + 3, t + 4):
        disc(m, y, (2, 1), SWIRL_D, "Head")             # dark tier, a 4-wide plus
    m.box(-1, t + 5, 0, -1, t + 5, 0, SWIRL_L, "Head")  # nub, a little to the back left as on the sheet
    m.pivot("Head", 0, t, 0)
    return m
