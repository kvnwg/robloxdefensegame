-- Enemies: keyed by Id (and List). Stats are for wave 1; the world's Waves.HealthGrowthPerWave scales Health.
-- Id, Name, World, IsBoss, Health, Speed (studs/sec), Damage (per hit to players/structures),
-- AttackRate (hits/sec), CoinReward, Size (scale), Color, FirstWave, Flying, Abilities (optional strings),
-- Look (optional: model archetype for EnemyModels; defaults come from Enemies.Looks below).
-- Kit (optional: a monster model in ServerStorage.MonsterKit, made by MapTools.MonsterKitPrep from the
-- Creator Store "cube3D" family; wins over Look. See docs/design-review/monsters).
-- Looks: Thistle, Hare, Swarm, Toad, Beetle, Golem, Stump, Thornback, Colossus, Slime, Bug, Crab, Biped,
-- Caster, Witch, Quad, Knight, Turtle, Serpent, Hydra, Ghost, Elemental, Flyer, Bat, Cactus, Mushroom.
local Enemies = {}

Enemies.List = {
	{ Id = "ThistleWalker", Name = "Goblin Raider", Kit = "Goblin", World = "Grasslands", IsBoss = false, Health = 40,  Speed = 10, Damage = 5,  AttackRate = 1,   CoinReward = 5,  Size = 1,   Color = Color3.fromRGB(110, 170, 70),  FirstWave = 1,  Flying = false },
	{ Id = "DashHare",      Name = "Dash Hare", Kit = "Hare",      World = "Grasslands", IsBoss = false, Health = 25,  Speed = 14, Damage = 4,  AttackRate = 1.5, CoinReward = 6,  Size = 0.8, Color = Color3.fromRGB(200, 170, 120), FirstWave = 5,  Flying = false },
	{ Id = "GnatSwarm",     Name = "Bat Swarm", Kit = "Bat",     World = "Grasslands", IsBoss = false, Health = 12,  Speed = 12, Damage = 2,  AttackRate = 2,   CoinReward = 2,  Size = 0.5, Color = Color3.fromRGB(80, 80, 60),    FirstWave = 8,  Flying = true,  Abilities = { "Swarm" } },
	{ Id = "SpitterToad",   Name = "Spitter Toad", Kit = "Toad",   World = "Grasslands", IsBoss = false, Health = 60,  Speed = 8,  Damage = 8,  AttackRate = 0.8, CoinReward = 9,  Size = 1,   Color = Color3.fromRGB(70, 150, 120),  FirstWave = 12, Flying = false, Abilities = { "Ranged" } },
	{ Id = "ShieldBeetle",  Name = "Shield Beetle", Kit = "Beetle",  World = "Grasslands", IsBoss = false, Health = 90,  Speed = 9,  Damage = 7,  AttackRate = 1,   CoinReward = 12, Size = 1.1, Color = Color3.fromRGB(60, 90, 160),   FirstWave = 18, Flying = false, Abilities = { "Shielded" } },
	{ Id = "BoulderBrute",  Name = "Boulder Brute", Kit = "Troll",  World = "Grasslands", IsBoss = false, Health = 180, Speed = 8,  Damage = 15, AttackRate = 0.7, CoinReward = 20, Size = 1.6, Color = Color3.fromRGB(130, 125, 120), FirstWave = 25, Flying = false, Abilities = { "Tank" } },

	{ Id = "HollowStump",      Name = "Hollow Stump", Kit = "RootMonster",      World = "Grasslands", IsBoss = true, Health = 600,  Speed = 7, Damage = 40,  AttackRate = 0.5, CoinReward = 200,  Size = 3,   Color = Color3.fromRGB(120, 80, 45),  FirstWave = 10, Flying = false, Abilities = { "SummonMinions" } },
	{ Id = "ThornbackTitan",   Name = "Thornback Titan", Kit = "OrcWarlord",   World = "Grasslands", IsBoss = true, Health = 1200, Speed = 7, Damage = 80,  AttackRate = 0.5, CoinReward = 800,  Size = 4,   Color = Color3.fromRGB(50, 120, 60),  FirstWave = 60, Flying = false, Abilities = { "Thorns", "SummonMinions" } },
	{ Id = "VerdantColossus",  Name = "Verdant Colossus", Kit = "Treant",  World = "Grasslands", IsBoss = true, Health = 2500, Speed = 6, Damage = 200, AttackRate = 0.4, CoinReward = 5000, Size = 6,   Color = Color3.fromRGB(40, 200, 90),  FirstWave = 100, Flying = false, Abilities = { "Thorns", "SummonMinions", "Enrage" } },

	-- Desert
	{ Id = "DuneScuttler", Name = "Dune Scuttler", World = "Desert", IsBoss = false, Health = 80, Speed = 10, Damage = 8.5, AttackRate = 1, CoinReward = 9, Size = 1, Color = Color3.fromRGB(220, 190, 120), FirstWave = 1, Flying = false },
	{ Id = "SandJackal", Name = "Sand Jackal", World = "Desert", IsBoss = false, Health = 50, Speed = 14, Damage = 6.8, AttackRate = 1.5, CoinReward = 11, Size = 0.8, Color = Color3.fromRGB(190, 150, 90), FirstWave = 5, Flying = false },
	{ Id = "ScarabCloud", Name = "Scarab Cloud", World = "Desert", IsBoss = false, Health = 24, Speed = 12, Damage = 3.4, AttackRate = 2, CoinReward = 3.6, Size = 0.5, Color = Color3.fromRGB(60, 50, 40), FirstWave = 8, Flying = true, Abilities = { "Swarm" } },
	{ Id = "CactusSpitter", Name = "Cactus Spitter", World = "Desert", IsBoss = false, Health = 120, Speed = 8, Damage = 14, AttackRate = 0.8, CoinReward = 16, Size = 1, Color = Color3.fromRGB(90, 160, 80), FirstWave = 12, Flying = false, Abilities = { "Ranged" } },
	{ Id = "SandstoneGuard", Name = "Sandstone Guard", World = "Desert", IsBoss = false, Health = 180, Speed = 9, Damage = 12, AttackRate = 1, CoinReward = 22, Size = 1.1, Color = Color3.fromRGB(200, 150, 100), FirstWave = 18, Flying = false, Abilities = { "Shielded" } },
	{ Id = "TombBehemoth", Name = "Tomb Behemoth", World = "Desert", IsBoss = false, Health = 360, Speed = 8, Damage = 26, AttackRate = 0.7, CoinReward = 36, Size = 1.6, Color = Color3.fromRGB(170, 150, 120), FirstWave = 25, Flying = false, Abilities = { "Tank" } },
	{ Id = "BurrowingWyrm", Name = "Burrowing Wyrm", World = "Desert", IsBoss = true, Health = 1200, Speed = 7, Damage = 68, AttackRate = 0.5, CoinReward = 360, Size = 3, Color = Color3.fromRGB(200, 160, 90), FirstWave = 10, Flying = false, Abilities = { "SummonMinions" } },
	{ Id = "PharaohSentinel", Name = "Pharaoh Sentinel", World = "Desert", IsBoss = true, Health = 2400, Speed = 7, Damage = 140, AttackRate = 0.5, CoinReward = 1400, Size = 4, Color = Color3.fromRGB(230, 190, 60), FirstWave = 60, Flying = false, Abilities = { "Thorns", "SummonMinions" } },
	{ Id = "SunscorchedSphinx", Name = "Sunscorched Sphinx", World = "Desert", IsBoss = true, Health = 5000, Speed = 6, Damage = 340, AttackRate = 0.4, CoinReward = 9000, Size = 6, Color = Color3.fromRGB(255, 170, 40), FirstWave = 100, Flying = false, Abilities = { "Thorns", "SummonMinions", "Enrage" } },

	-- Snow
	{ Id = "FrostCrawler", Name = "Frost Crawler", World = "Snow", IsBoss = false, Health = 160, Speed = 10, Damage = 14, AttackRate = 1, CoinReward = 16, Size = 1, Color = Color3.fromRGB(170, 210, 240), FirstWave = 1, Flying = false },
	{ Id = "IcicleDasher", Name = "Icicle Dasher", World = "Snow", IsBoss = false, Health = 100, Speed = 15, Damage = 12, AttackRate = 1.5, CoinReward = 19, Size = 0.8, Color = Color3.fromRGB(200, 230, 255), FirstWave = 5, Flying = false },
	{ Id = "FlurrySprites", Name = "Flurry Sprites", World = "Snow", IsBoss = false, Health = 48, Speed = 12, Damage = 5.8, AttackRate = 2, CoinReward = 6.4, Size = 0.5, Color = Color3.fromRGB(230, 245, 255), FirstWave = 8, Flying = true, Abilities = { "Swarm" } },
	{ Id = "SleetSlinger", Name = "Sleet Slinger", World = "Snow", IsBoss = false, Health = 240, Speed = 8, Damage = 23, AttackRate = 0.8, CoinReward = 29, Size = 1, Color = Color3.fromRGB(120, 160, 210), FirstWave = 12, Flying = false, Abilities = { "Ranged" } },
	{ Id = "GlacierShell", Name = "Glacier Shell", World = "Snow", IsBoss = false, Health = 360, Speed = 9, Damage = 20, AttackRate = 1, CoinReward = 38, Size = 1.1, Color = Color3.fromRGB(150, 210, 230), FirstWave = 18, Flying = false, Abilities = { "Shielded" } },
	{ Id = "RimeOgre", Name = "Rime Ogre", World = "Snow", IsBoss = false, Health = 720, Speed = 8, Damage = 44, AttackRate = 0.7, CoinReward = 64, Size = 1.6, Color = Color3.fromRGB(200, 215, 235), FirstWave = 25, Flying = false, Abilities = { "Tank" } },
	{ Id = "FrostmawAlpha", Name = "Frostmaw Alpha", World = "Snow", IsBoss = true, Health = 2400, Speed = 7, Damage = 120, AttackRate = 0.5, CoinReward = 640, Size = 3, Color = Color3.fromRGB(180, 220, 250), FirstWave = 10, Flying = false, Abilities = { "SummonMinions" } },
	{ Id = "BlizzardWarden", Name = "Blizzard Warden", World = "Snow", IsBoss = true, Health = 4800, Speed = 7, Damage = 230, AttackRate = 0.5, CoinReward = 2600, Size = 4, Color = Color3.fromRGB(140, 190, 240), FirstWave = 60, Flying = false, Abilities = { "Thorns", "SummonMinions" } },
	{ Id = "GlacialLeviathan", Name = "Glacial Leviathan", World = "Snow", IsBoss = true, Health = 10000, Speed = 6, Damage = 580, AttackRate = 0.4, CoinReward = 16000, Size = 6, Color = Color3.fromRGB(90, 170, 255), FirstWave = 100, Flying = false, Abilities = { "Thorns", "SummonMinions", "Enrage" } },

	-- Swamp
	{ Id = "BogLurker", Name = "Bog Lurker", World = "Swamp", IsBoss = false, Health = 280, Speed = 10, Damage = 19, AttackRate = 1, CoinReward = 29, Size = 1, Color = Color3.fromRGB(80, 100, 60), FirstWave = 1, Flying = false },
	{ Id = "MireLeech", Name = "Mire Leech", World = "Swamp", IsBoss = false, Health = 180, Speed = 15, Damage = 16, AttackRate = 1.5, CoinReward = 35, Size = 0.8, Color = Color3.fromRGB(90, 60, 70), FirstWave = 5, Flying = false },
	{ Id = "MarshMidges", Name = "Marsh Midges", World = "Swamp", IsBoss = false, Health = 84, Speed = 12, Damage = 7.8, AttackRate = 2, CoinReward = 12, Size = 0.5, Color = Color3.fromRGB(120, 130, 70), FirstWave = 8, Flying = true, Abilities = { "Swarm" } },
	{ Id = "SporeSprayer", Name = "Spore Sprayer", World = "Swamp", IsBoss = false, Health = 420, Speed = 8, Damage = 31, AttackRate = 0.8, CoinReward = 52, Size = 1, Color = Color3.fromRGB(150, 190, 90), FirstWave = 12, Flying = false, Abilities = { "Ranged" } },
	{ Id = "PeatTurtle", Name = "Peat Turtle", World = "Swamp", IsBoss = false, Health = 630, Speed = 9, Damage = 27, AttackRate = 1, CoinReward = 70, Size = 1.1, Color = Color3.fromRGB(90, 80, 50), FirstWave = 18, Flying = false, Abilities = { "Shielded" } },
	{ Id = "MudHulk", Name = "Mud Hulk", World = "Swamp", IsBoss = false, Health = 1300, Speed = 8, Damage = 59, AttackRate = 0.7, CoinReward = 120, Size = 1.6, Color = Color3.fromRGB(100, 80, 55), FirstWave = 25, Flying = false, Abilities = { "Tank" } },
	{ Id = "RottingWillow", Name = "Rotting Willow", World = "Swamp", IsBoss = true, Health = 4200, Speed = 7, Damage = 160, AttackRate = 0.5, CoinReward = 1200, Size = 3, Color = Color3.fromRGB(80, 90, 50), FirstWave = 10, Flying = false, Abilities = { "SummonMinions" } },
	{ Id = "FenHydra", Name = "Fen Hydra", World = "Swamp", IsBoss = true, Health = 8400, Speed = 7, Damage = 312, AttackRate = 0.5, CoinReward = 4600, Size = 4, Color = Color3.fromRGB(60, 120, 70), FirstWave = 60, Flying = false, Abilities = { "Thorns", "SummonMinions" } },
	{ Id = "HeartOfTheBog", Name = "Heart of the Bog", World = "Swamp", IsBoss = true, Health = 18000, Speed = 6, Damage = 784, AttackRate = 0.4, CoinReward = 29000, Size = 6, Color = Color3.fromRGB(120, 200, 90), FirstWave = 100, Flying = false, Abilities = { "Thorns", "SummonMinions", "Enrage" } },

	-- Volcano
	{ Id = "CinderImp", Name = "Cinder Imp", World = "Volcano", IsBoss = false, Health = 336, Speed = 10, Damage = 21, AttackRate = 1, CoinReward = 15, Size = 1, Color = Color3.fromRGB(200, 80, 40), FirstWave = 1, Flying = false },
	{ Id = "MagmaHound", Name = "Magma Hound", World = "Volcano", IsBoss = false, Health = 210, Speed = 15, Damage = 17, AttackRate = 1.5, CoinReward = 18, Size = 0.8, Color = Color3.fromRGB(230, 110, 30), FirstWave = 5, Flying = false },
	{ Id = "AshWisps", Name = "Ash Wisps", World = "Volcano", IsBoss = false, Health = 98, Speed = 12, Damage = 8, AttackRate = 2, CoinReward = 6, Size = 0.5, Color = Color3.fromRGB(90, 85, 85), FirstWave = 8, Flying = true, Abilities = { "Swarm" } },
	{ Id = "EmberHurler", Name = "Ember Hurler", World = "Volcano", IsBoss = false, Health = 503, Speed = 8, Damage = 33, AttackRate = 0.8, CoinReward = 27, Size = 1, Color = Color3.fromRGB(255, 140, 40), FirstWave = 12, Flying = false, Abilities = { "Ranged" } },
	{ Id = "ObsidianPlate", Name = "Obsidian Plate", World = "Volcano", IsBoss = false, Health = 770, Speed = 9, Damage = 29, AttackRate = 1, CoinReward = 36, Size = 1.1, Color = Color3.fromRGB(40, 35, 50), FirstWave = 18, Flying = false, Abilities = { "Shielded" } },
	{ Id = "BasaltJuggernaut", Name = "Basalt Juggernaut", World = "Volcano", IsBoss = false, Health = 1540, Speed = 8, Damage = 65, AttackRate = 0.7, CoinReward = 60, Size = 1.6, Color = Color3.fromRGB(70, 60, 60), FirstWave = 25, Flying = false, Abilities = { "Tank" } },
	{ Id = "MagmaSerpent", Name = "Magma Serpent", World = "Volcano", IsBoss = true, Health = 5040, Speed = 7, Damage = 170, AttackRate = 0.5, CoinReward = 600, Size = 3, Color = Color3.fromRGB(255, 100, 30), FirstWave = 10, Flying = false, Abilities = { "SummonMinions" } },
	{ Id = "CalderaTyrant", Name = "Caldera Tyrant", World = "Volcano", IsBoss = true, Health = 9800, Speed = 7, Damage = 335, AttackRate = 0.5, CoinReward = 2400, Size = 4, Color = Color3.fromRGB(170, 50, 30), FirstWave = 60, Flying = false, Abilities = { "Thorns", "SummonMinions" } },
	{ Id = "InfernoTitan", Name = "Inferno Titan", World = "Volcano", IsBoss = true, Health = 21000, Speed = 6, Damage = 850, AttackRate = 0.4, CoinReward = 15000, Size = 6, Color = Color3.fromRGB(255, 70, 20), FirstWave = 100, Flying = false, Abilities = { "Thorns", "SummonMinions", "Enrage" } },

	-- OceanIslands
	{ Id = "TideCrab", Name = "Tide Crab", World = "OceanIslands", IsBoss = false, Health = 480, Speed = 10, Damage = 24, AttackRate = 1, CoinReward = 27, Size = 1, Color = Color3.fromRGB(230, 110, 90), FirstWave = 1, Flying = false },
	{ Id = "ReefDarter", Name = "Reef Darter", World = "OceanIslands", IsBoss = false, Health = 300, Speed = 15, Damage = 19, AttackRate = 1.5, CoinReward = 33, Size = 0.8, Color = Color3.fromRGB(80, 190, 200), FirstWave = 5, Flying = false },
	{ Id = "StormPetrels", Name = "Storm Petrels", World = "OceanIslands", IsBoss = false, Health = 144, Speed = 12, Damage = 9, AttackRate = 2, CoinReward = 10, Size = 0.5, Color = Color3.fromRGB(200, 210, 220), FirstWave = 8, Flying = true, Abilities = { "Swarm" } },
	{ Id = "InkSpitter", Name = "Ink Spitter", World = "OceanIslands", IsBoss = false, Health = 720, Speed = 8, Damage = 38, AttackRate = 0.8, CoinReward = 48, Size = 1, Color = Color3.fromRGB(90, 70, 140), FirstWave = 12, Flying = false, Abilities = { "Ranged" } },
	{ Id = "BarnacleBulwark", Name = "Barnacle Bulwark", World = "OceanIslands", IsBoss = false, Health = 1080, Speed = 9, Damage = 34, AttackRate = 1, CoinReward = 66, Size = 1.1, Color = Color3.fromRGB(150, 160, 150), FirstWave = 18, Flying = false, Abilities = { "Shielded" } },
	{ Id = "SeaBrute", Name = "Sea Brute", World = "OceanIslands", IsBoss = false, Health = 2160, Speed = 8, Damage = 73, AttackRate = 0.7, CoinReward = 108, Size = 1.6, Color = Color3.fromRGB(60, 120, 150), FirstWave = 25, Flying = false, Abilities = { "Tank" } },
	{ Id = "DeepwaterMaw", Name = "Deepwater Maw", World = "OceanIslands", IsBoss = true, Health = 7200, Speed = 7, Damage = 196, AttackRate = 0.5, CoinReward = 1080, Size = 3, Color = Color3.fromRGB(40, 100, 150), FirstWave = 10, Flying = false, Abilities = { "SummonMinions" } },
	{ Id = "CoralColossus", Name = "Coral Colossus", World = "OceanIslands", IsBoss = true, Health = 14400, Speed = 7, Damage = 385, AttackRate = 0.5, CoinReward = 4200, Size = 4, Color = Color3.fromRGB(240, 120, 140), FirstWave = 60, Flying = false, Abilities = { "Thorns", "SummonMinions" } },
	{ Id = "TideLeviathan", Name = "Tide Leviathan", World = "OceanIslands", IsBoss = true, Health = 30000, Speed = 6, Damage = 979, AttackRate = 0.4, CoinReward = 27000, Size = 6, Color = Color3.fromRGB(30, 150, 210), FirstWave = 100, Flying = false, Abilities = { "Thorns", "SummonMinions", "Enrage" } },

	-- HauntedForest
	{ Id = "WispWanderer", Name = "Wisp Wanderer", World = "HauntedForest", IsBoss = false, Health = 650, Speed = 10, Damage = 30, AttackRate = 1, CoinReward = 48, Size = 1, Color = Color3.fromRGB(160, 150, 230), FirstWave = 1, Flying = false, Abilities = { "Phase" } },
	{ Id = "HollowHound", Name = "Hollow Hound", World = "HauntedForest", IsBoss = false, Health = 400, Speed = 15, Damage = 24, AttackRate = 1.5, CoinReward = 57, Size = 0.8, Color = Color3.fromRGB(90, 80, 110), FirstWave = 5, Flying = false },
	{ Id = "GloomBats", Name = "Gloom Bats", World = "HauntedForest", IsBoss = false, Health = 190, Speed = 12, Damage = 12, AttackRate = 2, CoinReward = 19, Size = 0.5, Color = Color3.fromRGB(50, 40, 70), FirstWave = 8, Flying = true, Abilities = { "Swarm" } },
	{ Id = "BansheeCaller", Name = "Banshee Caller", World = "HauntedForest", IsBoss = false, Health = 950, Speed = 8, Damage = 47, AttackRate = 0.8, CoinReward = 87, Size = 1, Color = Color3.fromRGB(200, 200, 255), FirstWave = 12, Flying = false, Abilities = { "Ranged", "Phase" } },
	{ Id = "CursedArmor", Name = "Cursed Armor", World = "HauntedForest", IsBoss = false, Health = 1450, Speed = 9, Damage = 42, AttackRate = 1, CoinReward = 114, Size = 1.1, Color = Color3.fromRGB(110, 110, 130), FirstWave = 18, Flying = false, Abilities = { "Shielded" } },
	{ Id = "GraveHulk", Name = "Grave Hulk", World = "HauntedForest", IsBoss = false, Health = 2900, Speed = 8, Damage = 90, AttackRate = 0.7, CoinReward = 192, Size = 1.6, Color = Color3.fromRGB(80, 90, 70), FirstWave = 25, Flying = false, Abilities = { "Tank" } },
	{ Id = "HollowHorseman", Name = "Hollow Horseman", World = "HauntedForest", IsBoss = true, Health = 9500, Speed = 7, Damage = 240, AttackRate = 0.5, CoinReward = 1920, Size = 3, Color = Color3.fromRGB(70, 60, 90), FirstWave = 10, Flying = false, Abilities = { "SummonMinions" } },
	{ Id = "BlackwoodWitch", Name = "Blackwood Witch", World = "HauntedForest", IsBoss = true, Health = 19000, Speed = 7, Damage = 475, AttackRate = 0.5, CoinReward = 7800, Size = 4, Color = Color3.fromRGB(110, 60, 150), FirstWave = 60, Flying = false, Abilities = { "Thorns", "SummonMinions" } },
	{ Id = "CryptSovereign", Name = "Crypt Sovereign", World = "HauntedForest", IsBoss = true, Health = 40000, Speed = 6, Damage = 1200, AttackRate = 0.4, CoinReward = 48000, Size = 6, Color = Color3.fromRGB(170, 120, 255), FirstWave = 100, Flying = false, Abilities = { "Phase", "Thorns", "SummonMinions", "Enrage" } },

	-- SkyRealm
	{ Id = "CloudstepRunner", Name = "Cloudstep Runner", World = "SkyRealm", IsBoss = false, Health = 800, Speed = 10, Damage = 40, AttackRate = 1, CoinReward = 84, Size = 1, Color = Color3.fromRGB(230, 235, 255), FirstWave = 1, Flying = false },
	{ Id = "GaleHawk", Name = "Gale Hawk", World = "SkyRealm", IsBoss = false, Health = 480, Speed = 15, Damage = 32, AttackRate = 1.5, CoinReward = 102, Size = 0.8, Color = Color3.fromRGB(200, 170, 120), FirstWave = 5, Flying = true },
	{ Id = "WispSwarm", Name = "Wisp Swarm", World = "SkyRealm", IsBoss = false, Health = 240, Speed = 12, Damage = 16, AttackRate = 2, CoinReward = 33, Size = 0.5, Color = Color3.fromRGB(255, 240, 180), FirstWave = 8, Flying = true, Abilities = { "Swarm" } },
	{ Id = "LightningCaster", Name = "Lightning Caster", World = "SkyRealm", IsBoss = false, Health = 1200, Speed = 8, Damage = 64, AttackRate = 0.8, CoinReward = 150, Size = 1, Color = Color3.fromRGB(120, 150, 255), FirstWave = 12, Flying = false, Abilities = { "Ranged" } },
	{ Id = "AegisDrone", Name = "Aegis Drone", World = "SkyRealm", IsBoss = false, Health = 1800, Speed = 9, Damage = 56, AttackRate = 1, CoinReward = 201, Size = 1.1, Color = Color3.fromRGB(190, 200, 230), FirstWave = 18, Flying = true, Abilities = { "Shielded" } },
	{ Id = "StoneGargoyle", Name = "Stone Gargoyle", World = "SkyRealm", IsBoss = false, Health = 3600, Speed = 8, Damage = 120, AttackRate = 0.7, CoinReward = 330, Size = 1.6, Color = Color3.fromRGB(150, 150, 170), FirstWave = 25, Flying = false, Abilities = { "Tank" } },
	{ Id = "StormcallerRoc", Name = "Stormcaller Roc", World = "SkyRealm", IsBoss = true, Health = 12000, Speed = 7, Damage = 320, AttackRate = 0.5, CoinReward = 3300, Size = 3, Color = Color3.fromRGB(220, 230, 255), FirstWave = 10, Flying = false, Abilities = { "SummonMinions" } },
	{ Id = "ThunderTitan", Name = "Thunder Titan", World = "SkyRealm", IsBoss = true, Health = 24000, Speed = 7, Damage = 640, AttackRate = 0.5, CoinReward = 13500, Size = 4, Color = Color3.fromRGB(120, 140, 255), FirstWave = 60, Flying = false, Abilities = { "Thorns", "SummonMinions" } },
	{ Id = "CelestialWarden", Name = "Celestial Warden", World = "SkyRealm", IsBoss = true, Health = 48000, Speed = 6, Damage = 1600, AttackRate = 0.4, CoinReward = 84000, Size = 6, Color = Color3.fromRGB(255, 240, 150), FirstWave = 100, Flying = false, Abilities = { "Thorns", "SummonMinions", "Enrage" } },

}

