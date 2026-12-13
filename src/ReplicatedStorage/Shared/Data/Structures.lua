--[[
Structures data. Array ordered from most common to rarest.
Tier is derived from Chance (1 in N) via Rarities.FromChance. Chance must be >= 2 to be rollable.
Fields: Id, Name, Category, Chance, World (nil = every world, number = exclusive to that world), Description, Color (model main color),
Kind (Wall|Barricade|Room|Mine|Platform|Lantern), Stats = { Health, AttractRadius, Regen, [Damage, BlastRadius for Mines] }, Footprint (Vector3 studs),
Shelter (Room only, protects from weather), Snap (Room/Platform snap to neighbors), TurretSlots = { Roof, Wall } (Room only),
Height (Platform, raised deck height), LightRadius (Lantern).
Stats are fixed numbers (about base * Chance^0.45) so older items become obsolete.
]]

return {
	{
		Id = "WoodenFence", Name = "Wooden Fence", Category = "Structure", Chance = 2.5, World = nil,
		Description = "A low fence that distracts nearby enemies.",
		Color = Color3.fromRGB(190, 140, 80),
		Kind = "Wall", Stats = { Health = 180, AttractRadius = 15, Regen = 0 },
		Footprint = Vector3.new(8, 4, 1), Shelter = false, Snap = false,
	},
	{
		Id = "TimberShack", Name = "Timber Shack", Category = "Structure", Chance = 4, World = nil,
		Description = "A cozy little room with space for a turret on top.",
		Color = Color3.fromRGB(170, 110, 60),
		Kind = "Room", Stats = { Health = 370, AttractRadius = 0, Regen = 0 },
		Footprint = Vector3.new(12, 8, 12), Shelter = true, Snap = true,
		TurretSlots = { Roof = 1, Wall = 2 },
	},
	{
		Id = "SpikeMine", Name = "Spike Mine", Category = "Structure", Chance = 9, World = nil,
		Description = "Hidden spikes that pop when stepped on.",
		Color = Color3.fromRGB(200, 60, 60),
		Kind = "Mine", Stats = { Health = 1, AttractRadius = 0, Regen = 0, Damage = 54, BlastRadius = 8 },
		Footprint = Vector3.new(3, 1, 3), Shelter = false, Snap = false,
	},
	{
		Id = "HayBaleBarricade", Name = "Hay Bale Barricade", Category = "Structure", Chance = 35, World = 1,
		Description = "A grassland barricade that enemies love to chew on.",
		Color = Color3.fromRGB(240, 210, 90),
		Kind = "Barricade", Stats = { Health = 1200, AttractRadius = 30, Regen = 0 },
		Footprint = Vector3.new(6, 3, 3), Shelter = false, Snap = false,
	},
	{
		Id = "StoneKeep", Name = "Stone Keep", Category = "Structure", Chance = 85, World = nil,
		Description = "A sturdy stone room with plenty of turret spots.",
		Color = Color3.fromRGB(140, 140, 150),
		Kind = "Room", Stats = { Health = 2400, AttractRadius = 0, Regen = 0 },
		Footprint = Vector3.new(16, 10, 16), Shelter = true, Snap = true,
		TurretSlots = { Roof = 2, Wall = 4 },
	},
	{
		Id = "StiltPlatform", Name = "Stilt Platform", Category = "Structure", Chance = 3200, World = nil,
		Description = "A raised deck that keeps builds above swamp and flood.",
		Color = Color3.fromRGB(160, 120, 80),
		Kind = "Platform", Stats = { Health = 7600, AttractRadius = 0, Regen = 0 },
		Footprint = Vector3.new(12, 1, 12), Shelter = false, Snap = true,
		Height = 6,
	},
	{
		Id = "GlowshroomLantern", Name = "Glowshroom Lantern", Category = "Structure", Chance = 880000, World = nil,
		Description = "A giant mushroom lamp that lights up the dark.",
		Color = Color3.fromRGB(120, 255, 200),
		Kind = "Lantern", Stats = { Health = 47000, AttractRadius = 0, Regen = 0 },
		Footprint = Vector3.new(3, 8, 3), Shelter = false, Snap = false,
		LightRadius = 70,
	},
	{
		Id = "CrystalBastion", Name = "Crystal Bastion", Category = "Structure", Chance = 220000000, World = nil,
		Description = "A shimmering crystal fortress room.",
		Color = Color3.fromRGB(120, 200, 255),
		Kind = "Room", Stats = { Health = 2300000, AttractRadius = 0, Regen = 0 },
		Footprint = Vector3.new(24, 14, 24), Shelter = true, Snap = true,
		TurretSlots = { Roof = 4, Wall = 8 },
	},
	{
		Id = "SkyCitadel", Name = "Sky Citadel", Category = "Structure", Chance = 550000000000, World = nil,
		Description = "A towering cloud-stone hall with a huge roof deck.",
		Color = Color3.fromRGB(240, 240, 255),
		Kind = "Room", Stats = { Health = 120000000, AttractRadius = 0, Regen = 0 },
		Footprint = Vector3.new(32, 18, 32), Shelter = true, Snap = true,
		TurretSlots = { Roof = 6, Wall = 12 },
	},
	{
		Id = "StarforgedBulwark", Name = "Starforged Bulwark", Category = "Structure", Chance = 6e+19, World = nil,
		Description = "A wall hammered from fallen stars that heals itself.",
		Color = Color3.fromRGB(255, 200, 60),
		Kind = "Wall", Stats = { Health = 240000000000, AttractRadius = 80, Regen = 4800000000 },
		Footprint = Vector3.new(14, 8, 2), Shelter = false, Snap = false,
	},
	-- World-exclusive structures (worlds 2-8)
	{
		Id = "SandstoneBulwark", Name = "Sandstone Bulwark", Category = "Structure", Chance = 40, World = 2,
		Description = "A thick sandstone barricade that draws in desert raiders.",
		Color = Color3.fromRGB(220, 185, 120),
		Kind = "Barricade", Stats = { Health = 1300, AttractRadius = 28, Regen = 0 },
		Footprint = Vector3.new(7, 4, 3), Shelter = false, Snap = false,
	},
	{
		Id = "IceBlockFort", Name = "Ice Block Fort", Category = "Structure", Chance = 600, World = 3,
		Description = "A frozen room with turret spots; the inside stays warm.",
		Color = Color3.fromRGB(170, 225, 250),
		Kind = "Room", Stats = { Health = 5300, AttractRadius = 0, Regen = 0 },
		Footprint = Vector3.new(14, 9, 14), Shelter = true, Snap = true,
		TurretSlots = { Roof = 2, Wall = 3 },
	},
	{
		Id = "CypressRaft", Name = "Cypress Raft", Category = "Structure", Chance = 1500, World = 4,
		Description = "A raised log deck that keeps builds above the muck.",
		Color = Color3.fromRGB(120, 100, 60),
		Kind = "Platform", Stats = { Health = 6700, AttractRadius = 0, Regen = 0 },
		Footprint = Vector3.new(14, 1, 14), Shelter = false, Snap = true,
		Height = 8,
	},
	{
		Id = "ObsidianSpikeWall", Name = "Obsidian Spike Wall", Category = "Structure", Chance = 200000, World = 5,
		Description = "A jagged volcanic wall that lures enemies into its spikes.",
		Color = Color3.fromRGB(50, 40, 60),
		Kind = "Wall", Stats = { Health = 73000, AttractRadius = 40, Regen = 0 },
		Footprint = Vector3.new(12, 7, 2), Shelter = false, Snap = false,
	},
	{
		Id = "CoralReefHold", Name = "Coral Reef Hold", Category = "Structure", Chance = 40000000, World = 6,
		Description = "A living coral fortress room, built high above the tide.",
		Color = Color3.fromRGB(240, 130, 150),
		Kind = "Room", Stats = { Health = 790000, AttractRadius = 0, Regen = 0 },
		Footprint = Vector3.new(20, 12, 20), Shelter = true, Snap = true,
		TurretSlots = { Roof = 3, Wall = 6 },
	},
	{
		Id = "SpiritLantern", Name = "Spirit Lantern", Category = "Structure", Chance = 500000000, World = 7,
		Description = "A ghostly lantern whose glow keeps your turrets seeing in the dark.",
		Color = Color3.fromRGB(190, 160, 255),
		Kind = "Lantern", Stats = { Health = 1200000, AttractRadius = 0, Regen = 0 },
		Footprint = Vector3.new(3, 8, 3), Shelter = false, Snap = false,
		LightRadius = 35,
	},
	{
		Id = "ThunderheadBarricade", Name = "Thunderhead Barricade", Category = "Structure", Chance = 500000000000000, World = 8,
		Description = "A crackling cloud wall that mends itself and pulls in foes.",
		Color = Color3.fromRGB(225, 235, 255),
		Kind = "Barricade", Stats = { Health = 1200000000, AttractRadius = 90, Regen = 19000000 },
		Footprint = Vector3.new(10, 6, 3), Shelter = false, Snap = false,
	},

}
