"""Snow Yeti (Snow, monster variety act 2: Charge). Built on the cave bear's rig (a quadruped: front legs are the arms,
back legs the legs, same kit), but redrawn as a yeti, because a white cave bear only reads as a polar bear: a gorilla
stance with long knuckle-walking arms and big shoulders that rise behind a low head, a shaggy white coat, a blue-grey
face under a heavy white brow fringe, a big dark nose, a wide mouth with two fangs, sideburns and a chin beard, short
slate horns, and fur hanging off the elbows and the belly.

White fur vanishes on snow, so the hands, feet, face and horns are blue-grey and slate: the front of the silhouette
(face and fists) is its darkest part, and the coat is a shade greyer than the snow with a darker fringe.
"""
import kits
from vox import Monster
from monsters._group_goblinoid import rbox, mirror_pivots

kits.KITS.setdefault("cave_bear_yeti", dict(kits.KITS["cave_bear"]))

FUR, FUR_S, UNDER = "#dde6f2", "#adbcd6", "#8a9cbc"    # white coat, shaggy fringe / shade, under-fur
SKIN, SKIN_L, SKIN_D = "#7488ad", "#8fa2c4", "#55678c"  # blue-grey face, hands, feet; lighter muzzle; brow
DARK, EYE_W, PUPIL, FANG = "#1f2740", "#f4f8ff", "#141a2a", "#f4f8ff"
HORN, HORN_L, CLAW = "#56678a", "#9fb2d2", "#2e3a52"

HZ = -17          # front of the head (the face plate stands a voxel proud of it)


def body(m):
    """Everything but the head (the Yeti King reuses it)."""
    # ---- back legs: short and thick, blue-grey feet with dark claws ----
    m.box(3, 2, 4, 6, 6, 7, FUR, "RightUpperLeg")
    m.box(3, 0, 3, 6, 1, 7, SKIN, "RightUpperLeg")
    m.box(3, 0, 2, 3, 0, 2, CLAW, "RightUpperLeg"); m.box(5, 0, 2, 5, 0, 2, CLAW, "RightUpperLeg")
    m.box(7, 3, 5, 7, 5, 6, FUR_S, "RightUpperLeg")                     # fur on the haunch
    mirror_pivots(m, "RightUpperLeg", 5, 7, 5.5)
    # ---- long front arms hanging outside the shoulders, knuckles on the ground ----
    m.box(8, 9, -8, 11, 17, -4, FUR, "RightUpperArm")                   # upper arm
    m.box(8, 3, -8, 11, 8, -4, FUR_S, "RightUpperArm")                  # shaggy forearm
    m.box(12, 6, -7, 12, 10, -5, FUR_S, "RightUpperArm")                # elbow fur sticking out
    m.box(12, 5, -6, 12, 5, -6, FUR_S, "RightUpperArm")
    m.box(9, 6, -3, 10, 9, -3, FUR_S, "RightUpperArm")                  # and behind the elbow
    m.box(7, 0, -9, 11, 2, -4, SKIN, "RightUpperArm")                   # big fist
    for x in (7, 9, 11):
        m.box(x, 0, -10, x, 1, -10, CLAW, "RightUpperArm")              # knuckle claws
    mirror_pivots(m, "RightUpperArm", 10, 18, -6)
    m.mirror_x(parts={"RightUpperLeg", "RightUpperArm"})
    # ---- rump (LowerTorso): rounded, lower than the shoulders ----
    rbox(m, -6, 5, 1, 6, 15, 9, FUR, "LowerTorso")
    m.box(-5, 4, 2, 5, 4, 8, FUR_S, "LowerTorso")                       # fur under the rump
    m.pivot("LowerTorso", 0.5, 10, 5)
    # ---- shoulders (UpperTorso): a big rounded mass rising behind the head ----
    rbox(m, -7, 6, -10, 7, 21, 0, FUR, "UpperTorso")
    rbox(m, -5, 22, -8, 5, 23, -1, FUR, "UpperTorso")                   # hump
    m.box(-4, 6, -11, 4, 10, -11, UNDER, "UpperTorso")                  # under-fur on the chest
    m.pivot("UpperTorso", 0.5, 9, 0.5)
    # shaggy fringe hanging under the chest and the belly, ragged
    for (x0, x1, y, z0, z1) in ((-6, 6, 5, -9, -1), (-5, -3, 4, -8, -3), (-1, 1, 4, -9, -4), (3, 5, 4, -7, -2)):
        m.box(x0, y, z0, x1, y, z1, FUR_S, "UpperTorso")
    # mane: white tufts standing up along the hump
    for (x0, x1, z0, z1, h) in ((-1, 1, -7, -5, 2), (-4, -3, -6, -4, 1), (3, 4, -5, -3, 1), (-1, 1, -3, -2, 1)):
        m.box(x0, 24, z0, x1, 23 + h, z1, FUR, "UpperTorso")
    # side fur: a ragged ruff where the shoulders meet the arms
    for s in (1, -1):
        m.box(7 * s, 11, -11, 7 * s, 19, -10, FUR_S, "UpperTorso")
    # a short white tail tuft
    m.box(-1, 11, 10, 1, 13, 11, FUR, "Tail")
    m.pivot("Tail", 0.5, 12, 10)
    return m


