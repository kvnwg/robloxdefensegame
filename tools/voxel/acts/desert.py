"""Desert: the colour variants of the monster variety acts (docs/design-review/monster-variety/PLAN.md, "The casts").
New kits for this world go here as V(...) calls inside register(), exactly like variants.py. A kit that needs new
geometry (not only new colours) is a new base module in monsters/ instead."""


def register(V, M, family, BOSS):
    # ---- act 2 (waves 26-50): the sun temple ----
    # serpent: bottom coil, coils (main), lit coils, crown, belly, brows. A banded burrowing desert snake: crimson
    # coils (redder than the orange Dune Scuttler and Sand Jackal), cream bands, a near-black base coil and crown,
    # cream brow horns; reads on sand by its dark base and red
    V("SerpentSand", "serpent",
      {"#6aa52c": "#2e2026", "#8cc63c": "#b83a36", "#a6d856": "#f0d49a", "#5f9a2a": "#2e2026",
       "#ecc994": "#f6e6c4", "#f2a628": "#f0d49a"},
      note="sand wyrm: crimson coils with cream bands, a near-black base coil and crown, cream brow horns")
    # skeleton_mage: robe and hat, robe shade, gold trim, bone, bone shade, sockets, eyes (Neon), staff crystal
    # (Neon), staff, book. White robe and hat with gold trim; the bones a warmer tan so they part from the robe;
    # a sun orb on the staff, gold eyes, a teal holy book (the Desert's cloth teal)
    V("SkeletonMageSun", "skeleton_mage",
      {"#6a40b2": "#f4f1e8", "#50308c": "#d6cfbe", "#e3a531": "#e8a92e", "#ebe4cc": "#e0d3b0",
       "#cbc1a2": "#b9a986", "#2a2233": "#3a2a24", "#4fd2ff": "#ffc83a", "#8ef0ff": "#ffd24a",
       "#7a4a26": "#6b4426", "#d2402e": "#2e8b8b"},
      note="sun priest: white robe and hat with gold trim, tan bones, gold eyes, a sun orb on the staff, teal book")
    # ---- act 3 (waves 51-75): the buried city ----
    # bone_hound: bone, bone shade, collar, collar tag, eyes (Neon). Sun-bleached: whiter bone and a cool grey
    # shade (the warm tan shade melted into the sand), a lapis collar, turquoise eyes (the tomb magic)
    V("BoneJackal", "bone_hound",
      {"#ece6d2": "#f6f3ea", "#cdbf98": "#b4ab98", "#a8282a": "#2c4f9e", "#e8a830": "#f2b632",
       "#ffb22a": "#3fe8d8"},
      note="bone jackal: sun-bleached bone, cool grey shade, lapis collar with a gold tag, turquoise eyes")
    # mimic: wood, plank line, corner bands and top rim, bottom band, lock. A sandstone tomb chest framed in lapis
    # (the dark frame keeps it apart from the sand) with a gold lock; the red maw and pink tongue stay
    V("MimicTomb", "mimic",
      {"#b5733a": "#c4844a", "#8a5428": "#94603a", "#7d8590": "#2c4f9e", "#5d646e": "#1e3a6e",
       "#f2b632": "#f2c040"},
      note="tomb mimic: sandstone chest with lapis bands and a gold lock")
    # storm_elemental: cloud, lit cloud, dark cloud, brows, eye whites, bolt (Neon), bolt shade, sparks (Neon),
    # tips (Neon). A khaki dust cloud (greyer than the orange-brown cast so it reads as dust, not mud), dark brown
    # brows, an orange static bolt and pale gold sparks
    V("StormDust", "storm_elemental",
      {"#8b919a": "#a8916e", "#a6acb4": "#c8b48e", "#6d737c": "#7e6a4e", "#1e1e26": "#2a1c14",
       "#f2f0ea": "#fbf0d8", "#f2b632": "#ffb43a", "#d4932a": "#e07a28", "#78e6ff": "#ffe08a",
       "#a6dcf2": "#fff2c8"},
      note="dust devil: khaki dust cloud, dark brown brows, orange static bolt, pale gold sparks")
    # ---- act 4 (waves 76-100): the deep tombs ----
    # slime_blue: body, frost cap, base, ice, crystals (Neon). Wet sand under a dry sand crust; the crystals become
    # swallowed turquoise tomb gems poking out of the crust (the green-cactus try read as a sprouting onion)
    V("SlimeQuicksand", "slime_blue",
      {"#5aabe6": "#94683c", "#f2eadb": "#ecd29c", "#4a90c8": "#74502c", "#7cb4dc": "#b48a58",
       "#88f0f8": "#3fe8d8"},
      note="quicksand slime: wet sand body, a dry sand crust, turquoise tomb gems poking out of it")
    # living_armor: steel, dark steel, light steel (pauldrons), boots, belt, plume, cloth, blade, shaft, eyes and
    # belt glow (Neon), dark, buckle. Black lacquer with gold pauldrons, belt and blade, a lapis crest and cloth,
    # red eyes (the Pharaoh Sentinel's are turquoise)
    V("LivingArmorJackal", "living_armor",
      {"#9aa3b2": "#2e2a34", "#7b8494": "#1f1c24", "#b8c0cc": "#e0aa38", "#4a4f5a": "#26222a",
       "#6b4524": "#c88a1a", "#d6402e": "#2c4f9e", "#c0392b": "#2c4f9e", "#a8b0bc": "#e8c060",
       "#7a4e2c": "#3a2a22", "#3a3f4a": "#151218", "#5af07a": "#ff5a3a"},
      note="jackal sentinel: black lacquer armour, gold pauldrons and blade, lapis crest, red eyes")
