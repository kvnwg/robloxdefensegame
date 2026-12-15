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
	{ Id = "ThistleWalker", Name = "Goblin Raider", Kit = "VoxGoblin", World = "Grasslands", IsBoss = false, Health = 40,  Speed = 10, Damage = 5,  AttackRate = 1,   CoinReward = 5,  Size = 1,   Color = Color3.fromRGB(162, 192, 84),  FirstWave = 1,  Flying = false },
	{ Id = "DashHare",      Name = "Wild Boar", Kit = "VoxBoar",      World = "Grasslands", IsBoss = false, Health = 25,  Speed = 14, Damage = 4,  AttackRate = 1.5, CoinReward = 6,  Size = 0.8, Color = Color3.fromRGB(142, 90, 50), FirstWave = 5,  Flying = false },
	{ Id = "GnatSwarm",     Name = "Bat Swarm", Kit = "VoxBat",     World = "Grasslands", IsBoss = false, Health = 12,  Speed = 12, Damage = 2,  AttackRate = 2,   CoinReward = 2,  Size = 0.5, Color = Color3.fromRGB(173, 108, 149),    FirstWave = 8,  Flying = true,  Abilities = { "Swarm" } },
	{ Id = "SpitterToad",   Name = "Spitter Slime", Kit = "VoxSlimePink",   World = "Grasslands", IsBoss = false, Health = 60,  Speed = 8,  Damage = 8,  AttackRate = 0.8, CoinReward = 9,  Size = 1,   Color = Color3.fromRGB(230, 110, 156),  FirstWave = 12, Flying = false, Abilities = { "Ranged" } },
	{ Id = "ShieldBeetle",  Name = "Shield Beetle", Kit = "VoxRhinoBeetle",  World = "Grasslands", IsBoss = false, Health = 90,  Speed = 9,  Damage = 7,  AttackRate = 1,   CoinReward = 12, Size = 1.1, Color = Color3.fromRGB(59, 51, 84),   FirstWave = 18, Flying = false, Abilities = { "Shielded" } },
	{ Id = "BoulderBrute",  Name = "Grizzly Brute", Kit = "VoxCaveBear",  World = "Grasslands", IsBoss = false, Health = 180, Speed = 8,  Damage = 15, AttackRate = 0.7, CoinReward = 20, Size = 1.6, Color = Color3.fromRGB(140, 88, 51), FirstWave = 25, Flying = false, Abilities = { "Tank" } },

	{ Id = "HollowStump",      Name = "Elder Treant", Kit = "VoxTreant",      World = "Grasslands", IsBoss = true, Health = 600,  Speed = 7, Damage = 40,  AttackRate = 0.5, CoinReward = 200,  Size = 3,   Color = Color3.fromRGB(90, 168, 58),  FirstWave = 10, Flying = false, Abilities = { "SummonMinions" } },
	{ Id = "ThornbackTitan",   Name = "Orc Warlord", Kit = "VoxOrcWarlord",   World = "Grasslands", IsBoss = true, Health = 1200, Speed = 7, Damage = 80,  AttackRate = 0.5, CoinReward = 800,  Size = 4,   Color = Color3.fromRGB(116, 160, 106),  FirstWave = 60, Flying = false, Abilities = { "Thorns", "SummonMinions" } },
	{ Id = "VerdantColossus",  Name = "Verdant Colossus", Kit = "VoxGolem",  World = "Grasslands", IsBoss = true, Health = 2500, Speed = 6, Damage = 200, AttackRate = 0.4, CoinReward = 5000, Size = 6,   Color = Color3.fromRGB(138, 138, 128),  FirstWave = 100, Flying = false, Abilities = { "Thorns", "SummonMinions", "Enrage" } },

	-- Desert
	{ Id = "DuneScuttler", Name = "Dune Scuttler", Kit = "VoxScorpionDune", World = "Desert", IsBoss = false, Health = 80, Speed = 10, Damage = 8.5, AttackRate = 1, CoinReward = 9, Size = 1, Color = Color3.fromRGB(138, 58, 36), FirstWave = 1, Flying = false },
	{ Id = "SandJackal", Name = "Sand Jackal", Kit = "VoxWolfJackal", World = "Desert", IsBoss = false, Health = 50, Speed = 14, Damage = 6.8, AttackRate = 1.5, CoinReward = 11, Size = 0.8, Color = Color3.fromRGB(184, 112, 46), FirstWave = 5, Flying = false },
	{ Id = "ScarabCloud", Name = "Scarab Wasps", Kit = "VoxWaspScarab", World = "Desert", IsBoss = false, Health = 24, Speed = 12, Damage = 3.4, AttackRate = 2, CoinReward = 3.6, Size = 0.5, Color = Color3.fromRGB(42, 165, 140), FirstWave = 8, Flying = true, Abilities = { "Swarm" } },
	{ Id = "CactusSpitter", Name = "Tomb Archer", Kit = "VoxSkeletonArcher", World = "Desert", IsBoss = false, Health = 120, Speed = 8, Damage = 14, AttackRate = 0.8, CoinReward = 16, Size = 1, Color = Color3.fromRGB(107, 69, 41), FirstWave = 12, Flying = false, Abilities = { "Ranged" } },
	{ Id = "SandstoneGuard", Name = "Tomb Guard", Kit = "VoxSkeletonWarriorTomb", World = "Desert", IsBoss = false, Health = 180, Speed = 9, Damage = 12, AttackRate = 1, CoinReward = 22, Size = 1.1, Color = Color3.fromRGB(235, 228, 204), FirstWave = 18, Flying = false, Abilities = { "Shielded" } },
	{ Id = "TombBehemoth", Name = "Tomb Behemoth", Kit = "VoxMummyTomb", World = "Desert", IsBoss = false, Health = 360, Speed = 8, Damage = 26, AttackRate = 0.7, CoinReward = 36, Size = 1.6, Color = Color3.fromRGB(191, 184, 171), FirstWave = 25, Flying = false, Abilities = { "Tank" } },
	{ Id = "BurrowingWyrm", Name = "Emperor Scorpion", Kit = "VoxScorpionEmperor", World = "Desert", IsBoss = true, Health = 1200, Speed = 7, Damage = 68, AttackRate = 0.5, CoinReward = 360, Size = 3, Color = Color3.fromRGB(45, 42, 52), FirstWave = 10, Flying = false, Abilities = { "SummonMinions" } },
	{ Id = "PharaohSentinel", Name = "Pharaoh Sentinel", Kit = "VoxGolemPharaoh", World = "Desert", IsBoss = true, Health = 2400, Speed = 7, Damage = 140, AttackRate = 0.5, CoinReward = 1400, Size = 4, Color = Color3.fromRGB(58, 52, 68), FirstWave = 60, Flying = false, Abilities = { "Thorns", "SummonMinions" } },
	{ Id = "SunscorchedSphinx", Name = "Sunscorched Minotaur", Kit = "VoxMinotaurSun", World = "Desert", IsBoss = true, Health = 5000, Speed = 6, Damage = 340, AttackRate = 0.4, CoinReward = 9000, Size = 6, Color = Color3.fromRGB(192, 128, 58), FirstWave = 100, Flying = false, Abilities = { "Thorns", "SummonMinions", "Enrage" } },

	-- Snow
	{ Id = "FrostCrawler", Name = "Frost Crawler", Kit = "VoxSpiderFrost", World = "Snow", IsBoss = false, Health = 160, Speed = 10, Damage = 14, AttackRate = 1, CoinReward = 16, Size = 1, Color = Color3.fromRGB(44, 60, 106), FirstWave = 1, Flying = false },
	{ Id = "IcicleDasher", Name = "Icicle Dasher", Kit = "VoxWolf", World = "Snow", IsBoss = false, Health = 100, Speed = 15, Damage = 12, AttackRate = 1.5, CoinReward = 19, Size = 0.8, Color = Color3.fromRGB(169, 182, 200), FirstWave = 5, Flying = false },
	{ Id = "FlurrySprites", Name = "Flurry Sprites", Kit = "VoxFireElementalFrost", World = "Snow", IsBoss = false, Health = 48, Speed = 12, Damage = 5.8, AttackRate = 2, CoinReward = 6.4, Size = 0.5, Color = Color3.fromRGB(63, 134, 214), FirstWave = 8, Flying = true, Abilities = { "Swarm" } },
	{ Id = "SleetSlinger", Name = "Sleet Slinger", Kit = "VoxGoblinShamanFrost", World = "Snow", IsBoss = false, Health = 240, Speed = 8, Damage = 23, AttackRate = 0.8, CoinReward = 29, Size = 1, Color = Color3.fromRGB(127, 180, 220), FirstWave = 12, Flying = false, Abilities = { "Ranged" } },
	{ Id = "GlacierShell", Name = "Glacier Shell", Kit = "VoxBeetleGlacier", World = "Snow", IsBoss = false, Health = 360, Speed = 9, Damage = 20, AttackRate = 1, CoinReward = 38, Size = 1.1, Color = Color3.fromRGB(38, 56, 90), FirstWave = 18, Flying = false, Abilities = { "Shielded" } },
	{ Id = "RimeOgre", Name = "Rime Ogre", Kit = "VoxOrcFrost", World = "Snow", IsBoss = false, Health = 720, Speed = 8, Damage = 44, AttackRate = 0.7, CoinReward = 64, Size = 1.6, Color = Color3.fromRGB(124, 156, 204), FirstWave = 25, Flying = false, Abilities = { "Tank" } },
	{ Id = "FrostmawAlpha", Name = "Frostmaw Alpha", Kit = "VoxWolfFrostmaw", World = "Snow", IsBoss = true, Health = 2400, Speed = 7, Damage = 120, AttackRate = 0.5, CoinReward = 640, Size = 3, Color = Color3.fromRGB(78, 92, 130), FirstWave = 10, Flying = false, Abilities = { "SummonMinions" } },
	{ Id = "BlizzardWarden", Name = "Blizzard Warden", Kit = "VoxFrostElementalWarden", World = "Snow", IsBoss = true, Health = 4800, Speed = 7, Damage = 230, AttackRate = 0.5, CoinReward = 2600, Size = 4, Color = Color3.fromRGB(95, 158, 226), FirstWave = 60, Flying = false, Abilities = { "Thorns", "SummonMinions" } },
	{ Id = "GlacialLeviathan", Name = "Glacier Giant", Kit = "VoxGiantFrost", World = "Snow", IsBoss = true, Health = 10000, Speed = 6, Damage = 580, AttackRate = 0.4, CoinReward = 16000, Size = 6, Color = Color3.fromRGB(42, 52, 112), FirstWave = 100, Flying = false, Abilities = { "Thorns", "SummonMinions", "Enrage" } },

	-- Swamp
	{ Id = "BogLurker", Name = "Bog Lurker", Kit = "VoxZombie", World = "Swamp", IsBoss = false, Health = 280, Speed = 10, Damage = 19, AttackRate = 1, CoinReward = 29, Size = 1, Color = Color3.fromRGB(122, 179, 101), FirstWave = 1, Flying = false },
	{ Id = "MireLeech", Name = "Mire Leech", Kit = "VoxSerpentLeech", World = "Swamp", IsBoss = false, Health = 180, Speed = 15, Damage = 16, AttackRate = 1.5, CoinReward = 35, Size = 0.8, Color = Color3.fromRGB(160, 80, 138), FirstWave = 5, Flying = false },
	{ Id = "MarshMidges", Name = "Marsh Midges", Kit = "VoxWaspMidge", World = "Swamp", IsBoss = false, Health = 84, Speed = 12, Damage = 7.8, AttackRate = 2, CoinReward = 12, Size = 0.5, Color = Color3.fromRGB(156, 207, 62), FirstWave = 8, Flying = true, Abilities = { "Swarm" } },
	{ Id = "SporeSprayer", Name = "Spore Sprayer", Kit = "VoxShroomling", World = "Swamp", IsBoss = false, Health = 420, Speed = 8, Damage = 31, AttackRate = 0.8, CoinReward = 52, Size = 1, Color = Color3.fromRGB(207, 58, 53), FirstWave = 12, Flying = false, Abilities = { "Ranged" } },
	{ Id = "PeatTurtle", Name = "Bog Beetle", Kit = "VoxBeetleBog", World = "Swamp", IsBoss = false, Health = 630, Speed = 9, Damage = 27, AttackRate = 1, CoinReward = 70, Size = 1.1, Color = Color3.fromRGB(54, 54, 42), FirstWave = 18, Flying = false, Abilities = { "Shielded" } },
	{ Id = "MudHulk", Name = "Mud Hulk", Kit = "VoxSlimeMud", World = "Swamp", IsBoss = false, Health = 1300, Speed = 8, Damage = 59, AttackRate = 0.7, CoinReward = 120, Size = 1.6, Color = Color3.fromRGB(138, 138, 62), FirstWave = 25, Flying = false, Abilities = { "Tank" } },
	{ Id = "RottingWillow", Name = "Rotting Willow", Kit = "VoxTreantWillow", World = "Swamp", IsBoss = true, Health = 4200, Speed = 7, Damage = 160, AttackRate = 0.5, CoinReward = 1200, Size = 3, Color = Color3.fromRGB(126, 148, 100), FirstWave = 10, Flying = false, Abilities = { "SummonMinions" } },
	{ Id = "FenHydra", Name = "Mire Queen", Kit = "VoxHiveQueenMire", World = "Swamp", IsBoss = true, Health = 8400, Speed = 7, Damage = 312, AttackRate = 0.5, CoinReward = 4600, Size = 4, Color = Color3.fromRGB(35, 42, 28), FirstWave = 60, Flying = false, Abilities = { "Thorns", "SummonMinions" } },
	{ Id = "HeartOfTheBog", Name = "Heart of the Bog", Kit = "VoxSlimeKingBog", World = "Swamp", IsBoss = true, Health = 18000, Speed = 6, Damage = 784, AttackRate = 0.4, CoinReward = 29000, Size = 6, Color = Color3.fromRGB(124, 196, 68), FirstWave = 100, Flying = false, Abilities = { "Thorns", "SummonMinions", "Enrage" } },

	-- Volcano
	{ Id = "CinderImp", Name = "Cinder Imp", Kit = "VoxImp", World = "Volcano", IsBoss = false, Health = 336, Speed = 10, Damage = 21, AttackRate = 1, CoinReward = 15, Size = 1, Color = Color3.fromRGB(214, 90, 64), FirstWave = 1, Flying = false },
	{ Id = "MagmaHound", Name = "Magma Hound", Kit = "VoxHellhound", World = "Volcano", IsBoss = false, Health = 210, Speed = 15, Damage = 17, AttackRate = 1.5, CoinReward = 18, Size = 0.8, Color = Color3.fromRGB(72, 67, 94), FirstWave = 5, Flying = false },
	{ Id = "AshWisps", Name = "Ember Wisps", Kit = "VoxFireElemental", World = "Volcano", IsBoss = false, Health = 98, Speed = 12, Damage = 8, AttackRate = 2, CoinReward = 6, Size = 0.5, Color = Color3.fromRGB(212, 75, 42), FirstWave = 8, Flying = true, Abilities = { "Swarm" } },
	{ Id = "EmberHurler", Name = "Ember Hurler", Kit = "VoxSlimeMagma", World = "Volcano", IsBoss = false, Health = 503, Speed = 8, Damage = 33, AttackRate = 0.8, CoinReward = 27, Size = 1, Color = Color3.fromRGB(203, 75, 63), FirstWave = 12, Flying = false, Abilities = { "Ranged" } },
	{ Id = "ObsidianPlate", Name = "Fire Ant Soldier", Kit = "VoxAntSoldier", World = "Volcano", IsBoss = false, Health = 770, Speed = 9, Damage = 29, AttackRate = 1, CoinReward = 36, Size = 1.1, Color = Color3.fromRGB(224, 80, 47), FirstWave = 18, Flying = false, Abilities = { "Shielded" } },
	{ Id = "BasaltJuggernaut", Name = "Basalt Juggernaut", Kit = "VoxBoarMagma", World = "Volcano", IsBoss = false, Health = 1540, Speed = 8, Damage = 65, AttackRate = 0.7, CoinReward = 60, Size = 1.6, Color = Color3.fromRGB(128, 119, 117), FirstWave = 25, Flying = false, Abilities = { "Tank" } },
	{ Id = "MagmaSerpent", Name = "Magma Drake", Kit = "VoxDragon", World = "Volcano", IsBoss = true, Health = 5040, Speed = 7, Damage = 170, AttackRate = 0.5, CoinReward = 600, Size = 3, Color = Color3.fromRGB(216, 69, 42), FirstWave = 10, Flying = false, Abilities = { "SummonMinions" } },
	{ Id = "CalderaTyrant", Name = "Caldera Tyrant", Kit = "VoxDemonLord", World = "Volcano", IsBoss = true, Health = 9800, Speed = 7, Damage = 335, AttackRate = 0.5, CoinReward = 2400, Size = 4, Color = Color3.fromRGB(217, 84, 44), FirstWave = 60, Flying = false, Abilities = { "Thorns", "SummonMinions" } },
	{ Id = "InfernoTitan", Name = "Inferno Titan", Kit = "VoxMagmaTitan", World = "Volcano", IsBoss = true, Health = 21000, Speed = 6, Damage = 850, AttackRate = 0.4, CoinReward = 15000, Size = 6, Color = Color3.fromRGB(74, 72, 71), FirstWave = 100, Flying = false, Abilities = { "Thorns", "SummonMinions", "Enrage" } },

	-- OceanIslands
	{ Id = "TideCrab", Name = "Tide Crab", Kit = "VoxCrab", World = "OceanIslands", IsBoss = false, Health = 480, Speed = 10, Damage = 24, AttackRate = 1, CoinReward = 27, Size = 1, Color = Color3.fromRGB(226, 89, 58), FirstWave = 1, Flying = false },
	{ Id = "ReefDarter", Name = "Reef Darter", Kit = "VoxFishfolk", World = "OceanIslands", IsBoss = false, Health = 300, Speed = 15, Damage = 19, AttackRate = 1.5, CoinReward = 33, Size = 0.8, Color = Color3.fromRGB(75, 155, 226), FirstWave = 5, Flying = false },
	{ Id = "StormPetrels", Name = "Drift Jellies", Kit = "VoxJellyfish", World = "OceanIslands", IsBoss = false, Health = 144, Speed = 12, Damage = 9, AttackRate = 2, CoinReward = 10, Size = 0.5, Color = Color3.fromRGB(224, 103, 154), FirstWave = 8, Flying = true, Abilities = { "Swarm" } },
	{ Id = "InkSpitter", Name = "Ink Spitter", Kit = "VoxOctopusInk", World = "OceanIslands", IsBoss = false, Health = 720, Speed = 8, Damage = 38, AttackRate = 0.8, CoinReward = 48, Size = 1, Color = Color3.fromRGB(122, 72, 176), FirstWave = 12, Flying = false, Abilities = { "Ranged" } },
	{ Id = "BarnacleBulwark", Name = "Barnacle Bulwark", Kit = "VoxMimicSunken", World = "OceanIslands", IsBoss = false, Health = 1080, Speed = 9, Damage = 34, AttackRate = 1, CoinReward = 66, Size = 1.1, Color = Color3.fromRGB(85, 116, 114), FirstWave = 18, Flying = false, Abilities = { "Shielded" } },
	{ Id = "SeaBrute", Name = "Sea Brute", Kit = "VoxOrcSea", World = "OceanIslands", IsBoss = false, Health = 2160, Speed = 8, Damage = 73, AttackRate = 0.7, CoinReward = 108, Size = 1.6, Color = Color3.fromRGB(58, 156, 148), FirstWave = 25, Flying = false, Abilities = { "Tank" } },
	{ Id = "DeepwaterMaw", Name = "Deepwater Maw", Kit = "VoxSerpentSea", World = "OceanIslands", IsBoss = true, Health = 7200, Speed = 7, Damage = 196, AttackRate = 0.5, CoinReward = 1080, Size = 3, Color = Color3.fromRGB(42, 138, 184), FirstWave = 10, Flying = false, Abilities = { "SummonMinions" } },
	{ Id = "CoralColossus", Name = "Coral Colossus", Kit = "VoxCrabCoral", World = "OceanIslands", IsBoss = true, Health = 14400, Speed = 7, Damage = 385, AttackRate = 0.5, CoinReward = 4200, Size = 4, Color = Color3.fromRGB(242, 96, 122), FirstWave = 60, Flying = false, Abilities = { "Thorns", "SummonMinions" } },
	{ Id = "TideLeviathan", Name = "Tide Leviathan", Kit = "VoxKraken", World = "OceanIslands", IsBoss = true, Health = 30000, Speed = 6, Damage = 979, AttackRate = 0.4, CoinReward = 27000, Size = 6, Color = Color3.fromRGB(106, 72, 108), FirstWave = 100, Flying = false, Abilities = { "Thorns", "SummonMinions", "Enrage" } },

	-- HauntedForest
	{ Id = "WispWanderer", Name = "Wisp Wanderer", Kit = "VoxGhost", World = "HauntedForest", IsBoss = false, Health = 650, Speed = 10, Damage = 30, AttackRate = 1, CoinReward = 48, Size = 1, Color = Color3.fromRGB(221, 240, 247), FirstWave = 1, Flying = false, Abilities = { "Phase" } },
	{ Id = "HollowHound", Name = "Hollow Hound", Kit = "VoxBoneHound", World = "HauntedForest", IsBoss = false, Health = 400, Speed = 15, Damage = 24, AttackRate = 1.5, CoinReward = 57, Size = 0.8, Color = Color3.fromRGB(236, 230, 210), FirstWave = 5, Flying = false },
	{ Id = "GloomBats", Name = "Gloom Bats", Kit = "VoxBatGloom", World = "HauntedForest", IsBoss = false, Health = 190, Speed = 12, Damage = 12, AttackRate = 2, CoinReward = 19, Size = 0.5, Color = Color3.fromRGB(154, 106, 208), FirstWave = 8, Flying = true, Abilities = { "Swarm" } },
	{ Id = "BansheeCaller", Name = "Banshee Caller", Kit = "VoxWraithBanshee", World = "HauntedForest", IsBoss = false, Health = 950, Speed = 8, Damage = 47, AttackRate = 0.8, CoinReward = 87, Size = 1, Color = Color3.fromRGB(168, 152, 208), FirstWave = 12, Flying = false, Abilities = { "Ranged", "Phase" } },
	{ Id = "CursedArmor", Name = "Cursed Armor", Kit = "VoxLivingArmor", World = "HauntedForest", IsBoss = false, Health = 1450, Speed = 9, Damage = 42, AttackRate = 1, CoinReward = 114, Size = 1.1, Color = Color3.fromRGB(154, 163, 178), FirstWave = 18, Flying = false, Abilities = { "Shielded" } },
	{ Id = "GraveHulk", Name = "Grave Hulk", Kit = "VoxPudgeDemon", World = "HauntedForest", IsBoss = false, Health = 2900, Speed = 8, Damage = 90, AttackRate = 0.7, CoinReward = 192, Size = 1.6, Color = Color3.fromRGB(139, 82, 204), FirstWave = 25, Flying = false, Abilities = { "Tank" } },
	{ Id = "HollowHorseman", Name = "Dread Knight", Kit = "VoxDreadKnightHollow", World = "HauntedForest", IsBoss = true, Health = 9500, Speed = 7, Damage = 240, AttackRate = 0.5, CoinReward = 1920, Size = 3, Color = Color3.fromRGB(104, 112, 138), FirstWave = 10, Flying = false, Abilities = { "SummonMinions" } },
	{ Id = "BlackwoodWitch", Name = "Blackwood Scarecrow", Kit = "VoxScarecrowHaunted", World = "HauntedForest", IsBoss = true, Health = 19000, Speed = 7, Damage = 475, AttackRate = 0.5, CoinReward = 7800, Size = 4, Color = Color3.fromRGB(74, 46, 106), FirstWave = 60, Flying = false, Abilities = { "Thorns", "SummonMinions" } },
	{ Id = "CryptSovereign", Name = "Crypt Sovereign", Kit = "VoxLich", World = "HauntedForest", IsBoss = true, Health = 40000, Speed = 6, Damage = 1200, AttackRate = 0.4, CoinReward = 48000, Size = 6, Color = Color3.fromRGB(122, 63, 176), FirstWave = 100, Flying = false, Abilities = { "Phase", "Thorns", "SummonMinions", "Enrage" } },

	-- SkyRealm
	{ Id = "CloudstepRunner", Name = "Cloud Slime", Kit = "VoxSlimeBlue", World = "SkyRealm", IsBoss = false, Health = 800, Speed = 10, Damage = 40, AttackRate = 1, CoinReward = 84, Size = 1, Color = Color3.fromRGB(90, 171, 230), FirstWave = 1, Flying = false },
	{ Id = "GaleHawk", Name = "Gale Bat", Kit = "VoxBatGale", World = "SkyRealm", IsBoss = false, Health = 480, Speed = 15, Damage = 32, AttackRate = 1.5, CoinReward = 102, Size = 0.8, Color = Color3.fromRGB(74, 116, 184), FirstWave = 5, Flying = true },
	{ Id = "WispSwarm", Name = "Wisp Swarm", Kit = "VoxGhostSun", World = "SkyRealm", IsBoss = false, Health = 240, Speed = 12, Damage = 16, AttackRate = 2, CoinReward = 33, Size = 0.5, Color = Color3.fromRGB(255, 194, 58), FirstWave = 8, Flying = true, Abilities = { "Swarm" } },
	{ Id = "LightningCaster", Name = "Lightning Caster", Kit = "VoxStormElemental", World = "SkyRealm", IsBoss = false, Health = 1200, Speed = 8, Damage = 64, AttackRate = 0.8, CoinReward = 150, Size = 1, Color = Color3.fromRGB(139, 145, 154), FirstWave = 12, Flying = false, Abilities = { "Ranged" } },
	{ Id = "AegisDrone", Name = "Aegis Gazer", Kit = "VoxGazer", World = "SkyRealm", IsBoss = false, Health = 1800, Speed = 9, Damage = 56, AttackRate = 1, CoinReward = 201, Size = 1.1, Color = Color3.fromRGB(239, 233, 218), FirstWave = 18, Flying = true, Abilities = { "Shielded" } },
	{ Id = "StoneGargoyle", Name = "Stone Gargoyle", Kit = "VoxGargoyle", World = "SkyRealm", IsBoss = false, Health = 3600, Speed = 8, Damage = 120, AttackRate = 0.7, CoinReward = 330, Size = 1.6, Color = Color3.fromRGB(139, 137, 125), FirstWave = 25, Flying = false, Abilities = { "Tank" } },
	{ Id = "StormcallerRoc", Name = "Stormcaller Drake", Kit = "VoxDragonStorm", World = "SkyRealm", IsBoss = true, Health = 12000, Speed = 7, Damage = 320, AttackRate = 0.5, CoinReward = 3300, Size = 3, Color = Color3.fromRGB(78, 94, 138), FirstWave = 10, Flying = false, Abilities = { "SummonMinions" } },
	{ Id = "ThunderTitan", Name = "Thunder Titan", Kit = "VoxGiantStorm", World = "SkyRealm", IsBoss = true, Health = 24000, Speed = 7, Damage = 640, AttackRate = 0.5, CoinReward = 13500, Size = 4, Color = Color3.fromRGB(224, 176, 64), FirstWave = 60, Flying = false, Abilities = { "Thorns", "SummonMinions" } },
	{ Id = "CelestialWarden", Name = "Celestial Warden", Kit = "VoxGolemCelestial", World = "SkyRealm", IsBoss = true, Health = 48000, Speed = 6, Damage = 1600, AttackRate = 0.4, CoinReward = 84000, Size = 6, Color = Color3.fromRGB(232, 228, 244), FirstWave = 100, Flying = false, Abilities = { "Thorns", "SummonMinions", "Enrage" } },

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
