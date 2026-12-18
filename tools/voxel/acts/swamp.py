"""Swamp: the colour variants of the monster variety acts (docs/design-review/monster-variety/PLAN.md, "The casts").
New kits for this world go here as V(...) calls inside register(), exactly like variants.py. A kit that needs new
geometry (not only new colours) is a new base module in monsters/ instead.

New bases for this world (monsters/): pudge_bloater (Bloater), pudge_bloat_lord (Bloat Lord), spider_fen_queen (Fen
Queen), serpent_leech_king (Leech King), zombie_brute (Zombie Brute), giant_rat_king (Rat King). Review:
docs/design-review/monster-variety/models/snow-swamp.md.
The Swamp is warm brown mud and green grass under green fog round a mossy green plaza, so greens and browns vanish:
the new ones are near-black (Bog Rat), drowned blue-grey (Bloater), plum (Bog Hag), pale bleached reed (Fen Spider),
pale sickly green (Marsh Wraith), slate blue (Mud Crab) and teal (Bog Fishman), each with a bright accent (lime,
orange) that reads through the fog."""


def register(V, M, family, BOSS):
    # ---- act 2 (waves 26-90): the bloat fens ----
    # giant_rat: fur, fur shade, fur highlight (one family); pink (ears, feet, tail), pink shade (nose), eye marks,
    # teeth
    V("GiantRatBog", "giant_rat",
      M(family("#8d8d86", "#332c24", ["#8d8d86", "#74746e", "#a3a39b"], light=2.0),
        {"#ec7896": "#e07a86", "#d35c7c": "#c05a66", "#c93a3a": "#b8f05a", "#f1ead8": "#a89870"}),
      neon=["#b8f05a"],
      note="bog rat: wet near-black fur, raw pink ears, feet and tail, glowing lime eye marks, dirty teeth (the "
           "giant rat is grey)")
    # goblin_shaman: skin (one family), robe (and the red feather), hat, staff orb
    V("GoblinShamanHag", "goblin_shaman",
      M(family("#a2c054", "#98a878", ["#a2c054", "#7a9838", "#8eae46", "#68a645"], sat=0.8),
        {"#cf4c3e": "#6a3a5a", "#c6b48a": "#3e3226", "#96fca8": "#b8ff5a"}),
      note="bog hag: pale grey-green skin, a plum robe, a near-black peat-brown hat (a mud-brown one vanished on the "
           "mud), a glowing toxic orb (the Snow shaman is ice blue in navy)")

    # ---- act 3 (waves 51-100): the spider hollows ----
    # spider: body and legs, head bump, back mark, eyes, fangs
    V("SpiderFen", "spider",
      {"#4b3f5c": "#b0a482", "#56496c": "#5c7a3a", "#cc4a41": "#3a2a1a", "#fbbd45": "#ff8a2a", "#cdbb92": "#3a2a1a"},
      note="fen spider: a pale bleached-reed body with a mossy head, a dark spot on its back, dark fangs and glowing "
           "orange eyes (a brown spider vanished on the warm mud; pale reads on mud, moss and in the fog; the Snow "
           "frost crawler is deep blue). Fen Spiderlings are this kit at Size 0.45")
    # wraith: robe, hood, robe shade, hood shade, tatters, glow, bone, void
    V("WraithSwamp", "wraith",
      {"#3b3352": "#b4bc7a", "#4b3765": "#ccd494", "#2b2540": "#8e9858", "#33284a": "#a0aa68", "#5a3292": "#5a6a3a",
       "#7cf0a8": "#c8ff4a", "#d9d0b0": "#ecebd0", "#110d18": "#0c1008"},
      note="marsh wraith: a pale sickly yellow-green robe and hood, a dark moss hem, a toxic lime glow (the Snow rime "
           "wraith is night indigo under white rime)")

    # ---- act 4 (waves 76-100): the sunken shore ----
    # crab: shell, shell shade, shell middle (one family), claw tips and belly
    V("CrabMud", "crab",
      M(family("#e2593a", "#4a6070", ["#e2593a", "#a52f2a", "#b83b2c"]), {"#efe3c4": "#f0a040"}),
      note="mud crab: a dark slate-blue shell like a real mud crab, orange claw tips (a clay-brown shell vanished on "
           "the warm mud)")
    # fishfolk: body (one family with its belly), fins and lips (one family), reed skirt (one family), trident
    V("FishfolkBog", "fishfolk",
      M(family("#4b9be2", "#3e7a6a", ["#4b9be2", "#3576c4", "#62afef"]),
        family("#ec7aa0", "#f0a03a", ["#ec7aa0", "#c95680"]),
        family("#4f9a3e", "#7a5a3a", ["#4f9a3e", "#3d7c30"]),
        {"#a9d4f4": "#c8d8a8", "#f2c33a": "#d8cca8"}),
      note="bog fishman: murky teal-green scales, orange fins and lips, a brown reed skirt, a bone-tipped spear")

    # ---- bosses ----
    # lich: robes (one family), gold (one family), glow
    V("LichSwamp", "lich",
      M(family("#7a3fb0", "#285a5a", ["#7a3fb0", "#56288a", "#9050c8"]),
        family("#f2b632", "#b89a3a", ["#f2b632", "#c88a1a"]),
        {"#7cf0a0": "#b8ff4a"}),
      kit=dict(Glow="#b8ff4a"),
      note="swamp lich: deep teal robes (they stand out on the moss), tarnished gold, a toxic lime glow")