def head(m, *, horns=True):
    """The head in front of the shoulders: a blue-grey face plate framed by white fur, angry eyes under a dark brow,
    a big dark nose, a muzzle with a wide mouth and two fangs, sideburns and a beard."""
    rbox(m, -5, 11, HZ, 5, 22, -10, FUR, "Head")
    m.pivot("Head", 0.5, 14, -10)
    f = HZ - 1
    m.box(-4, 12, f, 4, 20, f, SKIN, "Head")                            # face plate
    m.box(-4, 19, f - 1, -1, 19, f - 1, SKIN_D, "Head")                 # brow bars, a voxel proud
    m.box(1, 19, f - 1, 4, 19, f - 1, SKIN_D, "Head")
    for s in (1, -1):                                                   # white eyes, dark pupils toward the middle
        m.box(1 * s, 17, f, 3 * s, 18, f, EYE_W, "Head")
        m.box(1 * s, 17, f, 2 * s, 17, f, PUPIL, "Head")
    m.box(-3, 12, f - 1, 3, 14, f - 1, SKIN_L, "Head")                  # muzzle
    m.box(-1, 15, f - 1, 1, 16, f - 1, DARK, "Head")                    # big dark nose
    m.box(-2, 13, f - 2, 2, 13, f - 2, DARK, "Head")                    # mouth line, a step proud
    for s in (1, -1):
        m.box(2 * s, 12, f - 2, 2 * s, 12, f - 2, FANG, "Head")         # fangs over the lip
    # white fur frame: a fringe over the brow, sideburns either side, a beard under the chin
    m.box(-5, 21, f - 1, 5, 22, f, FUR, "Head")
    m.box(-5, 20, f - 1, -5, 20, f - 1, FUR, "Head"); m.box(5, 20, f - 1, 5, 20, f - 1, FUR, "Head")
    for s in (1, -1):
        m.box(5 * s, 11, f - 1, 6 * s, 18, f, FUR_S, "Head")
        m.box(6 * s, 10, f, 6 * s, 10, f + 1, FUR_S, "Head")
    m.box(-3, 9, f - 1, 3, 10, f + 2, FUR_S, "Head")
    m.box(-1, 8, f - 1, 1, 8, f, FUR_S, "Head")
    if horns:
        # short slate horns out of the head's top corners, curving up, pale tips
        for s in (1, -1):
            m.box(5 * s, 21, -15, 6 * s, 22, -14, HORN, "Head")
            m.box(7 * s, 22, -15, 8 * s, 24, -14, HORN, "Head")
            m.box(8 * s, 25, -16, 8 * s, 26, -15, HORN_L, "Head")
    return m


def build():
    m = Monster("CaveBearYeti", rig="Walk", height=7.0,
                notes="Snow Yeti: a shaggy white yeti on the cave bear's rig (Charge). Front legs are the arms.")
    body(m)
    head(m)
    return m
