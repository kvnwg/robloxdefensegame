from vox import Monster
from templates import biped

ARMOR, ARMOR_D, PAUL, RIDGE = "#4b4f5e", "#3c3f4c", "#6e7586", "#7a8192"
HORN, HORN_D = "#dccca2", "#b9a77e"
TABARD, TABARD_D, TRIM = "#7b4fc4", "#5f3aa0", "#c98a2e"
GLOW, BLADE, GRIP, BOOT, CAPE, BLACK = "#7cf0a8", "#2c2840", "#6a4426", "#2a2633", "#3c2c66", "#15131c"


def build():
    m = Monster("DreadKnight", rig="Walk", height=15, boss=True,
                notes="Neon: eyes, belt line, blade core, pommel (#7cf0a8)")
    k = biped(m, torso_w=12, torso_h=10, torso_d=7, leg_h=6, leg_w=4, leg_d=5, leg_gap=1, arm_w=3, arm_d=5, arm_h=9,
              head_w=10, head_h=10, head_d=9, skin=ARMOR, shirt=ARMOR, pants=ARMOR, boots=BOOT, hands=ARMOR_D,
              head_c=ARMOR, hip_h=2)
    ty0, ty1, hy, hf, tf = k["torso_y0"], k["torso_y1"], k["head_y0"], k["head_front"], k["torso_front"]
    hy1 = k["head_y1"]
    # leg knee plates
    m.paint(-9, 3, -9, 9, 3, 9, ARMOR_D)
    # chest band (darker lower torso) + glowing belt line all round
    m.paint(-6, ty0, -9, 6, ty0 + 3, 9, ARMOR_D)
    m.paint(-6, ty0 + 3, -9, 6, ty0 + 3, 9, GLOW)
    # tabard down the front with gold trim, flap over the hips/legs
    m.box(-3, ty0 - 2, tf - 1, 3, ty1 - 1, tf - 1, TRIM, "UpperTorso")
    m.box(-2, ty0 - 2, tf - 1, 2, ty1 - 2, tf - 1, TABARD, "UpperTorso")
    m.box(-3, 1, tf - 1, 3, ty0 - 3, tf - 1, TRIM, "LowerTorso")
    m.box(-2, 2, tf - 1, 2, ty0 - 3, tf - 1, TABARD, "LowerTorso")
    m.box(-6, ty0 + 4, tf - 1, 6, ty0 + 4, tf - 1, PAUL, "UpperTorso")    # steel belt over the tabard
    m.box(-6, ty0 + 3, tf - 1, 6, ty0 + 3, tf - 1, GLOW, "UpperTorso")
    # cape behind
    m.box(-6, 2, 4, 6, ty1, 4, CAPE, "UpperTorso")
    m.box(-5, 1, 4, 5, 1, 4, TABARD_D, "UpperTorso")
    # pauldrons + bone spikes
    m.box(6, ty1 - 3, -3, 11, ty1 + 1, 3, PAUL, "RightUpperArm")
    m.box(6, ty1 - 3, -3, 11, ty1 - 3, 3, ARMOR_D, "RightUpperArm")
    m.box(7, ty1 + 2, -1, 7, ty1 + 4, -1, HORN, "RightUpperArm")
    m.box(10, ty1 + 2, 0, 10, ty1 + 3, 0, HORN, "RightUpperArm")
    m.box(7, ty1 + 4, -2, 7, ty1 + 4, -2, HORN_D, "RightUpperArm")
    m.box(7, ty1 - 7, -3, 9, ty1 - 6, 2, TRIM, "RightUpperArm")        # gold bracer
    # helmet: top ridge, visor T, glowing eyes
    m.box(-1, hy1 + 1, -4, 1, hy1 + 1, 4, RIDGE, "Head")
    m.box(-5, hy1, hf, 5, hy1, hf + 8, RIDGE, "Head")
    m.paint(-5, hy1, -9, 5, hy1, 9, ARMOR_D)
    m.paint(-1, hy1 + 1, -9, 1, hy1 + 1, 9, RIDGE)
    m.face(-4, hy + 5, 4, hy + 6, BLACK)
    m.face(-3, hy + 5, -2, hy + 5, GLOW); m.face(2, hy + 5, 3, hy + 5, GLOW)
    m.face(0, hy + 2, 0, hy + 4, BLACK)
    m.face(-5, hy, 5, hy, ARMOR_D)
    # horns: out from helmet sides, then up, tips curling forward
    for (x0, y0, x1, y1, z0, z1, c) in [(6, hy + 5, 7, hy + 7, -1, 0, HORN_D), (7, hy + 8, 8, hy + 10, -1, 0, HORN),
                                        (8, hy + 11, 9, hy + 13, -1, 0, HORN), (8, hy + 14, 9, hy + 15, -2, -1, HORN),
                                        (8, hy + 16, 8, hy + 16, -3, -2, HORN_D)]:
        m.box(x0, y0, z0, x1, y1, z1, c, "Head")
    m.mirror_x(parts={"Head", "RightUpperArm"})
    # sword in the right hand (+X), blade up
    hand = ty1 - 9 + 1
    sx, sz0, sz1 = 8, -5, -4
    m.box(7, hand, -4, 9, hand + 1, -3, ARMOR_D, "RightUpperArm")         # fist forward
    m.box(sx, hand - 2, sz0, sx, hand + 1, sz1, GRIP, "RightUpperArm")
    m.box(sx, hand - 3, sz0, sx, hand - 3, sz1, GLOW, "RightUpperArm")
    m.box(sx - 3, hand + 2, sz0, sx + 3, hand + 2, sz1, TRIM, "RightUpperArm")
    m.box(sx - 1, hand + 3, sz0, sx + 1, hand + 24, sz1, BLADE, "RightUpperArm")
    m.box(sx, hand + 4, sz0, sx, hand + 23, sz0, GLOW, "RightUpperArm")
    m.box(sx, hand + 25, sz0, sx, hand + 26, sz1, BLADE, "RightUpperArm")
    m.neon = {"#7cf0a8"}  # glowing details (Roblox Neon)
    return m
