"""Cinder Slime (Volcano, the bomber, docs/design-review/monster-variety/PLAN.md): a living bomb. The slime
family body (monsters/_group_slime.py) as a ball of coal, coal black with a lighter top. Glowing ember cracks split
it from a brass fuse cap down the dome and the sides, and a lit fuse with a big spark stands on top. A face of fire
shows through the crust: angry eyes and a jagged grin with coal teeth, white-hot.

Same hop and jelly wobble as the magma slime (the cap and the fuse are the Head, so the lit fuse sways). The spark
is the model's highest point, over the body's centre, as on the Goblin Sapper's bomb (for the Explode power's fuse
effects): its hot core is voxels (0, 23..24, 1) and its top arm (0, 25, 1), a voxel and a half behind the
body's centre (0.24 stud at Size 1).

Neon (m.neon): EMBER (cracks, the spark's arms), HOT (eyes, grin, the fuse's burning end, the spark's core).

Part budget: the cracks follow the body's axes (left, right, back, front) where they split the fewest boxes; the
eyes stand one voxel proud like the family's eyes, so they don't split the face panel."""
import math

import kits
from vox import Monster
from monsters._group_slime import TOP, body, px

# The bomber hops like the magma slime; 4.2 studs at Size 1 so that at its Size 0.9 the ball is as big as the Ember
# Hurler's (the fuse adds a third on top).
kits.KITS.setdefault("slime_cinder", dict(kits.KITS["slime_magma"], Height=4.2))

COAL_D, COAL, COAL_M, COAL_L = "#221c1e", "#363033", "#463e42", "#5a5055"
BRASS, BRASS_D = "#c8963a", "#9a6e2a"
CORD = "#d8c8a0"
EMBER, HOT = "#ff6a1e", "#ffd36a"

# cracks: (angle in degrees: 0 = +X, 90 = the back (+Z), -90 = the front), lowest layer, (layer, turn) of the jog,
# last layer of the part over the dome (below it only the outermost voxel of a layer glows: the side)
CRACKS = [
    (0, 5, (12, 10), 11),        # right side
    (180, 5, (12, -10), 11),     # left side
    (90, 4, (12, 12), 11),       # the back
    (-90, 12, (13, 12), 12),     # the front of the dome, stopping above the face
]


def layer_colour(y):
    # the two R10 layers (10, 11) keep one colour so they merge into one stack of boxes
    return COAL_D if y == 0 else COAL if y <= 11 else COAL_M if y <= 13 else COAL_L


def ray(m, y, a):
    """Voxels of layer y on the line from the body's centre out along angle a (degrees), centre first."""
    t = math.radians(a)
    hit = []
    for i in range(0, 40):
        r = i * 0.33
        k = (math.floor(r * math.cos(t)), y, math.floor(r * math.sin(t)))
        if k in m.v and k not in hit:
            hit.append(k)
    return hit


def crack(m, a, bottom, jog, dome_to, top=15):
    """A crack from the top layer down: over the dome every voxel on its line that you see from above (nothing on
    it) and the outermost one; from dome_to down only the outermost one (the side). It turns by jog[1] degrees from
    layer jog[0] down."""
    ang = a
    for y in range(top, bottom - 1, -1):
        if y == jog[0]:
            ang = a + jog[1]
        hit = ray(m, y, ang)
        if not hit:
            continue
        for k in (hit if y >= dome_to else hit[-1:]):
            if y < dome_to or (k[0], y + 1, k[2]) not in m.v or k == hit[-1]:
                m.v[k] = (EMBER, m.v[k][1])
    return m


def build():
    m = Monster("SlimeCinder", rig="Hop", height=4.2)
    body(m, layer_colour)
    # face of fire: angry eyes (the inner top corner cut), standing one voxel proud like the family's eyes; a gap of
    # coal; a jagged grin flush in the face with three coal teeth on each side of the middle
    for (x, y) in ((3, 8), (4, 8), (4, 9), (5, 8), (5, 9)):
        px(m, x, y, HOT, out=1)
    for x in range(0, 4):
        px(m, x, 4, HOT)
    for x in (0, 2, 4):
        px(m, x, 5, HOT)
    for a, bottom, jog, dome_to in CRACKS:
        crack(m, a, bottom, jog, dome_to)
    # brass fuse cap, the fuse cord bending back, its burning end, the spark (a star with a hot core). Head: wobbles
    t = TOP
    m.box(-2, t, -2, 1, t, 1, BRASS_D, "Head")
    m.box(-1, t + 1, -1, 0, t + 1, 0, BRASS, "Head")
    m.box(0, t + 2, 0, 0, t + 4, 0, CORD, "Head")
    m.box(0, t + 5, 1, 0, t + 5, 1, CORD, "Head")
    m.box(0, t + 6, 1, 0, t + 6, 1, HOT, "Head")
    cy, cz = t + 7, 1
    m.box(-2, cy, cz, 2, cy, cz, EMBER, "Head")
    m.box(0, cy - 1, cz, 0, cy + 2, cz, EMBER, "Head")
    m.box(0, cy, cz - 2, 0, cy, cz + 2, EMBER, "Head")
    m.box(0, cy, cz, 0, cy + 1, cz, HOT, "Head")
    m.pivot("Head", 0, t, 0)
    m.neon = {EMBER, HOT}
    return m
