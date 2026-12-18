"""Goblin Sapper (Grasslands, act 2: the bomber, docs/design-review/monster-variety/PLAN.md): a goblin running with
a big black round bomb held up over its head in both hands, the fuse lit. Same family as goblin.py (head, ears and
greens from _group_goblinoid), dressed for the job: a mustard work vest with rolled sleeves, a leather bandolier with
a spare little bomb on the hip, brass goggles pushed up on the forehead, dark work trousers.

Rig: the raised arms and the bomb belong to the UpperTorso, so the hands never come apart from the bomb as it runs
(arm joints would swing the two hands apart). On a hit the body bends at the waist (BIPED) and brings the bomb down
in front of it, a bash. The fuse spark is the model's highest point, centred over the bomb (for the Explode
power's fuse effects)."""
import kits
from vox import Monster
from monsters._group_B import oct_slab
from monsters._group_goblinoid import GOB_SKIN_D, GOB_ARM, goblin_head, goblin_ear, mirror_pivots

PANTS = "#4f4a5e"                        # dark slate work trousers (the raider wears brown)
VEST, VEST_D = "#e0a232", "#b47a1e"      # mustard work vest, darker hem
STRAP, BUCKLE = "#5a3a22", "#f0c24a"
BRASS, LENS = "#c8963a", "#8fe4ff"
BOMB, BOMB_L, SHINE = "#2b2833", "#45414f", "#9a96ae"
CORD, SPARK, SPARK_O = "#e6d6b0", "#ffe14a", "#ff7a2a"

GOBLIN_STUDS_PER_VOX = 4.5 / 26          # goblin.py: 26 voxels tall = 4.5 studs, so the sapper's goblin matches it
BOMB_Y, BOMB_R, BOMB_Z = 31, 6, -1       # bomb centre row, radius, centre depth


def bomb(m, part="UpperTorso"):
    """Round iron bomb from octagon slabs (cheap sphere), a lighter top, a shine on the lit front, brass fuse cap,
    a short cord bending forward and a big lit spark. Returns the top row."""
    for dy in range(-BOMB_R, BOMB_R + 1):
        r = max(2, int(((BOMB_R + 0.5) ** 2 - dy * dy) ** 0.5))
        c = BOMB_L if dy >= BOMB_R - 1 else BOMB
        oct_slab(m, BOMB_Y + dy, BOMB_Y + dy, r, r, max(1, round(r * 0.42)), c, part, cz=BOMB_Z)
    m.face(2, BOMB_Y + 2, 3, BOMB_Y + 3, SHINE)                          # shine, upper front on the +X (lit) side
    top = BOMB_Y + BOMB_R + 1
    oct_slab(m, top, top, 1, 1, 0, BRASS, part, cz=BOMB_Z)               # fuse cap
    m.box(0, top + 1, BOMB_Z, 0, top + 2, BOMB_Z, CORD, part)            # fuse cord, bending forward
    # the lit spark: a 3D star, yellow heart and flame tongue, orange rays
    s, zc = top + 4, BOMB_Z - 1
    m.box(0, s - 1, zc, 0, s + 2, zc, SPARK, part)
    m.box(-1, s, zc, 1, s, zc, SPARK_O, part)
    m.box(0, s, zc - 1, 0, s, zc + 1, SPARK_O, part)
    m.box(0, s, zc, 0, s, zc, SPARK, part)
    return s + 2


def build():
    m = Monster("GoblinSapper", rig="Walk", height=4.5)
    # ---- legs: dark work trousers, bare green feet (goblin.py) ----
    m.box(1, 1, -1, 3, 3, 1, PANTS, "RightUpperLeg")
    m.box(1, 0, -2, 3, 0, 1, GOB_SKIN_D, "RightUpperLeg")
    mirror_pivots(m, "RightUpperLeg", 2.5, 4, 0.5)
    # ---- hips: trousers top under a leather belt with a brass buckle ----
    m.box(-5, 4, -3, 5, 4, 2, PANTS, "LowerTorso")
    m.box(-5, 5, -3, 5, 5, 2, STRAP, "LowerTorso")
    m.box(-1, 5, -4, 1, 5, -4, BUCKLE, "LowerTorso")
    m.pivot("LowerTorso", 0.5, 5, 0.5)
    # ---- chest: mustard work vest with a darker hem, shoulders under the head ----
    m.box(-4, 6, -2, 4, 10, 2, VEST, "UpperTorso")
    m.box(-6, 10, -1, 6, 10, 1, VEST, "UpperTorso")
    m.box(-4, 6, -2, 4, 6, 2, VEST_D, "UpperTorso")
    m.pivot("UpperTorso", 0.5, 6, 0.5)
    # ---- arms raised beside the head (in front of the ears): rolled mustard sleeve, green forearm, hands on the
    # bomb's flanks ----
    m.box(6, 9, -4, 9, 12, -1, VEST, "UpperTorso")                       # shoulder and rolled sleeve
    m.box(7, 13, -4, 9, 28, -2, GOB_ARM, "UpperTorso")                   # forearm
    m.box(7, 29, -5, 9, 33, -1, GOB_SKIN_D, "UpperTorso")                # hand gripping the bomb
    # ---- head, ears (goblin.py) ----
    goblin_head(m, 11)
    goblin_ear(m, 7, 16, -1)
    m.mirror_x(parts={"RightUpperLeg", "RightEar"})
    m.mirror_x(parts={"UpperTorso"})
    # brass goggles pushed up on the forehead, one voxel proud: two rims joined by a bridge, glass lenses
    m.box(-5, 19, -7, 5, 20, -7, BRASS, "Head")
    m.box(-4, 19, -8, -2, 20, -8, LENS, "Head")
    m.box(2, 19, -8, 4, 20, -8, LENS, "Head")
    # ---- bandolier from the right shoulder to the left hip (proud steps) with a spare little bomb on the hip ----
    for (x0, x1, y) in ((2, 4, 9), (-1, 1, 8), (-4, -2, 7)):
        m.box(x0, y, -3, x1, y + 1, -3, STRAP, "UpperTorso")
    m.box(-5, 4, -5, -3, 6, -3, BOMB, "LowerTorso")
    m.box(-4, 7, -4, -4, 7, -4, BRASS, "LowerTorso")
    # ---- the bomb overhead ----
    top = bomb(m)
    m.height = round((top + 1) * GOBLIN_STUDS_PER_VOX, 2)
    m.neon = {SPARK, SPARK_O}
    return m


# kit: a biped with no arm joints (the arms hold the bomb rigidly); the waist bend swings the bomb down on a hit
kits.KITS.setdefault("goblin_sapper", dict(kits.BIPED))
