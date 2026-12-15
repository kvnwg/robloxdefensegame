"""How each voxel monster moves in the game: MonsterKitPrep options, written into the Lua data as `Kit = {...}`.

VoxelMonsterBuilder.Kit(name) passes them to MonsterKitPrep, which puts them on the rig's Motor6Ds as the attributes
EnemyAnimController animates (all procedural, no animation clips):

  Height    kit height in studs at enemy Size 1. Regular monsters keep their designed height; bosses are 5.5 so the
            boss slots' Size 3 / 4 / 6 make them 16 / 22 / 33 studs, like the Grasslands bosses.
  Bob       walk bounce (studs at Size 1); for Hop rigs the hop height.
  Stride    studs per walk cycle (two steps) or per hop, at Size 1.
  Swing     leg swing (radians); ArmSwing arm swing.
  Glow      boss light colour (EnemyModels bossFx).
  Joints    per joint: Anim (Swing / Skitter / Sway / Flap / Chomp / Nod / None), Amp, Ph, Freq, Dir (+1 right side,
            -1 left), Axis (Sway: "X" / "Y" / "Z"), Chop (radians the joint swings about X when the monster lands a hit:
            positive = an arm forward / up, a head back, a lid open; negative = a head dipping, a tail stinging over),
            and on "Root" (the body) Roll / Lean (walk waddle / forward lean).

The hit: EnemyAnimController.hitCurve, a 0.08 s wind-up (joints swing back 30% of Chop), a strike that peaks at
0.16 s, then a 0.24 s recovery; the body lunges forward with it.
"""

BOSS_HEIGHT = 5.5

# joint-name helpers
L_ARM, R_ARM, L_LEG, R_LEG = "LeftUpperArm", "RightUpperArm", "LeftUpperLeg", "RightUpperLeg"


def arms(right, left=None, **kw):
    """Chop for the right (+X) and left (-X) upper arm, plus any extra joint fields for both."""
    left = right if left is None else left
    return {R_ARM: dict(Chop=right, **kw), L_ARM: dict(Chop=left, **kw)}


def wings(freq, amp):
    return {"LeftWing": dict(Anim="Flap", Freq=freq, Amp=amp, Dir=-1), "RightWing": dict(Anim="Flap", Freq=freq, Amp=amp, Dir=1)}


def legs_skitter(amp=0.32):
    """Splayed bug / spider / crab legs: sweep forward and back about Y (a swing about X would only twist them)."""
    return {L_LEG: dict(Anim="Skitter", Amp=amp, Ph=0.0), R_LEG: dict(Anim="Skitter", Amp=amp, Ph=3.14159)}


def merge(*ds):
    out = {}
    for d in ds:
        for k, v in d.items():
            out[k] = {**out.get(k, {}), **v}
    return out


# ---------- per monster ----------
# Each entry: dict of kit options (Height / Bob / Stride are given as a multiple of the height with *H, see below).
H = "H"  # marker: value is a fraction of the kit height

# bipeds bend at the waist on a hit (feet stay planted) and turn their shoulders against their hips as they walk
WAIST = {"UpperTorso": dict(Anim="Twist", Amp=0.08, Chop=-0.38), "Root": dict(LungePitch=0.1)}
BIPED = dict(Bob=(0.035, H), Biped=True)
BOSS_BIPED = dict(Bob=(0.03, H), Swing=0.38, ArmSwing=0.3, Biped=True)
QUAD = dict(Bob=(0.03, H), Swing=0.55, ArmSwing=0.55)
HOP = dict(Bob=(0.28, H), Stride=(1.8, H))
BUG = dict(Bob=(0.02, H), Stride=(0.6, H), Swing=0.3, ArmSwing=0.3)

QUAD_JOINTS = {"Root": dict(Roll=0.03, Lean=0.02), "Head": dict(Chop=-0.35)}

# A weapon held upright in a hanging hand (axe, staff, club, sword, spear) sticks up past the shoulder, so it turns
# against the arm: a forward arm swing (positive Chop) flips its head out behind the monster. A negative Chop swings
# the hand back and brings the weapon head over and down in front (the wind-up tips it back first). Bipeds also bend
# forward at the waist (WAIST, -0.38), which adds to the chop.
WEAPON = -0.9

