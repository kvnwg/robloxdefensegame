from vox import Monster
from templates import biped

FUR, FUR_D, FUR_DD = "#8a5530", "#6c3f22", "#553019"
SNOUT, NOSTRIL, RING = "#eab68c", "#2a1a1a", "#f2c230"
HORN, HORN_D = "#f0ead6", "#cfc6a8"
EYE, STEEL, STEEL_D, STEEL_L = "#d8402e", "#8494aa", "#6a7a90", "#b4c4d8"
KILT, HOOF, WOOD = "#c8443a", "#2c2236", "#6b4524"


def build():
    m = Monster("Minotaur", rig="Walk", height=13, boss=True, notes="Neon: eyes (#d8402e) optional")
    k = biped(m, torso_w=16, torso_h=11, torso_d=9, leg_h=8, leg_w=5, leg_d=6, leg_gap=1, arm_w=4, arm_d=6, arm_h=12,
              head_w=14, head_h=11, head_d=10, skin=FUR, shirt=FUR, pants=FUR, boots=HOOF, hands=FUR_D,
              head_c=FUR, hip_h=2)
    ty0, ty1, hy, hy1, hf, tf = k["torso_y0"], k["torso_y1"], k["head_y0"], k["head_y1"], k["head_front"], k["torso_front"]
    lh = k["leg_h"]
    # darker back/flanks for depth
    m.paint(-9, ty0, 3, 9, ty1, 9, FUR_D)
    # bracers on the arms
    m.paint(9, ty1 - 7, -9, 12, ty1 - 6, 9, STEEL)
    # belt + buckle, kilt of red cloth with steel plates
    m.paint(-8, ty0, -9, 8, ty0 + 1, 9, FUR_DD)
    m.box(-9, lh - 3, tf - 1, 9, lh + 1, 5, KILT, "LowerTorso")
    for x in range(-9, 10):
        if x % 3 != 0:
            m.paint(x, lh - 3, -9, x, lh, 9, STEEL)
    m.paint(-9, lh - 3, -9, 9, lh - 3, 9, STEEL_D, only=STEEL)
    m.box(-2, ty0, tf - 1, 2, ty0 + 2, tf - 1, RING, "UpperTorso")
    # diagonal leather strap over the chest (right shoulder -> left hip)
    for i in range(0, 15):
        x = 7 - i
        y = ty1 - 1 - (i * 8) // 14
        m.box(x, y - 1, tf - 1, x, y, tf - 1, FUR_DD, "UpperTorso")
    # head: forehead block, snout, nostrils, nose ring, red eyes + brows
    m.box(-3, hy1 + 1, -3, 3, hy1 + 2, 1, FUR_DD, "Head")
    m.box(-4, hy, hf - 2, 4, hy + 5, hf - 1, SNOUT, "Head")
    m.box(-3, hy + 6, hf - 1, 3, hy + 6, hf - 1, SNOUT, "Head")
    m.face(-3, hy + 3, -2, hy + 4, NOSTRIL); m.face(2, hy + 3, 3, hy + 4, NOSTRIL)
    m.box(-3, hy - 1, hf - 3, 3, hy - 1, hf - 2, RING, "Head")
    m.box(-3, hy, hf - 3, -3, hy + 1, hf - 3, RING, "Head"); m.box(3, hy, hf - 3, 3, hy + 1, hf - 3, RING, "Head")
    m.face(-6, hy + 7, -5, hy + 7, EYE); m.face(5, hy + 7, 6, hy + 7, EYE)
    m.face(-7, hy + 8, -4, hy + 8, FUR_DD); m.face(4, hy + 8, 7, hy + 8, FUR_DD)
    m.paint(-7, hy, -9, 7, hy + 1, 9, FUR_D, only=FUR)
    # horns: out from the top sides, then up, tips curling in
    for (x0, y0, x1, y1, z0, z1, c) in [(8, hy + 6, 9, hy + 9, -3, 0, HORN_D), (10, hy + 7, 12, hy + 10, -3, 0, HORN),
                                        (13, hy + 8, 14, hy + 12, -3, 0, HORN), (12, hy + 13, 14, hy + 15, -3, -1, HORN),
                                        (11, hy + 16, 12, hy + 16, -3, -1, HORN_D), (13, hy + 8, 14, hy + 8, -3, 0, HORN_D)]:
        m.box(x0, y0, z0, x1, y1, z1, c, "Head")
    m.mirror_x(parts={"Head", "RightUpperArm", "UpperTorso"} - {"UpperTorso"})
    # axe in the right hand (+X): handle beside the arm, double-bit head up by the face
    hand = ty1 - 12 + 1
    m.box(12, hand, -3, 14, hand + 2, 0, FUR_D, "RightUpperArm")             # fist
    m.box(13, hand - 3, -2, 14, hy1 + 5, -1, WOOD, "RightUpperArm")
    ay = hy + 7
    m.box(15, ay - 1, -2, 16, ay + 6, -1, STEEL_D, "RightUpperArm")         # outer blade
    m.box(17, ay - 3, -2, 18, ay + 8, -1, STEEL, "RightUpperArm")
    m.box(19, ay - 2, -2, 19, ay + 7, -1, STEEL_L, "RightUpperArm")
    m.box(20, ay, -2, 20, ay + 5, -1, STEEL_L, "RightUpperArm")
    m.box(10, ay + 1, -2, 12, ay + 4, -1, STEEL, "RightUpperArm")           # inner blade
    m.box(9, ay + 2, -2, 9, ay + 3, -1, STEEL_L, "RightUpperArm")
    m.box(13, hy1 + 6, -2, 14, hy1 + 7, -1, STEEL, "RightUpperArm")       # spike cap
    m.neon = {"#d8402e"}  # glowing details (Roblox Neon)
    return m
