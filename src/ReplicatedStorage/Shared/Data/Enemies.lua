-- Enemies: keyed by Id (and List). Stats are for wave 1; the world's Waves.HealthGrowthPerWave scales Health.
-- Id, Name, World, IsBoss, Health, Speed (studs/sec), Damage (per hit to Core/structures),
-- AttackRate (hits/sec), CoinReward, Size (scale), Color, FirstWave, Flying, Abilities (optional strings).
local Enemies = {}

Enemies.List = {
	{ Id = "ThistleWalker", Name = "Thistle Walker", World = "Grasslands", IsBoss = false, Health = 40,  Speed = 10, Damage = 5,  AttackRate = 1,   CoinReward = 5,  Size = 1,   Color = Color3.fromRGB(110, 170, 70),  FirstWave = 1,  Flying = false },
	{ Id = "DashHare",      Name = "Dash Hare",      World = "Grasslands", IsBoss = false, Health = 25,  Speed = 14, Damage = 4,  AttackRate = 1.5, CoinReward = 6,  Size = 0.8, Color = Color3.fromRGB(200, 170, 120), FirstWave = 5,  Flying = false },
	{ Id = "GnatSwarm",     Name = "Gnat Swarm",     World = "Grasslands", IsBoss = false, Health = 12,  Speed = 12, Damage = 2,  AttackRate = 2,   CoinReward = 2,  Size = 0.5, Color = Color3.fromRGB(80, 80, 60),    FirstWave = 8,  Flying = true,  Abilities = { "Swarm" } },
	{ Id = "SpitterToad",   Name = "Spitter Toad",   World = "Grasslands", IsBoss = false, Health = 60,  Speed = 8,  Damage = 8,  AttackRate = 0.8, CoinReward = 9,  Size = 1,   Color = Color3.fromRGB(70, 150, 120),  FirstWave = 12, Flying = false, Abilities = { "Ranged" } },
	{ Id = "ShieldBeetle",  Name = "Shield Beetle",  World = "Grasslands", IsBoss = false, Health = 90,  Speed = 9,  Damage = 7,  AttackRate = 1,   CoinReward = 12, Size = 1.1, Color = Color3.fromRGB(60, 90, 160),   FirstWave = 18, Flying = false, Abilities = { "Shielded" } },
	{ Id = "BoulderBrute",  Name = "Boulder Brute",  World = "Grasslands", IsBoss = false, Health = 180, Speed = 8,  Damage = 15, AttackRate = 0.7, CoinReward = 20, Size = 1.6, Color = Color3.fromRGB(130, 125, 120), FirstWave = 25, Flying = false, Abilities = { "Tank" } },

	{ Id = "HollowStump",      Name = "Hollow Stump",      World = "Grasslands", IsBoss = true, Health = 600,  Speed = 7, Damage = 40,  AttackRate = 0.5, CoinReward = 200,  Size = 3,   Color = Color3.fromRGB(120, 80, 45),  FirstWave = 10, Flying = false, Abilities = { "SummonMinions" } },
	{ Id = "ThornbackTitan",   Name = "Thornback Titan",   World = "Grasslands", IsBoss = true, Health = 1200, Speed = 7, Damage = 80,  AttackRate = 0.5, CoinReward = 800,  Size = 4,   Color = Color3.fromRGB(50, 120, 60),  FirstWave = 60, Flying = false, Abilities = { "Thorns", "SummonMinions" } },
	{ Id = "VerdantColossus",  Name = "Verdant Colossus",  World = "Grasslands", IsBoss = true, Health = 2500, Speed = 6, Damage = 200, AttackRate = 0.4, CoinReward = 5000, Size = 6,   Color = Color3.fromRGB(40, 200, 90),  FirstWave = 100, Flying = false, Abilities = { "Thorns", "SummonMinions", "Enrage" } },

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
	{ Id = "BogLurker", Name = "Bog Lurker", World = "Swamp", IsBoss = false, Health = 280, Speed = 10, Damage = 24, AttackRate = 1, CoinReward = 29, Size = 1, Color = Color3.fromRGB(80, 100, 60), FirstWave = 1, Flying = false },
	{ Id = "MireLeech", Name = "Mire Leech", World = "Swamp", IsBoss = false, Health = 180, Speed = 15, Damage = 20, AttackRate = 1.5, CoinReward = 35, Size = 0.8, Color = Color3.fromRGB(90, 60, 70), FirstWave = 5, Flying = false },
	{ Id = "MarshMidges", Name = "Marsh Midges", World = "Swamp", IsBoss = false, Health = 84, Speed = 12, Damage = 9.8, AttackRate = 2, CoinReward = 12, Size = 0.5, Color = Color3.fromRGB(120, 130, 70), FirstWave = 8, Flying = true, Abilities = { "Swarm" } },
	{ Id = "SporeSprayer", Name = "Spore Sprayer", World = "Swamp", IsBoss = false, Health = 420, Speed = 8, Damage = 39, AttackRate = 0.8, CoinReward = 52, Size = 1, Color = Color3.fromRGB(150, 190, 90), FirstWave = 12, Flying = false, Abilities = { "Ranged" } },
	{ Id = "PeatTurtle", Name = "Peat Turtle", World = "Swamp", IsBoss = false, Health = 630, Speed = 9, Damage = 34, AttackRate = 1, CoinReward = 70, Size = 1.1, Color = Color3.fromRGB(90, 80, 50), FirstWave = 18, Flying = false, Abilities = { "Shielded" } },
	{ Id = "MudHulk", Name = "Mud Hulk", World = "Swamp", IsBoss = false, Health = 1300, Speed = 8, Damage = 74, AttackRate = 0.7, CoinReward = 120, Size = 1.6, Color = Color3.fromRGB(100, 80, 55), FirstWave = 25, Flying = false, Abilities = { "Tank" } },
	{ Id = "RottingWillow", Name = "Rotting Willow", World = "Swamp", IsBoss = true, Health = 4200, Speed = 7, Damage = 200, AttackRate = 0.5, CoinReward = 1200, Size = 3, Color = Color3.fromRGB(80, 90, 50), FirstWave = 10, Flying = false, Abilities = { "SummonMinions" } },
	{ Id = "FenHydra", Name = "Fen Hydra", World = "Swamp", IsBoss = true, Health = 8400, Speed = 7, Damage = 390, AttackRate = 0.5, CoinReward = 4600, Size = 4, Color = Color3.fromRGB(60, 120, 70), FirstWave = 60, Flying = false, Abilities = { "Thorns", "SummonMinions" } },
	{ Id = "HeartOfTheBog", Name = "Heart of the Bog", World = "Swamp", IsBoss = true, Health = 18000, Speed = 6, Damage = 980, AttackRate = 0.4, CoinReward = 29000, Size = 6, Color = Color3.fromRGB(120, 200, 90), FirstWave = 100, Flying = false, Abilities = { "Thorns", "SummonMinions", "Enrage" } },

	-- Volcano
	{ Id = "CinderImp", Name = "Cinder Imp", World = "Volcano", IsBoss = false, Health = 480, Speed = 10, Damage = 42, AttackRate = 1, CoinReward = 50, Size = 1, Color = Color3.fromRGB(200, 80, 40), FirstWave = 1, Flying = false },
	{ Id = "MagmaHound", Name = "Magma Hound", World = "Volcano", IsBoss = false, Health = 300, Speed = 15, Damage = 34, AttackRate = 1.5, CoinReward = 60, Size = 0.8, Color = Color3.fromRGB(230, 110, 30), FirstWave = 5, Flying = false },
	{ Id = "AshWisps", Name = "Ash Wisps", World = "Volcano", IsBoss = false, Health = 140, Speed = 12, Damage = 17, AttackRate = 2, CoinReward = 20, Size = 0.5, Color = Color3.fromRGB(90, 85, 85), FirstWave = 8, Flying = true, Abilities = { "Swarm" } },
	{ Id = "EmberHurler", Name = "Ember Hurler", World = "Volcano", IsBoss = false, Health = 720, Speed = 8, Damage = 67, AttackRate = 0.8, CoinReward = 90, Size = 1, Color = Color3.fromRGB(255, 140, 40), FirstWave = 12, Flying = false, Abilities = { "Ranged" } },
	{ Id = "ObsidianPlate", Name = "Obsidian Plate", World = "Volcano", IsBoss = false, Health = 1100, Speed = 9, Damage = 59, AttackRate = 1, CoinReward = 120, Size = 1.1, Color = Color3.fromRGB(40, 35, 50), FirstWave = 18, Flying = false, Abilities = { "Shielded" } },
	{ Id = "BasaltJuggernaut", Name = "Basalt Juggernaut", World = "Volcano", IsBoss = false, Health = 2200, Speed = 8, Damage = 130, AttackRate = 0.7, CoinReward = 200, Size = 1.6, Color = Color3.fromRGB(70, 60, 60), FirstWave = 25, Flying = false, Abilities = { "Tank" } },
	{ Id = "MagmaSerpent", Name = "Magma Serpent", World = "Volcano", IsBoss = true, Health = 7200, Speed = 7, Damage = 340, AttackRate = 0.5, CoinReward = 2000, Size = 3, Color = Color3.fromRGB(255, 100, 30), FirstWave = 10, Flying = false, Abilities = { "SummonMinions" } },
	{ Id = "CalderaTyrant", Name = "Caldera Tyrant", World = "Volcano", IsBoss = true, Health = 14000, Speed = 7, Damage = 670, AttackRate = 0.5, CoinReward = 8000, Size = 4, Color = Color3.fromRGB(170, 50, 30), FirstWave = 60, Flying = false, Abilities = { "Thorns", "SummonMinions" } },
	{ Id = "InfernoTitan", Name = "Inferno Titan", World = "Volcano", IsBoss = true, Health = 30000, Speed = 6, Damage = 1700, AttackRate = 0.4, CoinReward = 50000, Size = 6, Color = Color3.fromRGB(255, 70, 20), FirstWave = 100, Flying = false, Abilities = { "Thorns", "SummonMinions", "Enrage" } },

	-- OceanIslands
	{ Id = "TideCrab", Name = "Tide Crab", World = "OceanIslands", IsBoss = false, Health = 800, Speed = 10, Damage = 70, AttackRate = 1, CoinReward = 90, Size = 1, Color = Color3.fromRGB(230, 110, 90), FirstWave = 1, Flying = false },
	{ Id = "ReefDarter", Name = "Reef Darter", World = "OceanIslands", IsBoss = false, Health = 500, Speed = 15, Damage = 56, AttackRate = 1.5, CoinReward = 110, Size = 0.8, Color = Color3.fromRGB(80, 190, 200), FirstWave = 5, Flying = false },
	{ Id = "StormPetrels", Name = "Storm Petrels", World = "OceanIslands", IsBoss = false, Health = 240, Speed = 12, Damage = 28, AttackRate = 2, CoinReward = 36, Size = 0.5, Color = Color3.fromRGB(200, 210, 220), FirstWave = 8, Flying = true, Abilities = { "Swarm" } },
	{ Id = "InkSpitter", Name = "Ink Spitter", World = "OceanIslands", IsBoss = false, Health = 1200, Speed = 8, Damage = 110, AttackRate = 0.8, CoinReward = 160, Size = 1, Color = Color3.fromRGB(90, 70, 140), FirstWave = 12, Flying = false, Abilities = { "Ranged" } },
	{ Id = "BarnacleBulwark", Name = "Barnacle Bulwark", World = "OceanIslands", IsBoss = false, Health = 1800, Speed = 9, Damage = 98, AttackRate = 1, CoinReward = 220, Size = 1.1, Color = Color3.fromRGB(150, 160, 150), FirstWave = 18, Flying = false, Abilities = { "Shielded" } },
	{ Id = "SeaBrute", Name = "Sea Brute", World = "OceanIslands", IsBoss = false, Health = 3600, Speed = 8, Damage = 210, AttackRate = 0.7, CoinReward = 360, Size = 1.6, Color = Color3.fromRGB(60, 120, 150), FirstWave = 25, Flying = false, Abilities = { "Tank" } },
	{ Id = "DeepwaterMaw", Name = "Deepwater Maw", World = "OceanIslands", IsBoss = true, Health = 12000, Speed = 7, Damage = 560, AttackRate = 0.5, CoinReward = 3600, Size = 3, Color = Color3.fromRGB(40, 100, 150), FirstWave = 10, Flying = false, Abilities = { "SummonMinions" } },
	{ Id = "CoralColossus", Name = "Coral Colossus", World = "OceanIslands", IsBoss = true, Health = 24000, Speed = 7, Damage = 1100, AttackRate = 0.5, CoinReward = 14000, Size = 4, Color = Color3.fromRGB(240, 120, 140), FirstWave = 60, Flying = false, Abilities = { "Thorns", "SummonMinions" } },
	{ Id = "TideLeviathan", Name = "Tide Leviathan", World = "OceanIslands", IsBoss = true, Health = 50000, Speed = 6, Damage = 2800, AttackRate = 0.4, CoinReward = 90000, Size = 6, Color = Color3.fromRGB(30, 150, 210), FirstWave = 100, Flying = false, Abilities = { "Thorns", "SummonMinions", "Enrage" } },

	-- HauntedForest
	{ Id = "WispWanderer", Name = "Wisp Wanderer", World = "HauntedForest", IsBoss = false, Health = 1300, Speed = 10, Damage = 120, AttackRate = 1, CoinReward = 160, Size = 1, Color = Color3.fromRGB(160, 150, 230), FirstWave = 1, Flying = false, Abilities = { "Phase" } },
	{ Id = "HollowHound", Name = "Hollow Hound", World = "HauntedForest", IsBoss = false, Health = 800, Speed = 15, Damage = 96, AttackRate = 1.5, CoinReward = 190, Size = 0.8, Color = Color3.fromRGB(90, 80, 110), FirstWave = 5, Flying = false },
	{ Id = "GloomBats", Name = "Gloom Bats", World = "HauntedForest", IsBoss = false, Health = 380, Speed = 12, Damage = 48, AttackRate = 2, CoinReward = 64, Size = 0.5, Color = Color3.fromRGB(50, 40, 70), FirstWave = 8, Flying = true, Abilities = { "Swarm" } },
	{ Id = "BansheeCaller", Name = "Banshee Caller", World = "HauntedForest", IsBoss = false, Health = 1900, Speed = 8, Damage = 190, AttackRate = 0.8, CoinReward = 290, Size = 1, Color = Color3.fromRGB(200, 200, 255), FirstWave = 12, Flying = false, Abilities = { "Ranged", "Phase" } },
	{ Id = "CursedArmor", Name = "Cursed Armor", World = "HauntedForest", IsBoss = false, Health = 2900, Speed = 9, Damage = 170, AttackRate = 1, CoinReward = 380, Size = 1.1, Color = Color3.fromRGB(110, 110, 130), FirstWave = 18, Flying = false, Abilities = { "Shielded" } },
	{ Id = "GraveHulk", Name = "Grave Hulk", World = "HauntedForest", IsBoss = false, Health = 5800, Speed = 8, Damage = 360, AttackRate = 0.7, CoinReward = 640, Size = 1.6, Color = Color3.fromRGB(80, 90, 70), FirstWave = 25, Flying = false, Abilities = { "Tank" } },
	{ Id = "HollowHorseman", Name = "Hollow Horseman", World = "HauntedForest", IsBoss = true, Health = 19000, Speed = 7, Damage = 960, AttackRate = 0.5, CoinReward = 6400, Size = 3, Color = Color3.fromRGB(70, 60, 90), FirstWave = 10, Flying = false, Abilities = { "SummonMinions" } },
	{ Id = "BlackwoodWitch", Name = "Blackwood Witch", World = "HauntedForest", IsBoss = true, Health = 38000, Speed = 7, Damage = 1900, AttackRate = 0.5, CoinReward = 26000, Size = 4, Color = Color3.fromRGB(110, 60, 150), FirstWave = 60, Flying = false, Abilities = { "Thorns", "SummonMinions" } },
	{ Id = "CryptSovereign", Name = "Crypt Sovereign", World = "HauntedForest", IsBoss = true, Health = 80000, Speed = 6, Damage = 4800, AttackRate = 0.4, CoinReward = 160000, Size = 6, Color = Color3.fromRGB(170, 120, 255), FirstWave = 100, Flying = false, Abilities = { "Phase", "Thorns", "SummonMinions", "Enrage" } },

	-- SkyRealm
	{ Id = "CloudstepRunner", Name = "Cloudstep Runner", World = "SkyRealm", IsBoss = false, Health = 2000, Speed = 10, Damage = 200, AttackRate = 1, CoinReward = 280, Size = 1, Color = Color3.fromRGB(230, 235, 255), FirstWave = 1, Flying = false },
	{ Id = "GaleHawk", Name = "Gale Hawk", World = "SkyRealm", IsBoss = false, Health = 1200, Speed = 15, Damage = 160, AttackRate = 1.5, CoinReward = 340, Size = 0.8, Color = Color3.fromRGB(200, 170, 120), FirstWave = 5, Flying = true },
	{ Id = "WispSwarm", Name = "Wisp Swarm", World = "SkyRealm", IsBoss = false, Health = 600, Speed = 12, Damage = 80, AttackRate = 2, CoinReward = 110, Size = 0.5, Color = Color3.fromRGB(255, 240, 180), FirstWave = 8, Flying = true, Abilities = { "Swarm" } },
	{ Id = "LightningCaster", Name = "Lightning Caster", World = "SkyRealm", IsBoss = false, Health = 3000, Speed = 8, Damage = 320, AttackRate = 0.8, CoinReward = 500, Size = 1, Color = Color3.fromRGB(120, 150, 255), FirstWave = 12, Flying = false, Abilities = { "Ranged" } },
	{ Id = "AegisDrone", Name = "Aegis Drone", World = "SkyRealm", IsBoss = false, Health = 4500, Speed = 9, Damage = 280, AttackRate = 1, CoinReward = 670, Size = 1.1, Color = Color3.fromRGB(190, 200, 230), FirstWave = 18, Flying = true, Abilities = { "Shielded" } },
	{ Id = "StoneGargoyle", Name = "Stone Gargoyle", World = "SkyRealm", IsBoss = false, Health = 9000, Speed = 8, Damage = 600, AttackRate = 0.7, CoinReward = 1100, Size = 1.6, Color = Color3.fromRGB(150, 150, 170), FirstWave = 25, Flying = false, Abilities = { "Tank" } },
	{ Id = "StormcallerRoc", Name = "Stormcaller Roc", World = "SkyRealm", IsBoss = true, Health = 30000, Speed = 7, Damage = 1600, AttackRate = 0.5, CoinReward = 11000, Size = 3, Color = Color3.fromRGB(220, 230, 255), FirstWave = 10, Flying = false, Abilities = { "SummonMinions" } },
	{ Id = "ThunderTitan", Name = "Thunder Titan", World = "SkyRealm", IsBoss = true, Health = 60000, Speed = 7, Damage = 3200, AttackRate = 0.5, CoinReward = 45000, Size = 4, Color = Color3.fromRGB(120, 140, 255), FirstWave = 60, Flying = false, Abilities = { "Thorns", "SummonMinions" } },
	{ Id = "CelestialWarden", Name = "Celestial Warden", World = "SkyRealm", IsBoss = true, Health = 120000, Speed = 6, Damage = 8000, AttackRate = 0.4, CoinReward = 280000, Size = 6, Color = Color3.fromRGB(255, 240, 150), FirstWave = 100, Flying = false, Abilities = { "Thorns", "SummonMinions", "Enrage" } },

}

Enemies.ById = {}
for _, e in ipairs(Enemies.List) do Enemies.ById[e.Id] = e end

return Enemies
