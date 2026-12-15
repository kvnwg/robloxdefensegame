from vox import Monster
from templates import biped

STEEL, STEEL_D, STEEL_L = "#9aa3b2", "#7b8494", "#b8c0cc"
DARK, BOOT = "#3a3f4a", "#4a4f5a"
BELT, GOLD, GLOW = "#6b4524", "#f2b632", "#5af07a"
PLUME, RED = "#d6402e", "#c0392b"
WOOD, BLADE = "#7a4e2c", "#a8b0bc"


def build():
    m = Monster("LivingArmor", rig="Walk", height=5.5, notes="Haunted suit of armour with a long axe (right arm), red plume, green glowing eyes")
    k = biped(m, torso_w=8, torso_h=6, torso_d=5, leg_h=5, leg_w=3, leg_d=4, leg_gap=1, arm_w=3, arm_d=4, arm_h=6,
              head_w=8, head_h=7, head_d=7, skin=STEEL, shirt=STEEL, pants=STEEL_D, boots=BOOT, hands=STEEL_D,
              head_c=STEEL, hip_h=1)
    ty0, ty1, hy, hf = k["torso_y0"], k["torso_y1"], k["head_y0"], k["head_front"]
    # belt with a green glow seam and gold buckle
    m.box(-4, k["leg_h"], -3, 4, k["leg_h"], 2, BELT, "LowerTorso")
    m.face(-4, k["leg_h"] + 1, 4, k["leg_h"] + 1, GLOW)
    m.face(-1, k["leg_h"], 0, k["leg_h"], GOLD)
    # chest plate seam
    m.face(0, ty0 + 1, 0, ty1 - 1, STEEL_D)
    # shoulder pauldrons (lighter, wider)
    ax = k["arm_x"]
    m.box(ax, ty1 - 1, -3, ax + 3, ty1 + 1, 2, STEEL_L, "RightUpperArm")
    m.box(-ax - 3, ty1 - 1, -3, -ax, ty1 + 1, 2, STEEL_L, "LeftUpperArm")
    m.box(ax, ty1 - 5, -2, ax + 2, ty1 - 5, 1, RED, "RightUpperArm")    # red gauntlet
    # helmet: darker crown, visor slit (T) with green eyes
    m.paint(-4, hy + 5, -9, 4, hy + 6, 9, STEEL_D)
    m.face(-3, hy + 3, 3, hy + 3, DARK)
    m.face(0, hy + 1, 0, hy + 2, DARK)
    m.face(-3, hy + 3, -2, hy + 3, GLOW); m.face(2, hy + 3, 3, hy + 3, GLOW)
    # red plume, curving back
    m.box(0, hy + 7, -2, 0, hy + 9, -1, PLUME, "Head")
    m.box(0, hy + 9, 0, 0, hy + 10, 2, PLUME, "Head")
    m.box(0, hy + 8, 3, 0, hy + 8, 3, PLUME, "Head")
    m.carve(-4, hy + 7, -9, -1, hy + 10, 9); m.carve(1, hy + 7, -9, 4, hy + 10, 9)
    m.box(-1, hy + 7, -2, 1, hy + 8, -1, PLUME, "Head")
    m.box(-1, hy + 9, 0, 1, hy + 10, 2, PLUME, "Head")
    # long axe in the left hand: pole from the ground to above the head, blade + spike at the top
    A = "LeftUpperArm"
    px, pz = -ax - 1, -4
    m.box(px, 0, pz, px, hy + 10, pz, WOOD, A)
    m.box(px, ty1 - 5, pz + 1, px, ty1 - 5, pz + 1, STEEL_D, A)                    # grip to the hand
    m.box(px, hy + 2, pz, px, hy + 2, pz, GOLD, A)                                  # collar
    m.box(px - 4, hy + 4, pz, px - 1, hy + 8, pz, BLADE, A)                         # blade
    m.box(px - 5, hy + 5, pz, px - 5, hy + 7, pz, STEEL_L, A)                       # edge
    m.box(px + 1, hy + 6, pz, px + 2, hy + 6, pz, BLADE, A)                         # back spike
    m.box(px, hy + 11, pz, px, hy + 12, pz, BLADE, A)                               # top spike
    m.neon = {"#5af07a"}  # glowing details (Roblox Neon)
    # built against the old mirrored preview: flip so the game matches the sheet (held items in the right hands)
    m.flip_x()
    return m
