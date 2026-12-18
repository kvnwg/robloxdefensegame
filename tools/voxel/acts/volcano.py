"""Volcano: the colour variants of the monster variety acts (docs/design-review/monster-variety/PLAN.md, "The casts").
New kits for this world go here as V(...) calls inside register(), exactly like variants.py. A kit that needs new
geometry (not only new colours) is a new base module in monsters/ instead.

Palette (docs/art-direction.md): basalt #2C2628, ash #5A5052, lava #FF6A1E, ember #FFB04A, obsidian #1A1420. Review
notes, line-ups and critique rounds: docs/design-review/monster-variety/models/volcano.md."""


def register(V, M, family, BOSS):
    # ---- Ash Acolyte (healer): the skeleton mage in a charcoal robe and hat, a glowing ember hat band, ember eye
    # lights, a white-hot ember crystal on a charred staff, a crimson tome. The Desert's Sun Priest is the same base.
    V("SkeletonMageAsh", "skeleton_mage",
      {"#ebe4cc": "#e2dbd0", "#cbc1a2": "#b8afa2", "#2a2233": "#1c1517",
       "#6a40b2": "#4c4447", "#50308c": "#363033", "#e3a531": "#ff7a22",
       "#4fd2ff": "#ffb04a", "#8ef0ff": "#ffd36a", "#7a4a26": "#4e3427",
       "#d2402e": "#8a2a1e", "#f2d79c": "#d8c4a0"},
      neon=["#ff7a22"], note="ash acolyte: charcoal robe, ember trim and eyes, ember crystal, crimson tome")

    # ---- Ember Jelly (flying warder): the jellyfish as a glowing ember: an orange bell lighter towards the top,
    # a deep red skirt and red tentacles, white-hot spots
    V("JellyEmber", "jellyfish",
      {"#f4a6c6": "#f2762e", "#f8b2cf": "#f88d3c", "#fbc2da": "#ffa64c", "#ffd0e2": "#ffc86a",
       "#e0679a": "#d0381e", "#d95f93": "#e0502a", "#a3588a": "#9a2a20",
       "#7eeefa": "#fff0a0", "#5e2236": "#5a1c16"},
      note="ember jelly: orange bell, red tentacles, white-hot spots")

    # ---- Obsidian Gargoyle (leaper): glassy violet-black stone with lighter glassy edges, dark crimson wings and
    # horns, a basalt plinth, the moss turned to glowing lava seams, a glowing lava mouth, white-hot eyes
    V("GargoyleObsidian", "gargoyle",
      {"#8b897d": "#463e52", "#6f6d63": "#322a3c", "#a3a195": "#7a6c92",
       "#5f5e59": "#5a2026", "#4c4b47": "#2a1a1e", "#4e4c48": "#2a2224", "#77756c": "#4a4042",
       "#7cc040": "#ff6a1e", "#ffb020": "#fff0a0", "#2a2030": "#ff6a1e"},
      neon=["#ff6a1e"], note="obsidian gargoyle: violet-black glass, crimson wings, lava face and seams")

    # ---- Ash Cloud (flying ranged): the storm elemental as a dark ash cloud with lighter billows, glowing ember
    # eyes, a lava-red bolt and ember sparks
    V("StormAsh", "storm_elemental",
      M({"#8b919a": "#4e4648", "#a6acb4": "#857a7c", "#6d737c": "#2e2628"},
        {"#1e1e26": "#150f11", "#f2f0ea": "#ffc75a", "#f2b632": "#ff6a1e", "#d4932a": "#c43c18",
         "#78e6ff": "#ffb04a", "#a6dcf2": "#ffd27a"}),
      neon=["#ffc75a"], note="ash cloud: dark ash grey with lit billows, ember eyes, lava bolt, ember sparks")

    # ---- Hellfire Knight (shielded): the dread knight as a REGULAR (base _dread_knight_regular: knight walk, Height
    # 5.5, no boss Glow) in black iron, a crimson tabard and cape, bronze trim, ember eyes, belt and blade core
    ARMOR = ["#4b4f5e", "#3c3f4c", "#6e7586", "#7a8192"]
    V("DreadKnightHellfire", "_dread_knight_regular",
      M(family("#4b4f5e", "#3c3638", ARMOR),
        {"#2a2633": "#1e1a1c", "#dccca2": "#b8a896", "#b9a77e": "#8e7e6e",
         "#7b4fc4": "#a8301e", "#5f3aa0": "#7c2016", "#3c2c66": "#4a1a18", "#c98a2e": "#b8682a",
         "#7cf0a8": "#ff7a22", "#2c2840": "#241e20", "#6a4426": "#3e2a1c", "#15131c": "#120c0e"}),
      note="hellfire knight: black iron, crimson tabard, ember glow")

    # The Volcano's new bases (monsters/): SlimeCinder, SerpentLava, SerpentLavaBoss, ImpKing, HellhoundAlpha, CrabMagma,
    # MinotaurAsh (the minotaur with lava cracks: as a colour variant alone it read as a plain grey block) and
    # HiveQueenFire.
