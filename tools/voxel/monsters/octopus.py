from vox import Monster
from monsters._group_S import stack

GOLD, GOLD_D, CAP = "#f4b93a", "#dca032", "#f2c983"      # head, body + tentacle roots, light cap
T_MID, T_TIP = "#e6ab36", "#f7c65a"                       # tentacles get lighter towards the curled tips
WHITE, EYE, MOUTH = "#fff8ee", "#231e2b", "#6e2a35"
RED, BLUSH = "#cf4a24", "#f08ca0"
H0 = 3   # head starts here (top of the body)
# body: squat base the tentacles grow from (rows, radius, superellipse n: a rounded square has flat faces for the roots)
BODY = [(0, 2, 7.8, 4.0)]
# tall dome head: rows from H0 and radii (superellipse n=HN)
HEAD = [(0, 10, 7.34), (11, 14, 6.96), (15, 15, 5.78), (16, 16, 4.83), (17, 17, 3.34), (18, 18, 1.6)]
HN = 2.4
CAP_FROM = 11
EYE_Y = 4      # eye rows (from H0): white, black, black, white
ROOT = 8       # tentacles start here (the body's flat faces are at 7)


def build():
    m = Monster("Octopus", rig="Walk", height=4.0,
                notes="Gold octopus: tall dome head with a light cap, 8 thick tentacles curling up at the tips. "
                      "Front four = arms, back four = legs, pivots where they leave the body.")
    # ---- body (LowerTorso) ----
    for (y0, y1, r, n) in BODY:
        stack(m, [(y0, y1, r)], GOLD_D, "LowerTorso", n=n)
    # ---- head (UpperTorso): tall dome, light cap on the top ----
    stack(m, [(H0 + a, H0 + b, r) for (a, b, r) in HEAD], lambda y: GOLD if y < H0 + CAP_FROM else CAP, "UpperTorso", n=HN)

    # ---- tentacles (right half, mirrored): thick root, a sideways bend, the tip curls up and back ----
    def tent(part, d, s, hook, b0=0):
        """d = direction out of the body, s = the side it bends to; boxes in (along, side, y) ranges."""
        R = ROOT
        boxes = [(R, R + 3, b0, b0 + 3, 0, 2), (R + 4, R + 6, b0 + 1, b0 + 3, 0, 1), (R + 7, R + 8, b0 + 2, b0 + 3, 1, 4)]
        if hook:
            boxes.append((R + 6, R + 6, b0 + 2, b0 + 3, 4, 5))
        for i, (a0, a1, b0, b1, y0, y1) in enumerate(boxes):
            xs = [d[0] * a + s[0] * b for a in (a0, a1) for b in (b0, b1)]
            zs = [d[1] * a + s[1] * b for a in (a0, a1) for b in (b0, b1)]
            m.box(min(xs), y0, min(zs), max(xs), y1, max(zs), (GOLD_D, T_MID, GOLD, T_TIP)[i], part)
    tent("RightUpperArm", (0, -1), (1, 0), True, 1)    # front, bends right (x >= 1: the left one is its mirror)
    tent("RightUpperArm", (1, 0), (0, -1), True, 0)    # right, bends forward
    tent("RightUpperLeg", (1, 0), (0, 1), True, 1)     # right, bends back
    tent("RightUpperLeg", (0, 1), (1, 0), False, 1)    # back, bends right
    m.mirror_x()

    # ---- face on the flattened front: goggle eyes (white / black bar / white), mouth, red dot, blush ----
    m.carve(-3, H0, -7, 3, H0 + 10, -7)
    e = H0 + EYE_Y
    for (x0, x1) in ((1, 4), (-4, -1)):
        m.box(x0, e, -7, x1, e, -7, WHITE, "UpperTorso")
        m.box(x0, e + 1, -7, x1, e + 2, -7, EYE, "UpperTorso")
        m.box(x0, e + 3, -7, x1, e + 3, -7, WHITE, "UpperTorso")
    m.box(-1, e - 2, -7, 1, e - 2, -7, MOUTH, "UpperTorso")
    m._set(2, H0 + 9, -7, RED, "UpperTorso")           # forehead dot (right)
    m.box(-5, e - 1, -6, -5, e, -6, BLUSH, "UpperTorso")  # blush beside the left eye
    # arm pivots behind both arm tentacles (the side one reaches back to z = 0), so the hit lifts them all
    m.pivot("RightUpperArm", 6, 1, -2)
    m.pivot("LeftUpperArm", -5, 1, -2)
    m.pivot("RightUpperLeg", 6, 1, 5)
    m.pivot("LeftUpperLeg", -5, 1, 5)
    m.pivot("LowerTorso", 0.5, 1.5, 0.5)
    m.pivot("UpperTorso", 0.5, H0, 0.5)
    return m
