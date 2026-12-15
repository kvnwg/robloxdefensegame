from vox import Monster
from templates import biped

SKIN, SKIN_D = "#e0a878", "#c48a5c"
HAIR, HAIR_D, TUNIC, TUNIC_D, TUNIC_L = "#7a4426", "#5a301a", "#3f7cc0", "#2f5f98", "#6a9ad8"
BELT, BUCKLE, STRAP, BOOT = "#e8d0a0", "#5a3a20", "#7a4426", "#5a3420"
WOOD, WOOD_D, SPIKE, EYE, TEETH = "#c08a4a", "#9a6a34", "#9aa4ae", "#2a1a12", "#ffffff"


def build():
    m = Monster("Giant", rig="Walk", height=16, boss=True)
    k = biped(m, torso_w=12, torso_h=10, torso_d=7, leg_h=8, leg_w=4, leg_d=5, leg_gap=2, arm_w=3, arm_d=4,
              arm_h=10, head_w=12, head_h=11, head_d=10, skin=SKIN, shirt=TUNIC, pants=SKIN, boots=BOOT,
              hands=SKIN, hip_h=2)
    ty0, ty1, hy0, hy1, hf = k["torso_y0"], k["torso_y1"], k["head_y0"], k["head_y1"], k["head_front"]
    ax = k["arm_x"]
    # boots, bare arms with wristbands and shoulder pads
    m.paint(-9, 0, -9, 9, 3, 9, BOOT)
    m.paint(ax, ty0 - 1, -9, ax + 2, ty1, 9, SKIN); m.paint(-ax - 2, ty0 - 1, -9, -ax, ty1, 9, SKIN)
    m.paint(ax, ty1 - 6, -9, ax + 2, ty1 - 5, 9, HAIR_D); m.paint(-ax - 2, ty1 - 6, -9, -ax, ty1 - 5, 9, HAIR_D)
    m.box(ax, ty1 - 1, -2, ax + 2, ty1, 1, STRAP, "RightUpperArm")
    # tunic skirt (LowerTorso) with a dotted hem, belt and buckle
    m.box(-7, k["leg_h"] - 2, -4, 7, k["leg_h"] + 1, 3, TUNIC, "LowerTorso")
    m.box(-7, k["leg_h"] - 2, -4, 7, k["leg_h"] - 2, 3, TUNIC_D, "LowerTorso")
    for x in range(-6, 7, 3):
        m.face(x, k["leg_h"] - 2, x, k["leg_h"] - 2, TUNIC_L)
    m.box(-7, ty0, -4, 7, ty0 + 1, 3, BELT, "UpperTorso")
    m.face(-1, ty0, 1, ty0 + 1, BUCKLE)
    # diagonal strap from the right shoulder to the left hip
    for i in range(9):
        x = 5 - i * 11 // 8
        m.face(x, ty1 - i, x + 1, ty1 - i, STRAP)
    # head: hair cap, heavy brows, small eyes, big nose, full beard with teeth
    m.box(-6, hy1 - 1, hf - 1, 6, hy1 + 1, -hf, HAIR, "Head")
    m.box(-6, hy1 - 3, -hf - 1, 6, hy1 - 2, -hf, HAIR, "Head")
    m.face(-4, hy0 + 6, -2, hy0 + 6, HAIR_D); m.face(2, hy0 + 6, 4, hy0 + 6, HAIR_D)
    m.face(-3, hy0 + 5, -3, hy0 + 5, EYE); m.face(3, hy0 + 5, 3, hy0 + 5, EYE)
    m.face(-4, hy0 + 5, -4, hy0 + 5, "#ffffff"); m.face(4, hy0 + 5, 4, hy0 + 5, "#ffffff")
    m.box(-1, hy0 + 3, hf - 2, 1, hy0 + 5, hf - 1, SKIN_D, "Head")
    m.face(-6, hy0, 6, hy0 + 3, HAIR)
    m.box(-4, hy0 - 2, hf - 1, 4, hy0 + 1, hf - 1, HAIR, "Head")
    m.face(-6, hy0 + 4, -5, hy0 + 6, HAIR)
    m.face(5, hy0 + 4, 6, hy0 + 6, HAIR)
    m.face(-2, hy0 + 1, 2, hy0 + 1, TEETH)
    m.face(-3, hy0 + 2, 3, hy0 + 2, HAIR_D)
    m.paint(-7, hy0, -hf + 2 - 20, 7, hy0 + 5, hf + 3, HAIR, only=SKIN)
    m.paint(-7, hy0, 0, 7, hy0 + 5, 9, SKIN, only=HAIR)
    # spiked wooden club in the left hand
    hx = -ax - 1
    m.box(hx, ty1 - 11, -4, hx, ty1 + 6, -3, WOOD, "LeftUpperArm")
    m.box(hx - 1, ty1 - 1, -5, hx + 1, ty1 + 9, -2, WOOD, "LeftUpperArm")
    m.box(hx - 1, ty1 + 2, -5, hx - 1, ty1 + 3, -5, WOOD_D, "LeftUpperArm")
    for (dx, dy, dz) in [(-2, 1, -4), (-2, 6, -3), (0, 4, -6), (0, 8, -6), (2, 2, -3), (-1, 10, -3)]:
        m.box(hx + dx, ty1 + dy, dz, hx + dx, ty1 + dy, dz, SPIKE, "LeftUpperArm")
    return m
