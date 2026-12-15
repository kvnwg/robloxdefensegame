from vox import Monster
from monsters._group_S import stack

GOLD, GOLD_D, CAP = "#f4b93a", "#dca032", "#f2c983"      # head, body + tentacle roots, light cap
T_MID, T_TIP = "#e6ab36", "#f7c65a"                       # tentacles get lighter towards the curled tips
WHITE, EYE, MOUTH = "#fff8ee", "#231e2b", "#6e2a35"
RED, BLUSH = "#cf4a24", "#f08ca0"
H0 = 3   # head starts here (top of the body)
# body: squat base the tentacles grow from (rows, radius, superellipse n: a rounded square has flat faces for the roots)
BODY = [(0, 2, 7.8, 4.0)]
# egg-shaped head as on the sheet: a narrower neck, widest at the eyes, a round dome with a light cap.
# Radii stay off whole numbers: a whole radius leaves a one-voxel ridge down each side.
HEAD = [(0, 0, 6.2), (1, 2, 7.0), (3, 9, 7.7), (10, 11, 7.3), (12, 13, 6.4), (14, 15, 4.8), (16, 16, 2.6)]
HN = 3.0       # rounded enough to read as an egg; the front stays flat across the face
CAP_FROM = 12  # on a layer boundary (a cap split inside a layer costs extra parts)
EYE_Y = 3      # eye rows from H0 (bottom white rim)
ROOT = 8       # tentacles start here (the body's flat faces are at 7)


def build():
    m = Monster("Octopus", rig="Walk", height=4.0,
                notes="Gold octopus: egg-shaped head with a light cap, big goggle eyes wrapping round either side of "
                      "a nose ridge, 8 long tentacles that arch, wave and curl up at the tips. Front four = arms, back "
                      "four = legs, pivots where they leave the body.")
    # ---- body (LowerTorso) ----
    for (y0, y1, r, n) in BODY:
        stack(m, [(y0, y1, r)], GOLD_D, "LowerTorso", n=n)
    # ---- head (UpperTorso): egg, light cap on the dome ----
    stack(m, [(H0 + a, H0 + b, r) for (a, b, r) in HEAD], lambda y: GOLD if y < H0 + CAP_FROM else CAP, "UpperTorso", n=HN)

    # ---- tentacles (right half, mirrored): a thick root, an arch, a wave sideways, the tip curls up and back ----
    def tent(part, d, s, hook, b0=0):
        """d = direction out of the body, s = the side it waves to; boxes in (along, side, y) ranges."""
        R = ROOT
        boxes = [(R, R + 3, b0, b0 + 3, 0, 2, GOLD_D),           # root
                 (R + 4, R + 6, b0 + 1, b0 + 3, 1, 2, T_MID),      # arches up
                 (R + 7, R + 9, b0 + 2, b0 + 4, 0, 1, GOLD),       # back down, waving out
                 (R + 10, R + 11, b0 + 3, b0 + 4, 1, 4, T_TIP)]   # the tip rises
        if hook:
            boxes.append((R + 9, R + 9, b0 + 3, b0 + 4, 4, 5, T_TIP))  # and curls back over
        for (a0, a1, c0, c1, y0, y1, col) in boxes:
            xs = [d[0] * a + s[0] * b for a in (a0, a1) for b in (c0, c1)]
            zs = [d[1] * a + s[1] * b for a in (a0, a1) for b in (c0, c1)]
            m.box(min(xs), y0, min(zs), max(xs), y1, max(zs), col, part)
    tent("RightUpperArm", (0, -1), (1, 0), True, 1)    # front, waves right (x >= 1: the left one is its mirror)
    tent("RightUpperArm", (1, 0), (0, -1), True, 0)    # right, waves forward
    tent("RightUpperLeg", (1, 0), (0, 1), True, 1)     # right, waves back
    tent("RightUpperLeg", (0, 1), (1, 0), False, 1)    # back, waves right
    m.mirror_x()

    # ---- face, painted onto the front of the head (no extra shape, so no extra parts): big goggle eyes that
    # wrap round the curve (white rims, black pupils looking in), a nose ridge between them, mouth, brow dot, blush
    def front(x, y):
        zs = [z for z in range(-12, 1) if m.v.get((x, y, z), (0, ""))[1] == "UpperTorso"]
        return min(zs) if zs else None

    def paint(x0, x1, y0, y1, c):
        for x in range(min(x0, x1), max(x0, x1) + 1):
            for y in range(y0, y1 + 1):
                z = front(x, y)
                if z is not None:
                    m._set(x, y, z, c, "UpperTorso")
    e = H0 + EYE_Y
    for sx in (1, -1):
        paint(sx * 2, sx * 5, e, e, WHITE)               # bottom rim
        paint(sx * 2, sx * 4, e + 1, e + 2, EYE)         # pupil, looking in
        paint(sx * 5, sx * 5, e + 1, e + 3, WHITE)       # outer rim
        paint(sx * 2, sx * 4, e + 3, e + 3, WHITE)       # top rim
        paint(sx * 3, sx * 5, e + 4, e + 4, WHITE)       # lid, higher outside
    z0 = front(0, e)
    m.box(-1, e - 1, z0 - 1, 1, e + 5, z0 - 1, GOLD, "UpperTorso")   # nose ridge, one voxel proud
    paint(-1, 1, e - 2, e - 2, MOUTH)
    paint(3, 3, e + 7, e + 7, RED)                       # brow dot (right)
    paint(-5, -4, e - 2, e - 1, BLUSH)                   # blush (left cheek)
    # arm pivots behind both arm tentacles (the side one reaches back to z = 0, its back face is at 1), so the hit
    # lifts them all and nothing swings down into the ground
    m.pivot("RightUpperArm", 6, 1, 1)
    m.pivot("LeftUpperArm", -5, 1, 1)
    m.pivot("RightUpperLeg", 6, 1, 5)
    m.pivot("LeftUpperLeg", -5, 1, 5)
    m.pivot("LowerTorso", 0.5, 1.5, 0.5)
    m.pivot("UpperTorso", 0.5, H0, 0.5)
    return m
