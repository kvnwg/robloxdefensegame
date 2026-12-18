"""Grasslands: the colour variants of the monster variety acts (docs/design-review/monster-variety/PLAN.md, "The casts").
New kits for this world go here as V(...) calls inside register(), exactly like variants.py. A kit that needs new
geometry (not only new colours) is a new base module in monsters/ instead."""


def register(V, M, family, BOSS):
    # ---- act 3 (waves 51-100): the wild wood ----
    # wolf: fur, dark fur (back ridge, ears, tail band), paws, muzzle, cream (ruff, cheeks, tail tip)
    V("WolfTimber", "wolf",
      {"#a9b6c8": "#8a7660", "#8592a6": "#4e4036", "#4e5868": "#3a302a", "#c3cdda": "#b09c80", "#ece3cf": "#eee2c8"},
      note="timber wolf: warm grey-brown (the giant rat is neutral grey), dark ears and tail band, cream ruff")
    V("ShroomlingField", "shroomling",
      {"#cf3a35": "#a0643a", "#a82a2a": "#6e4226", "#f3e6cc": "#f6e8c4"},
      note="puffcap: brown field-mushroom cap with cream spots")
    # ---- act 4 (waves 76-100): the barrow ruins ----
    # living_armor: steel, dark steel (legs, helmet crown, hands), light steel (pauldrons), boots, plume, gauntlet, blade
    V("LivingArmorRust", "living_armor",
      {"#9aa3b2": "#93603e", "#7b8494": "#555a66", "#b8c0cc": "#c27840", "#4a4f5a": "#3e424c",
       "#d6402e": "#4c505c", "#c0392b": "#7a3a26", "#a8b0bc": "#8e8a86"},
      note="rusted knight: rust plates over dark iron legs and helmet crown, the plume an iron crest, green eyes")
    V("SkeletonArcherBarrow", "skeleton_archer",
      {"#ebe4cc": "#d4d6bc", "#cbc1a2": "#a0aa7e", "#6b4529": "#34402f", "#4f321e": "#252e22",
       "#8f5f36": "#5a4632", "#b47d48": "#8a6a44", "#7a4d2a": "#5e4a34", "#d0503f": "#e8e0c8", "#6ff2c8": "#9cff6a"},
      note="barrow archer: mossy bones, dark moss cloak and hood, pale fletching, green barrow-light eyes")
    # gargoyle: the Verdant Colossus's stone (golem.py) and rune glow, so the boss's summoned gargoyles match it;
    # moss-grown wings and horns (the Sky Realm gargoyle is plain grey with amber eyes)
    V("GargoyleRuin", "gargoyle",
      {"#8b897d": "#8f8e82", "#6f6d63": "#6c6c64", "#a3a195": "#a8a89c", "#77756c": "#6c6c64", "#4e4c48": "#4a4a46",
       "#5f5e59": "#5a6a48", "#4c4b47": "#3f5032", "#ffb020": "#5fe0f5", "#7cc040": "#7ab544"},
      note="ruin gargoyle: the Verdant Colossus's stone and rune-blue eyes, moss-grown wings and horns")
    # ---- minions ----
    # spider: body, bump, red mark (disc on top, stripe down the back), eyes (Neon). The Brood Mother's Spiderlings:
    # her wine body, orange marks and red eyes without her crown and egg sacs (spider_brood.py is the boss)
    V("SpiderBroodling", "spider",
      {"#4b3f5c": "#7a2f45", "#56496c": "#8e3a52", "#cc4a41": "#f29a2e", "#fbbd45": "#ff3b4e"},
      note="the Brood Mother's spiderlings: her wine body, orange marks and red eyes, no crown or egg sacs")