KITS = {
    # ---- sheet 1 ----
    "slime_green": dict(HOP, Joints={"Antenna": dict(Amp=0.3)}),
    "slime_blue": dict(HOP, Joints={"Antenna": dict(Amp=0.15)}),
    "slime_pink": dict(HOP, Joints={"Antenna": dict(Amp=0.2)}),
    "skeleton_warrior": dict(BIPED, Joints=arms(2.0, 0.5)),                       # sword right, shield left
    "skeleton_archer": dict(BIPED, Joints=arms(1.2, 1.4)),                        # bow raised in both hands
    "goblin": dict(BIPED, Joints=arms(1.6)),
    "goblin_shaman": dict(BIPED, Joints=arms(WEAPON, 0.6)),                       # staff right
    "orc": dict(BIPED, Swing=0.45, Joints=arms(WEAPON, 0.6)),                    # axe right
    "imp": dict(BIPED, Joints=merge(arms(0.8, 1.7), wings(14, 0.5))),            # throws the fireball (left)
    "bat": dict(Joints=merge(wings(12, 0.8), {"LeftEar": dict(Amp=0.2), "RightEar": dict(Amp=0.2)})),
    "spider": dict(BUG, Joints=merge(legs_skitter(0.3), arms(0.9), {"Root": dict(Roll=0.02, Lean=0.0)})),
    "shroomling": dict(BIPED, Joints=merge(arms(1.2), {"Root": dict(Roll=0.12)})),
    "treant": dict(BOSS_BIPED, Height=BOSS_HEIGHT, Glow="#ffb627", Joints=arms(1.6)),
    "golem": dict(BOSS_BIPED, Height=BOSS_HEIGHT, Glow="#5fe0f5", Swing=0.32, Joints=arms(1.8)),
    "ghost": dict(Joints=arms(-1.0, -1.0, Anim="Sway", Axis="X", Amp=0.25, Freq=2.5)),     # raised "boo" arms swoop down
    "mimic": dict(HOP, Joints={"Head": dict(Anim="Chomp", Amp=-0.7, Freq=6, Chop=0.6)}),  # modelled open: snaps shut
    "slime_king": dict(HOP, Height=BOSS_HEIGHT, Bob=(0.22, H), Glow="#ff7fbf"),     # pink light for the pink king
    "dragon": dict(QUAD, Height=BOSS_HEIGHT, Glow="#ffcf2a", Swing=0.4, ArmSwing=0.4,
                   Joints=merge(QUAD_JOINTS, arms(0.6), wings(2.0, 0.2), {"Head": dict(Chop=-0.4)})),
    "lich": dict(Height=BOSS_HEIGHT, Glow="#7cf0a0", Joints=arms(-0.7, 0.9, Anim="Sway", Axis="X", Amp=0.12, Freq=1.6)),  # points the staff orb forward
    "giant": dict(BOSS_BIPED, Height=BOSS_HEIGHT, Glow="#ffb35a", Joints=arms(WEAPON, 0.7)),  # club right
    # ---- sheet 2 ----
    "slime_magma": dict(HOP, Joints={"Antenna": dict(Amp=0.25)}),
    "slime_shadow": dict(HOP, Joints={"Antenna": dict(Amp=0.25)}),
    "fire_elemental": dict(Joints=arms(-1.2, -1.2, Anim="Sway", Axis="X", Amp=0.3, Freq=3)),  # raised flames thrown forward
    "frost_elemental": dict(BIPED, Joints=arms(1.7)),
    "storm_elemental": dict(Joints=arms(-1.0, 1.0, Anim="Sway", Axis="X", Amp=0.2, Freq=2.2)),  # raised bolt right
    "zombie": dict(BIPED, ArmSwing=0.15, Joints=merge(arms(-0.7), {"Root": dict(Roll=0.14, Lean=0.06)})),
    "mummy": dict(BIPED, ArmSwing=0.15, Joints=merge(arms(-0.7), {"Root": dict(Roll=0.12, Lean=0.05)})),
    "skeleton_mage": dict(BIPED, ArmSwing=0.25, Joints=arms(WEAPON, 0.4)),       # staff right, book left
    "wraith": dict(Joints=arms(1.4, 1.4, Anim="Sway", Axis="X", Amp=0.2, Freq=2)),
    "bone_hound": dict(QUAD, Joints=QUAD_JOINTS),
    "wolf": dict(QUAD, Joints=QUAD_JOINTS),
    "boar": dict(QUAD, Joints=merge(QUAD_JOINTS, {"Head": dict(Chop=-0.45)})),
    "cave_bear": dict(QUAD, Swing=0.45, ArmSwing=0.45, Joints=merge(QUAD_JOINTS, arms(0.9), {"Head": dict(Chop=-0.25)})),
    "giant_rat": dict(QUAD, Joints=QUAD_JOINTS),
    "serpent": dict(Joints={"Head": dict(Chop=-0.6), "Tail": dict(Amp=0.3)}),
    "pudge_demon": dict(BIPED, Joints=merge(arms(WEAPON, 0.5), wings(12, 0.45), {"Root": dict(Roll=0.12)})),  # fork right
    "gazer": dict(Joints=merge(wings(10, 0.5), {"Head": dict(Chop=-0.3)})),
    "hellhound": dict(QUAD, Joints=QUAD_JOINTS),
    "crab": dict(BUG, Joints=merge(legs_skitter(0.35), arms(1.1), {"Root": dict(Roll=0.05, Lean=0.0)})),
    "fishfolk": dict(BIPED, Joints=arms(WEAPON, 0.5)),                            # trident right
    # ---- sheet 3 ----
    "jellyfish": dict(Joints={"Tail": dict(Anim="Sway", Axis="X", Amp=0.3, Freq=2.2, Chop=0.7)}),
    "octopus": dict(BUG, Joints=merge(legs_skitter(0.25), arms(0.6, 0.6, Anim="Skitter", Amp=0.25),
                                      {"Root": dict(Roll=0.06, Lean=0.0)})),
    "rhino_beetle": dict(BUG, Joints=merge(legs_skitter(), arms(0.5, 0.5, Anim="Skitter", Amp=0.3),
                                           {"Head": dict(Chop=-0.5), "Root": dict(Roll=0.02, Lean=0.0)})),
    "wasp": dict(Joints=merge(wings(30, 0.35), {"Tail": dict(Chop=0.6), "Antenna": dict(Amp=0.25)},
                              arms(0.4, 0.4, Amp=0.15), {L_LEG: dict(Amp=0.15), R_LEG: dict(Amp=0.15)})),
    "scorpion": dict(BUG, Joints=merge(legs_skitter(), arms(0.8), {"Tail": dict(Amp=0.15, Chop=-0.6),
                                                                  "Root": dict(Roll=0.02, Lean=0.0)})),
    "ant_soldier": dict(BUG, Joints=merge(legs_skitter(), arms(1.0), {"Head": dict(Chop=-0.3), "Antenna": dict(Amp=0.25),
                                                                     "Root": dict(Roll=0.02, Lean=0.0)})),
    "living_armor": dict(BIPED, Swing=0.45, ArmSwing=0.3, Joints=arms(WEAPON, 0.6)),  # axe right
    "scarecrow": dict(HOP, Bob=(0.18, H), Joints={L_ARM: dict(Anim="Flap", Freq=3.5, Amp=0.18, Dir=-1, Chop=0.0),
                                                   R_ARM: dict(Anim="Flap", Freq=3.5, Amp=0.18, Dir=1, Chop=0.0)}),
    "gargoyle": dict(HOP, Bob=(0.16, H), Joints=merge(wings(3, 0.25), arms(1.0))),
    "kraken": dict(Height=BOSS_HEIGHT, Glow="#ffd23a", Joints={
        L_ARM: dict(Anim="Sway", Axis="X", Amp=0.22, Freq=1.8, Ph=0.0, Chop=-0.8),   # raised tentacles slam down
        R_ARM: dict(Anim="Sway", Axis="X", Amp=0.22, Freq=1.8, Ph=1.57, Chop=-0.8),
        L_LEG: dict(Anim="Sway", Axis="X", Amp=0.22, Freq=1.8, Ph=3.14),
        R_LEG: dict(Anim="Sway", Axis="X", Amp=0.22, Freq=1.8, Ph=4.71),
        "Tail": dict(Anim="Sway", Axis="X", Amp=0.2, Freq=1.8, Ph=2.4)}),
    "demon_lord": dict(BOSS_BIPED, Height=BOSS_HEIGHT, Glow="#ff9a2a", Joints=merge(arms(WEAPON, 1.0), wings(2.2, 0.18))),
    "minotaur": dict(BOSS_BIPED, Height=BOSS_HEIGHT, Glow="#d8402e", Joints=merge(arms(WEAPON, 0.7), {"Head": dict(Chop=-0.3)})),
    "magma_titan": dict(BOSS_BIPED, Height=BOSS_HEIGHT, Glow="#ff8a24", Swing=0.32, Joints=arms(1.8)),
    "hive_queen": dict(BOSS_BIPED, Height=BOSS_HEIGHT, Glow="#6fd8ee", Joints=merge(arms(WEAPON, 0.6), wings(26, 0.22))),
    "dread_knight": dict(BOSS_BIPED, Height=BOSS_HEIGHT, Glow="#7cf0a8", Joints=arms(WEAPON, 0.7)),  # greatsword right
}


def options(m, override=None):
    """Kit options for a built monster (vox.Monster): its KITS entry (plus override: a variant's own options, Joints
    merged per joint) with *H fractions resolved to studs."""
    k = dict(KITS.get(m.name_key, {}) if hasattr(m, "name_key") else {})
    for key, v in (override or {}).items():
        k[key] = merge(k.get(key, {}), v) if key == "Joints" else v
    if k.pop("Biped", False):
        k["Joints"] = merge(WAIST, k.get("Joints", {}))
    height = float(k.get("Height", m.height))
    out = {}
    for key, v in k.items():
        if isinstance(v, tuple) and len(v) == 2 and v[1] == H:
            v = round(v[0] * height, 3)
        out[key] = v
    if "Height" in out:
        out["Height"] = height
    return out


def apply(m, key, override=None):
    """Put the kit options on m.extra (kept: anything the monster file set itself, unless override sets it)."""
    m.name_key = key
    opts = options(m, override)
    own = {k: v for k, v in (m.extra or {}).items() if k not in (override or {})}
    m.extra = {**opts, **own}
    m.extra.setdefault("Puff", m.main_color())  # death poof colour (MonsterKitPrep would weigh hidden fill too)
    return m
