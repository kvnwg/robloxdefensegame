"""Snow: the colour variants of the monster variety acts (docs/design-review/monster-variety/PLAN.md, "The casts").
New kits for this world go here as V(...) calls inside register(), exactly like variants.py. A kit that needs new
geometry (not only new colours) is a new base module in monsters/ instead.

New bases for this world (monsters/): cave_bear_yeti (Snow Yeti), cave_bear_yeti_king (Yeti King), gazer_watcher
(The Frost Watcher), orc_warlord_frost (Rime Warlord). Review: docs/design-review/monster-variety/models/snow-swamp.md.
The Snow cast is mostly navy and ice blue, so the new ones bring violet (Frost Imp), night indigo under white rime
(Rime Wraith), teal (Frost Eye), frosted bone (Frozen Draugr) and white-cyan (Snow Spirit), each with dark accents
that read on white snow and on the slate plaza."""


def register(V, M, family, BOSS):
    # ---- act 2-3 (waves 41-95): the yeti caves ----
    # imp: skin, brow, legs, wing bones, wing membrane (reds); horns, belly, eyes, fangs; its fireball (fire, flame,
    # hot cap)
    REDS = ["#d65a40", "#b0402f", "#9a3a2e", "#c44c3a", "#92302c"]
    V("ImpFrost", "imp",
      M(family("#d65a40", "#5a4ac0", REDS),
        {"#cbb68e": "#e8f4ff", "#f4c186": "#c8d8ff", "#f6b845": "#8ff0ff", "#f3e8d0": "#f4f8ff",
         "#fbb95b": "#9feaff", "#fff0c4": "#3a4458", "#ffd35e": "#ffffff"}),
      unneon=["#3a4458"],
      note="frost imp: violet (the Snow cast is navy and ice blue), ice horns; its fireball is an ice bomb: a glowing "
           "pale cyan ball under a dark iron fuse collar with a white spark")

    # ---- act 3 (waves 51-100): the ice court ----
    # wraith: robe, hood, robe shade, hood shade, tatters, glow (eyes, hands), bone, void (face)
    V("WraithRime", "wraith",
      {"#3b3352": "#34406e", "#4b3765": "#e4eefa", "#2b2540": "#262f56", "#33284a": "#b8c8e0", "#5a3292": "#e4f2ff",
       "#7cf0a8": "#9ff0ff", "#d9d0b0": "#eef6ff", "#110d18": "#0c1222"},
      note="rime wraith: a deep night-indigo robe under a hood crusted white with rime, a white frayed hem, ice-blue "
           "glow in a black face (the first frosted mid-blue robe was one more pale blue on snow and slate)")
    # gazer: white, veins, iris, pupil, cap, cap shade, horns, wing spars, wing membrane
    V("GazerSnow", "gazer",
      {"#efe9da": "#f2f6fc", "#c8402a": "#4a86d0", "#d2462e": "#38a8e8", "#2a1e22": "#141a2e",
       "#7d4cc4": "#2f7c80", "#64379f": "#22605f", "#d9cf9e": "#bff4ff", "#4e2868": "#1e3e48", "#a274b4": "#8fcfe0"},
      neon=["#bff4ff"],
      note="frost eye: snow-white eye with a blue iris and blue veins under a deep teal cap, glowing ice-crystal "
           "horns, dark teal wings")

    # ---- act 4 (waves 71-100): the frozen dead ----
    # skeleton_warrior: bone, bone shade, dark (eyes, mouth), glint, helm, helm shade, crest, blade, guard (gold),
    # grip, shield wood, wood shade, iron (shield rim and boss)
    V("SkeletonWarriorDraugr", "skeleton_warrior",
      {"#ebe4cc": "#aebdd6", "#cbc1a2": "#8296b8", "#2a2233": "#121828", "#ffa53a": "#7fe6ff", "#aab3c0": "#4a5466",
       "#7d8696": "#343b4a", "#c9433a": "#9fe4ff", "#b9c3d0": "#5aa8e0", "#d19a35": "#8a7448", "#6e3f22": "#3a2c28",
       "#b5763f": "#4e6078", "#7d4723": "#3a485c", "#6f7c8e": "#2c323e"},
      note="frozen draugr: grey-blue frosted bones (a shade darker than snow), a dark iron helm with an ice crest, an "
           "ice-blue blade on a bronze guard, a frozen slate shield, glowing ice eyes (the Desert tomb guard is lapis "
           "and gold on cream bone)")
    # ghost: body and the dome's terraces (one family), hem, cheeks; eyes and mouth stay dark
    GHOST_BODY = ["#ddf0f7", "#dff2f7", "#e2f3f8", "#e5f5f9", "#e8f6fa", "#ebf7fb", "#eef9fc"]
    V("GhostSnow", "ghost",
      M(family("#ddf0f7", "#b4e6f6", GHOST_BODY, light=3.0), {"#aacde2": "#2fb0d0", "#ea9bbb": "#9ff0ff"}),
      neon=["#2fb0d0"],
      note="snow spirit: icy cyan body fading to white on top, a glowing teal hem, ice-cyan cheeks")

    # ---- bosses ----
    # slime_king: body, shade, top band, crown gold, crown shade, ruby, gem, eyes, mouth (the Ice Slime's colours:
    # slime_blue body, shade, cream snow cap, ice crystals, eyes, mouth)
    V("SlimeKingIce", "slime_king",
      {"#e77fb0": "#5aabe6", "#c9609a": "#4a90c8", "#f4a6cb": "#f2eadb", "#f2c23a": "#88f0f8", "#d09a1e": "#3f7fc8",
       "#d02a2a": "#2c6ad0", "#1e1e2a": "#241c2e", "#7a1830": "#6e293c"},
      kit=dict(Glow="#7fe6ff"), neon=["#88f0f8"],
      note="ice slime king: the Ice Slime's blue and cream snow cap, a crown of glowing ice crystals set with "
           "sapphires; its princes are the same kit at Size 1.8")
    # dragon: reds and wings (one family), belly, horns, eyes, spines, dark, pupils
    V("DragonFrost", "dragon",
      M(family("#d8452a", "#5aa0e0", ["#d8452a", "#a8301f", "#9a2a22", "#7a1e1a"]),
        {"#f0d49a": "#eef6ff", "#f3ecd8": "#dff4ff", "#ffcf2a": "#9ff0ff", "#f2b632": "#bff4ff", "#3a1410": "#14203a",
         "#2a1a10": "#101828"}),
      kit=dict(Glow="#9ff0ff"), neon=["#bff4ff"],
      note="frost wyrm: ice-blue scales, snow-white belly and horns, glowing ice spines and eyes (the Sky Realm's "
           "storm drake is slate grey)")
    # dread_knight: armour, armour shade, pauldrons, ridges, horns, horn shade, tabard, tabard shade, trim, glow,
    # blade, cape, boots, grip
    V("DreadKnightDraugr", "dread_knight",
      {"#4b4f5e": "#3c4456", "#3c3f4c": "#2c3242", "#6e7586": "#6a7892", "#7a8192": "#8a9ab4", "#dccca2": "#c4d6ee",
       "#b9a77e": "#94acd0", "#7b4fc4": "#1e6a74", "#5f3aa0": "#165258", "#c98a2e": "#8a7448", "#7cf0a8": "#7fe6ff",
       "#2c2840": "#4a7ac0", "#3c2c66": "#16384a", "#2a2633": "#1e2230", "#6a4426": "#3a2c28"},
      kit=dict(Glow="#7fe6ff"),
      note="draugr lord: the Frozen Draugr's dark iron and bronze, frost-bone horns, a deep teal tabard and cape, "
           "an ice-blue greatsword, glowing ice eyes")
