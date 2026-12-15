"""Which voxel monster plays each enemy of worlds 1-8 (Data.Enemies), in that world's colours.

Each world lists its 9 enemies in the data's order: basic, fast, swarm (flying), ranged, shielded, tank, then the
bosses of wave 10 (Size 3), wave 60 (Size 4) and wave 100 (Size 6). `kit` is a monster key (tools/voxel/monsters)
or a variant name (variants.py); `name` is a new display Name where the old one no longer fits the model.

The kit in Studio is ServerStorage.MonsterKit.Vox<Name>; Data.Enemies.<Id>.Kit = "Vox<Name>".
"""

WORLDS = [
    dict(world="Grasslands", ground="#6fae48", light=(1.03, 1.0, 0.95), enemies=[
        ("ThistleWalker", "goblin", 1.0, None),
        ("DashHare", "boar", 0.8, "Wild Boar"),
        ("GnatSwarm", "bat", 0.5, None),
        ("SpitterToad", "slime_pink", 1.0, "Spitter Slime"),  # the green slime vanished in the grass
        ("ShieldBeetle", "rhino_beetle", 1.1, None),
        ("BoulderBrute", "cave_bear", 1.6, "Grizzly Brute"),
        ("HollowStump", "treant", 3, "Elder Treant"),
        ("ThornbackTitan", "OrcWarlord", 4, "Orc Warlord"),
        ("VerdantColossus", "golem", 6, None),
    ]),
    dict(world="Desert", ground="#e7c58a", light=(1.04, 0.98, 0.9), enemies=[
        ("DuneScuttler", "ScorpionDune", 1.0, None),
        ("SandJackal", "WolfJackal", 0.8, None),
        ("ScarabCloud", "WaspScarab", 0.5, "Scarab Wasps"),
        ("CactusSpitter", "skeleton_archer", 1.0, "Tomb Archer"),
        ("SandstoneGuard", "SkeletonWarriorTomb", 1.1, "Tomb Guard"),
        ("TombBehemoth", "MummyTomb", 1.6, None),
        ("BurrowingWyrm", "ScorpionEmperor", 3, "Emperor Scorpion"),
        ("PharaohSentinel", "GolemPharaoh", 4, None),
        ("SunscorchedSphinx", "MinotaurSun", 6, "Sunscorched Minotaur"),
    ]),
    dict(world="Snow", ground="#eef3ff", light=(0.94, 0.97, 1.04), enemies=[
        ("FrostCrawler", "SpiderFrost", 1.0, None),
        ("IcicleDasher", "wolf", 0.8, None),
        ("FlurrySprites", "FireElementalFrost", 0.5, None),
        ("SleetSlinger", "GoblinShamanFrost", 1.0, None),
        ("GlacierShell", "BeetleGlacier", 1.1, None),
        ("RimeOgre", "OrcFrost", 1.6, None),
        ("FrostmawAlpha", "WolfFrostmaw", 3, None),
        ("BlizzardWarden", "FrostElementalWarden", 4, None),
        ("GlacialLeviathan", "GiantFrost", 6, "Glacier Giant"),
    ]),
    dict(world="Swamp", ground="#4a4232", light=(0.86, 0.94, 0.8), enemies=[
        ("BogLurker", "zombie", 1.0, None),
        ("MireLeech", "SerpentLeech", 0.8, None),
        ("MarshMidges", "WaspMidge", 0.5, None),
        ("SporeSprayer", "shroomling", 1.0, None),
        ("PeatTurtle", "BeetleBog", 1.1, "Bog Beetle"),
        ("MudHulk", "SlimeMud", 1.6, None),
        ("RottingWillow", "TreantWillow", 3, None),
        ("FenHydra", "HiveQueenMire", 4, "Mire Queen"),
        ("HeartOfTheBog", "SlimeKingBog", 6, None),
    ]),
    dict(world="Volcano", ground="#2c2628", light=(1.0, 0.86, 0.8), enemies=[
        ("CinderImp", "imp", 1.0, None),
        ("MagmaHound", "hellhound", 0.8, None),
        ("AshWisps", "fire_elemental", 0.5, "Ember Wisps"),
        ("EmberHurler", "slime_magma", 1.0, None),
        ("ObsidianPlate", "ant_soldier", 1.1, "Fire Ant Soldier"),
        ("BasaltJuggernaut", "BoarMagma", 1.6, None),
        ("MagmaSerpent", "dragon", 3, "Magma Drake"),
        ("CalderaTyrant", "demon_lord", 4, None),
        ("InfernoTitan", "magma_titan", 6, None),
    ]),
    dict(world="OceanIslands", ground="#f0dca8", light=(1.03, 0.99, 0.96), enemies=[
        ("TideCrab", "crab", 1.0, None),
        ("ReefDarter", "fishfolk", 0.8, None),
        ("StormPetrels", "jellyfish", 0.5, "Drift Jellies"),
        ("InkSpitter", "OctopusInk", 1.0, None),
        ("BarnacleBulwark", "MimicSunken", 1.1, None),
        ("SeaBrute", "OrcSea", 1.6, None),
        ("DeepwaterMaw", "SerpentSea", 3, None),
        ("CoralColossus", "CrabCoral", 4, None),
        ("TideLeviathan", "kraken", 6, None),
    ]),
    dict(world="HauntedForest", ground="#34303e", light=(0.66, 0.62, 0.86), enemies=[
        ("WispWanderer", "ghost", 1.0, None),
        ("HollowHound", "bone_hound", 0.8, None),
        ("GloomBats", "BatGloom", 0.5, None),
        ("BansheeCaller", "WraithBanshee", 1.0, None),
        ("CursedArmor", "living_armor", 1.1, None),
        ("GraveHulk", "pudge_demon", 1.6, None),
        ("HollowHorseman", "DreadKnightHollow", 3, "Dread Knight"),
        ("BlackwoodWitch", "ScarecrowHaunted", 4, "Blackwood Scarecrow"),
        ("CryptSovereign", "lich", 6, None),
    ]),
    dict(world="SkyRealm", ground="#f2f0fa", light=(1.04, 1.0, 0.96), enemies=[
        ("CloudstepRunner", "slime_blue", 1.0, "Cloud Slime"),
        ("GaleHawk", "BatGale", 0.8, "Gale Bat"),
        ("WispSwarm", "GhostSun", 0.5, None),
        ("LightningCaster", "storm_elemental", 1.0, None),
        ("AegisDrone", "gazer", 1.1, "Aegis Gazer"),
        ("StoneGargoyle", "gargoyle", 1.6, None),
        ("StormcallerRoc", "DragonStorm", 3, "Stormcaller Drake"),
        ("ThunderTitan", "GiantStorm", 4, None),
        ("CelestialWarden", "GolemCelestial", 6, None),
    ]),
]


