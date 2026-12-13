--[[
Turrets data. Array ordered from most common to rarest.
Tier is derived from Chance (1 in N) via Rarities.FromChance. Chance must be >= 2 to be rollable.
Fields: Id, Name, Category, Chance, World (nil = every world, number = exclusive to that world), Description, Color (model main color),
Stats = { Damage, FireRate (shots/sec), Range (studs), Health }, Targeting (First|Closest|Strongest), Projectile (Bullet|Arrow|Cannonball|Laser|Rocket|Lightning|Beam|Frost),
Splash (radius studs, 0 = single target), Mounts (Ground|Roof|Wall), optional Slow = { Factor, Duration } and Chains (lightning jumps).
Stats are fixed numbers (about base * Chance^0.45) so older items become obsolete.
]]

return {
	{
		Id = "PebbleShooter", Name = "Pebble Shooter", Category = "Turret", Chance = 3, World = nil,
		Description = "A chunky tube that spits rocks quickly.",
		Color = Color3.fromRGB(150, 150, 150),
		Stats = { Damage = 11, FireRate = 2, Range = 30, Health = 160 },
		Targeting = "First", Projectile = "Bullet", Splash = 0, Mounts = { "Ground", "Roof", "Wall" },
	},
	{
		Id = "AcornCannon", Name = "Acorn Cannon", Category = "Turret", Chance = 5, World = nil,
		Description = "Lobs heavy acorns that burst on impact.",
		Color = Color3.fromRGB(150, 100, 50),
		Stats = { Damage = 29, FireRate = 0.6, Range = 35, Health = 210 },
		Targeting = "Closest", Projectile = "Cannonball", Splash = 6, Mounts = { "Ground" },
	},
	{
		Id = "TwigBow", Name = "Twig Bow", Category = "Turret", Chance = 8, World = nil,
		Description = "A simple bow strung between two branches.",
		Color = Color3.fromRGB(200, 160, 90),
		Stats = { Damage = 25, FireRate = 1.2, Range = 45, Health = 250 },
		Targeting = "First", Projectile = "Arrow", Splash = 0, Mounts = { "Ground", "Roof", "Wall" },
	},
	{
		Id = "CloverSlinger", Name = "Clover Slinger", Category = "Turret", Chance = 25, World = 1,
		Description = "A grassland slingshot that flings lucky clover bombs.",
		Color = Color3.fromRGB(80, 200, 80),
		Stats = { Damage = 47, FireRate = 1.5, Range = 40, Health = 430 },
		Targeting = "Closest", Projectile = "Bullet", Splash = 0, Mounts = { "Ground", "Roof" },
	},
	{
		Id = "FrostBloom", Name = "Frost Bloom", Category = "Turret", Chance = 60, World = nil,
		Description = "An icy flower that slows everything it touches.",
		Color = Color3.fromRGB(130, 220, 255),
		Stats = { Damage = 38, FireRate = 0.8, Range = 35, Health = 630 },
		Targeting = "Closest", Projectile = "Frost", Splash = 0, Mounts = { "Ground", "Roof", "Wall" },
		Slow = { Factor = 0.5, Duration = 2 },
	},
	{
		Id = "SparkCoil", Name = "Spark Coil", Category = "Turret", Chance = 1500, World = nil,
		Description = "Arcs of lightning jump between foes.",
		Color = Color3.fromRGB(255, 230, 60),
		Stats = { Damage = 210, FireRate = 1, Range = 40, Health = 2700 },
		Targeting = "Closest", Projectile = "Lightning", Splash = 0, Mounts = { "Ground", "Roof" },
		Chains = 3,
	},
	{
		Id = "HawkEyeSniper", Name = "Hawkeye Sniper", Category = "Turret", Chance = 240000, World = nil,
		Description = "Long-range laser that picks off the toughest enemy.",
		Color = Color3.fromRGB(255, 80, 80),
		Stats = { Damage = 7900, FireRate = 0.4, Range = 80, Health = 26000 },
		Targeting = "Strongest", Projectile = "Laser", Splash = 0, Mounts = { "Ground", "Roof" },
	},
	{
		Id = "MortarMaw", Name = "Mortar Maw", Category = "Turret", Chance = 75000000, World = nil,
		Description = "A hungry mortar that blasts huge craters.",
		Color = Color3.fromRGB(110, 70, 160),
		Stats = { Damage = 87000, FireRate = 0.5, Range = 60, Health = 350000 },
		Targeting = "Closest", Projectile = "Rocket", Splash = 12, Mounts = { "Ground" },
	},
	{
		Id = "StormSpire", Name = "Storm Spire", Category = "Turret", Chance = 33000000000, World = nil,
		Description = "Calls a chain of thunder across the whole wave.",
		Color = Color3.fromRGB(90, 120, 255),
		Stats = { Damage = 540000, FireRate = 1.5, Range = 55, Health = 5400000 },
		Targeting = "Strongest", Projectile = "Lightning", Splash = 0, Mounts = { "Ground", "Roof" },
		Chains = 6,
	},
	{
		Id = "SingularityPrism", Name = "Singularity Prism", Category = "Turret", Chance = 4.2e+22, World = nil,
		Description = "A floating prism that fires a beam of pure ending.",
		Color = Color3.fromRGB(255, 120, 255),
		Stats = { Damage = 150000000000, FireRate = 4, Range = 80, Health = 1500000000000 },
		Targeting = "Strongest", Projectile = "Beam", Splash = 20, Mounts = { "Ground", "Roof", "Wall" },
	},
	-- World-exclusive turrets (worlds 2-8)
	{
		Id = "ScorpionStinger", Name = "Scorpion Stinger", Category = "Turret", Chance = 150, World = 2,
		Description = "A desert crossbow with a venomous tail that snaps at foes.",
		Color = Color3.fromRGB(210, 170, 90),
		Stats = { Damage = 83, FireRate = 1.2, Range = 45, Health = 950 },
		Targeting = "Closest", Projectile = "Arrow", Splash = 0, Mounts = { "Ground", "Roof", "Wall" },
	},
	{
		Id = "IcicleLauncher", Name = "Icicle Launcher", Category = "Turret", Chance = 900, World = 3,
		Description = "Fires frozen spears that chill what they hit.",
		Color = Color3.fromRGB(150, 220, 255),
		Stats = { Damage = 190, FireRate = 1, Range = 45, Health = 2100 },
		Targeting = "Closest", Projectile = "Frost", Splash = 0, Mounts = { "Ground", "Roof" },
		Slow = { Factor = 0.6, Duration = 2.5 },
	},
	{
		Id = "BogBlaster", Name = "Bog Blaster", Category = "Turret", Chance = 14000, World = 4,
		Description = "Lobs globs of swamp gas that burst into sticky clouds.",
		Color = Color3.fromRGB(100, 140, 70),
		Stats = { Damage = 690, FireRate = 0.7, Range = 40, Health = 7300 },
		Targeting = "Closest", Projectile = "Cannonball", Splash = 8, Mounts = { "Ground" },
	},
	{
		Id = "MagmaMortar", Name = "Magma Mortar", Category = "Turret", Chance = 3.5e+6, World = 5,
		Description = "Hurls blobs of molten rock that splash widely.",
		Color = Color3.fromRGB(255, 110, 30),
		Stats = { Damage = 8300, FireRate = 0.6, Range = 55, Health = 88000 },
		Targeting = "Closest", Projectile = "Rocket", Splash = 14, Mounts = { "Ground" },
	},
	{
		Id = "TidalHarpoon", Name = "Tidal Harpoon", Category = "Turret", Chance = 2e+9, World = 6,
		Description = "A huge harpoon gun that skewers the toughest target.",
		Color = Color3.fromRGB(50, 150, 200),
		Stats = { Damage = 140000, FireRate = 0.9, Range = 75, Health = 1500000 },
		Targeting = "Strongest", Projectile = "Arrow", Splash = 0, Mounts = { "Ground", "Roof" },
	},
	{
		Id = "SoulfireBrazier", Name = "Soulfire Brazier", Category = "Turret", Chance = 6e+12, World = 7,
		Description = "A haunted brazier that sears enemies with ghostly flame.",
		Color = Color3.fromRGB(150, 110, 255),
		Stats = { Damage = 4400000, FireRate = 2, Range = 55, Health = 56000000 },
		Targeting = "Closest", Projectile = "Beam", Splash = 0, Mounts = { "Ground", "Roof", "Wall" },
	},
	{
		Id = "CyclonePiercer", Name = "Cyclone Piercer", Category = "Turret", Chance = 1e+16, World = 8,
		Description = "A whirling storm spire that tracks flying enemies with ease.",
		Color = Color3.fromRGB(190, 215, 255),
		Stats = { Damage = 130000000, FireRate = 1.5, Range = 70, Health = 1600000000 },
		Targeting = "Strongest", Projectile = "Lightning", Splash = 0, Mounts = { "Ground", "Roof" },
		Chains = 5,
	},
}
