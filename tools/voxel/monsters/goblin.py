from vox import Monster
from templates import biped

SKIN, SKIN_D = "#8cc63f", "#6fa82e"
TUNIC, BELT, GOLD, BOOT = "#7a4e2c", "#5a3a20", "#f2b632", "#4a2e1a"


def build():
    m = Monster("Goblin", rig="Walk", height=4.5)
    k = biped(m, torso_w=6, torso_h=5, torso_d=4, leg_h=3, leg_w=2, leg_d=3, leg_gap=1, arm_w=2, arm_d=2, arm_h=5,
              head_w=10, head_h=9, head_d=8, skin=SKIN, shirt=TUNIC, pants=BOOT, boots=BOOT, hands=SKIN, hip_h=1)
    # green arms (sleeveless), tunic skirt, belt + buckle
    m.paint(-9, k["torso_y0"], -9, -k["hw"] - 1, k["torso_y1"], 9, SKIN)
    m.paint(k["hw"] + 1, k["torso_y0"], -9, 9, k["torso_y1"], 9, SKIN)
    m.paint(-k["hw"], k["torso_y0"], -9, k["hw"], k["torso_y0"], 9, BELT)
    m.box(-k["hw"] - 1, k["leg_h"], -3, k["hw"] + 1, k["leg_h"] + 1, 2, TUNIC, "LowerTorso")
    m.face(-1, k["torso_y0"], 0, k["torso_y0"], GOLD)
    # face: big eyes, nose, mouth
    hy, hf = k["head_y0"], k["head_front"]
    m.face(-4, hy + 4, -2, hy + 6, "#ffffff"); m.face(2, hy + 4, 4, hy + 6, "#ffffff")
    m.face(-3, hy + 4, -2, hy + 5, "#1e1e2a"); m.face(2, hy + 4, 3, hy + 5, "#1e1e2a")
    m.face(-4, hy + 7, -2, hy + 7, SKIN_D); m.face(2, hy + 7, 4, hy + 7, SKIN_D)      # brows
    m.box(-1, hy + 2, hf - 2, 1, hy + 4, hf - 1, SKIN_D, "Head")                         # nose
    m.face(-2, hy + 1, 2, hy + 1, "#2a1a1a")                                             # mouth
    # ears (pointy, pink inside)
    ex = k["hh"] + 1
    m.box(ex, hy + 5, -1, ex + 2, hy + 6, 0, SKIN, "RightEar")
    m.box(ex + 3, hy + 6, -1, ex + 4, hy + 7, 0, SKIN, "RightEar")
    m.box(ex, hy + 5, -1, ex + 1, hy + 5, -1, "#f08a9a", "RightEar")
    m.pivot("RightEar", ex, hy + 6, -0.5)
    m.mirror_x(parts={"RightEar"})
    m.pivot("LeftEar", -ex + 1, hy + 6, -0.5)
    # topknot
    m.box(-1, hy + 9, 0, 1, hy + 10, 2, "#6b4524", "Head")
    m.box(-1, hy + 11, 1, 0, hy + 11, 2, "#6b4524", "Head")
    return m