# ---------------------------------------------------------------------------------------------- Data.Enemies patch
def _monster(kit):
    import importlib
    import kits
    import variants
    if kit in variants.VARIANTS:
        return variants.build(kit)
    return kits.apply(importlib.import_module("monsters." + kit).build(), kit)


def patch_enemies(path):
    """Set Kit = "Vox<Name>", the new Name and Color on every world 2-8 enemy line of Data.Enemies."""
    import re
    import vox
    src = open(path).read()
    out = []
    for w in WORLDS:
        for eid, kit, _, name in w["enemies"]:
            m = _monster(kit)
            r, g, b = vox.hexc(m.main_color())
            pat = re.compile(r'^(\s*\{ Id = "' + eid + r'", Name = )"([^"]*)",( Kit = "[^"]*",)?(.*?Color = )Color3\.fromRGB\([^)]*\)', re.M)
            mm = pat.search(src)
            assert mm, eid
            new = f'{mm.group(1)}"{name or mm.group(2)}", Kit = "Vox{m.name}",{mm.group(4)}Color3.fromRGB({r}, {g}, {b})'
            src = src[:mm.start()] + new + src[mm.end():]
            out.append((eid, m.name, name or mm.group(2)))
    open(path, "w").write(src)
    return out


if __name__ == "__main__":
    import os
    import sys
    here = os.path.dirname(os.path.abspath(__file__))
    sys.path.insert(0, here)
    p = os.path.join(here, "..", "..", "src", "ReplicatedStorage", "Shared", "Data", "Enemies.lua")
    for eid, kit, name in patch_enemies(p):
        print(f"{eid:18s} Vox{kit:22s} {name}")
