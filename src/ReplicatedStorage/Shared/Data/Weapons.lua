--[[
Weapons data. Array ordered from most common to rarest.
Tier is derived from Chance (1 in N) via Rarities.FromChance. Chance must be >= 2 to be rollable.
Fields: Id, Name, Category, Chance, World (nil = every world, number = exclusive to that world), Description, Color (model main color),
Kind (Melee|Ranged), Stats = { Damage, AttackRate (attacks/sec), Range (melee 5-10, ranged 40-120 studs) },
Ranged: ProjectileSpeed (studs/sec), optional Splash (radius). Melee: optional Knockback (studs, negative pulls in), Cleave (true = hits all in arc).
Stats are fixed numbers (about base * Chance^0.45) so older items become obsolete.
]]

return {
	{
		Id = "WoodenClub", Name = "Wooden Club", Category = "Weapon", Chance = 2, World = nil,
		Description = "A big knobbly stick for whacking.",
		Color = Color3.fromRGB(160, 110, 60),
		Kind = "Melee", Stats = { Damage = 16, AttackRate = 1.5, Range = 6 },
	},
	{
		Id = "PebbleSling", Name = "Pebble Sling", Category = "Weapon", Chance = 6, World = nil,
		Description = "A stretchy sling that flings pebbles.",
		Color = Color3.fromRGB(190, 170, 140),
		Kind = "Ranged", Stats = { Damage = 18, AttackRate = 1.8, Range = 50 },
		ProjectileSpeed = 80,
	},
	{
		Id = "RustBlade", Name = "Rust Blade", Category = "Weapon", Chance = 7.5, World = nil,
		Description = "An old sword with a lot of chunky charm.",
		Color = Color3.fromRGB(180, 110, 70),
		Kind = "Melee", Stats = { Damage = 27, AttackRate = 1.6, Range = 7 },
		Knockback = 2,
	},
	{
		Id = "HuntersShortbow", Name = "Hunter's Shortbow", Category = "Weapon", Chance = 18, World = nil,
		Description = "A reliable bow for steady shots.",
		Color = Color3.fromRGB(140, 90, 50),
		Kind = "Ranged", Stats = { Damage = 37, AttackRate = 1.4, Range = 70 },
		ProjectileSpeed = 120,
	},
	{
		Id = "CloverCutterScythe", Name = "Clovercutter Scythe", Category = "Weapon", Chance = 45, World = 1,
		Description = "A grassland scythe that mows down whole crowds.",
		Color = Color3.fromRGB(90, 200, 90),
		Kind = "Melee", Stats = { Damage = 72, AttackRate = 1, Range = 8 },
		Cleave = true,
	},
	{
		Id = "EmberCrossbow", Name = "Ember Crossbow", Category = "Weapon", Chance = 6200, World = nil,
		Description = "Fires burning bolts that explode on hit.",
		Color = Color3.fromRGB(255, 120, 40),
		Kind = "Ranged", Stats = { Damage = 920, AttackRate = 0.8, Range = 90 },
		ProjectileSpeed = 150,
		Splash = 8,
	},
	{
		Id = "ThunderHammer", Name = "Thunder Hammer", Category = "Weapon", Chance = 410000, World = nil,
		Description = "Every swing sends enemies flying.",
		Color = Color3.fromRGB(100, 140, 255),
		Kind = "Melee", Stats = { Damage = 6700, AttackRate = 0.8, Range = 8 },
		Knockback = 10,
	},
	{
		Id = "VoltageRifle", Name = "Voltage Rifle", Category = "Weapon", Chance = 360000000, World = nil,
		Description = "A humming rifle with rapid electric shots.",
		Color = Color3.fromRGB(255, 240, 80),
		Kind = "Ranged", Stats = { Damage = 71000, AttackRate = 3, Range = 110 },
		ProjectileSpeed = 300,
	},
	{
		Id = "GravityGlaive", Name = "Gravity Glaive", Category = "Weapon", Chance = 840000000000, World = nil,
		Description = "A bladed ring that pulls foes in and slices them.",
		Color = Color3.fromRGB(150, 90, 220),
		Kind = "Melee", Stats = { Damage = 3700000, AttackRate = 1.4, Range = 10 },
		Knockback = -4,
		Cleave = true,
	},
	{
		Id = "NovaLauncher", Name = "Nova Launcher", Category = "Weapon", Chance = 2.7e+17, World = nil,
		Description = "Launches miniature suns that scorch the battlefield.",
		Color = Color3.fromRGB(255, 150, 230),
		Kind = "Ranged", Stats = { Damage = 2100000000, AttackRate = 0.7, Range = 120 },
		ProjectileSpeed = 200,
		Splash = 25,
	},
	-- World-exclusive weapons (worlds 2-8)
	{
		Id = "DuneScimitar", Name = "Dune Scimitar", Category = "Weapon", Chance = 2200, World = 2,
		Description = "A curved blade that whips up sand with every slash.",
		Color = Color3.fromRGB(235, 200, 120),
		Kind = "Melee", Stats = { Damage = 410, AttackRate = 1.8, Range = 7 },
		Knockback = 2,
	},
	{
		Id = "IcicleJavelin", Name = "Icicle Javelin", Category = "Weapon", Chance = 85000, World = 3,
		Description = "Throwable ice spears that fly far and true.",
		Color = Color3.fromRGB(180, 230, 255),
		Kind = "Ranged", Stats = { Damage = 2100, AttackRate = 1.1, Range = 80 },
		ProjectileSpeed = 140,
	},
	{
		Id = "MireMace", Name = "Mire Mace", Category = "Weapon", Chance = 30000, World = 4,
		Description = "A mud-caked mace that slams enemies back.",
		Color = Color3.fromRGB(110, 100, 60),
		Kind = "Melee", Stats = { Damage = 1300, AttackRate = 1, Range = 8 },
		Knockback = 6,
	},
	{
		Id = "CinderCannon", Name = "Cinder Cannon", Category = "Weapon", Chance = 120000000, World = 5,
		Description = "A hand cannon that launches glowing cinders.",
		Color = Color3.fromRGB(255, 120, 40),
		Kind = "Ranged", Stats = { Damage = 56000, AttackRate = 0.7, Range = 100 },
		ProjectileSpeed = 160,
		Splash = 12,
	},
	{
		Id = "TridentOfTides", Name = "Trident of Tides", Category = "Weapon", Chance = 80000000000, World = 6,
		Description = "Sweeps a wave of water through whole crowds.",
		Color = Color3.fromRGB(60, 170, 220),
		Kind = "Melee", Stats = { Damage = 1000000, AttackRate = 1.2, Range = 9 },
		Cleave = true,
	},
	{
		Id = "Wraithbow", Name = "Wraithbow", Category = "Weapon", Chance = 40000000000000, World = 7,
		Description = "A spectral bow with arrows that fly nearly forever.",
		Color = Color3.fromRGB(170, 140, 255),
		Kind = "Ranged", Stats = { Damage = 17000000, AttackRate = 1.5, Range = 110 },
		ProjectileSpeed = 260,
	},
	{
		Id = "StormcallerStaff", Name = "Stormcaller Staff", Category = "Weapon", Chance = 3e+18, World = 8,
		Description = "Calls lightning bolts down on the battlefield.",
		Color = Color3.fromRGB(140, 170, 255),
		Kind = "Ranged", Stats = { Damage = 2700000000, AttackRate = 1, Range = 120 },
		ProjectileSpeed = 320,
		Splash = 15,
	},

}