-- Model archetype per enemy (EnemyModels). An entry's own Look field wins over this table.
Enemies.Looks = {
	-- Grasslands
	ThistleWalker = "Thistle", DashHare = "Hare", GnatSwarm = "Swarm", SpitterToad = "Toad", ShieldBeetle = "Beetle",
	BoulderBrute = "Golem", HollowStump = "Stump", ThornbackTitan = "Thornback", VerdantColossus = "Colossus",
	-- Desert
	DuneScuttler = "Bug", SandJackal = "Quad", ScarabCloud = "Swarm", CactusSpitter = "Cactus", SandstoneGuard = "Knight",
	TombBehemoth = "Golem", BurrowingWyrm = "Serpent", PharaohSentinel = "Knight", SunscorchedSphinx = "Quad",
	-- Snow
	FrostCrawler = "Bug", IcicleDasher = "Hare", FlurrySprites = "Swarm", SleetSlinger = "Caster", GlacierShell = "Turtle",
	RimeOgre = "Golem", FrostmawAlpha = "Quad", BlizzardWarden = "Elemental", GlacialLeviathan = "Serpent",
	-- Swamp
	BogLurker = "Slime", MireLeech = "Serpent", MarshMidges = "Swarm", SporeSprayer = "Mushroom", PeatTurtle = "Turtle",
	MudHulk = "Golem", RottingWillow = "Stump", FenHydra = "Hydra", HeartOfTheBog = "Slime",
	-- Volcano
	CinderImp = "Biped", MagmaHound = "Quad", AshWisps = "Swarm", EmberHurler = "Elemental", ObsidianPlate = "Beetle",
	BasaltJuggernaut = "Golem", MagmaSerpent = "Serpent", CalderaTyrant = "Thornback", InfernoTitan = "Golem",
	-- OceanIslands
	TideCrab = "Crab", ReefDarter = "Toad", StormPetrels = "Swarm", InkSpitter = "Slime", BarnacleBulwark = "Turtle",
	SeaBrute = "Golem", DeepwaterMaw = "Serpent", CoralColossus = "Golem", TideLeviathan = "Serpent",
	-- HauntedForest
	WispWanderer = "Ghost", HollowHound = "Quad", GloomBats = "Bat", BansheeCaller = "Ghost", CursedArmor = "Knight",
	GraveHulk = "Golem", HollowHorseman = "Knight", BlackwoodWitch = "Witch", CryptSovereign = "Ghost",
	-- SkyRealm
	CloudstepRunner = "Biped", GaleHawk = "Flyer", WispSwarm = "Swarm", LightningCaster = "Caster", AegisDrone = "Elemental",
	StoneGargoyle = "Golem", StormcallerRoc = "Flyer", ThunderTitan = "Golem", CelestialWarden = "Elemental",
}

Enemies.ById = {}
for _, e in ipairs(Enemies.List) do
	e.Look = e.Look or Enemies.Looks[e.Id]
	Enemies.ById[e.Id] = e
end

return Enemies
