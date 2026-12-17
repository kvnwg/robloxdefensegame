--[[
Barracks (user request 2026-12-16, "Add the Barracks"): a structure that trains little soldiers. They march out of its
door, gather at a rally point in front of it, fight the ground monsters that come near and die; each fallen soldier is
trained again after a while. Rarer barracks are bigger and train more and stronger soldiers with better gear, and
monsters stop to fight them, so a barracks holds a line. Everything here is tuning; the logic is in
Util.BarracksMath (numbers), Util.BarracksModels (the building), Services.SoldierModels (the soldiers),
Services.BarracksService (training, fighting, the monsters' side) and Controllers.SoldierController (animation, bars).

Items: structures of Kind "Barracks" (ItemCatalog loads Items like the Structures list). Stats.Health is the building's
health (about HealthK x Chance^0.45, between walls and platforms); the soldiers' damage, attack rate and engage radius
are filled in by BarracksMath.Apply from the tier rows below. A barracks counts toward the structure cap, stands on the
ground (it is never stacked and nothing stacks on it), has no turret slots, blocks monsters and snaps flush to walls
keeping its door facing the way the player turned it (PlacementRules.Snap).
]]

local Barracks = {}

-- One row per rarity tier (Rarities Order 1 = Common ... 10 = Infinite).
--   Soldiers   how many it keeps alive          Train   seconds to train one fallen soldier again
--   Look       the soldiers' gear (SoldierModels): Militia (spear), Footman (sword and round shield), Knight (plate,
--              plume, longsword and heater shield), Paladin (gold-trimmed plate, cape, warhammer), Champion (dark
--              crystal plate, glowing visor and greatsword)
--   Scale      soldier size within its look      Speed   walk speed (studs/s; monsters walk about 10)
--   Engage     studs from the rally point at which soldiers go for a monster (the trait Range stat scales it). Doubled
--              on 2026-12-17 (user: "barracks should have bigger range for the soldiers to walk up to enemies and fight
--              them"; was 18 for Common to 28 for Infinite)
--   Width      the building's width (studs); depth, wall and roof heights follow (Size below)
Barracks.Tiers = {
	[1]  = { Soldiers = 2, Train = 12,  Look = "Militia",  Scale = 1.0,  Speed = 13,   Engage = 36, Width = 13 },
	[2]  = { Soldiers = 2, Train = 11,  Look = "Militia",  Scale = 1.06, Speed = 13.5, Engage = 38, Width = 14 },
	[3]  = { Soldiers = 3, Train = 10,  Look = "Footman",  Scale = 1.0,  Speed = 14,   Engage = 40, Width = 15 },
	[4]  = { Soldiers = 3, Train = 9,   Look = "Footman",  Scale = 1.06, Speed = 14.5, Engage = 42, Width = 16 },
	[5]  = { Soldiers = 3, Train = 8,   Look = "Knight",   Scale = 1.0,  Speed = 15,   Engage = 44, Width = 18 },
	[6]  = { Soldiers = 4, Train = 7.5, Look = "Knight",   Scale = 1.06, Speed = 15.5, Engage = 46, Width = 20 },
	[7]  = { Soldiers = 4, Train = 7,   Look = "Paladin",  Scale = 1.0,  Speed = 16,   Engage = 48, Width = 22 },
	[8]  = { Soldiers = 4, Train = 6.5, Look = "Paladin",  Scale = 1.06, Speed = 16.5, Engage = 50, Width = 24 },
	[9]  = { Soldiers = 5, Train = 6,   Look = "Champion", Scale = 1.0,  Speed = 17,   Engage = 52, Width = 26 },
	[10] = { Soldiers = 5, Train = 5,   Look = "Champion", Scale = 1.06, Speed = 18,   Engage = 56, Width = 28 },
}

-- The building's size from its width W: depth = W x Depth, walls Wall + W x WallPerWidth high, the gabled roof (the
-- ridge runs front to back, the gable with the emblem faces front) W x Roof high, the porch in front of the door (rack
-- and training dummy) W x Porch deep (PorchMin..PorchMax studs), on a Base studs high plinth.
Barracks.Size = { Depth = 0.74, Wall = 3.4, WallPerWidth = 0.2, Roof = 0.32, Porch = 0.17, PorchMin = 2.4, PorchMax = 4.4, Base = 0.6 }

-- Squad strength. DPS of the whole squad = DpsFrac x the DPS of a single-target turret of the same Chance (D8:
-- Balance.BaseDps x Chance^Exponent x TierDpsMult, with the global FireRateMult x DamageMult buff), split over the
-- soldiers. Each soldier has SquadHealthFrac x the building's health (after mutation and trait) over the squad size.
-- Monsters hit soldiers like they hit structures (WaveMath.StructureDamage), so both live on the same scale.
Barracks.DpsFrac = 1.2 -- was 0.6 until 2026-12-17 (user: "barrack soldiers should also do more damage")
Barracks.SquadHealthFrac = 1.0
Barracks.AttackRate = 1.25          -- swings a second (Swift / Brutal / Tempest / Perfect change it; DPS follows)
Barracks.HealthK = 220              -- building health of a new item = HealthK x Chance^0.45 (the numbers below)

-- Fighting.
Barracks.Fight = {
	Reach = 1.3,             -- a soldier hits a monster within its own radius + the monster's radius + Reach
	LeashExtra = 16,         -- a soldier farther than Engage + this from the rally point gives up and walks back (was 8)
	ScanSeconds = 0.2,       -- how often a soldier picks its target
	MonsterAggro = 8,        -- a monster this close to a soldier (studs, + its own radius) stops to fight it...
	MaxEngaged = 3,          -- ...if fewer than this many monsters already fight that soldier (bosses always may)
	DropRadius = 16,         -- a monster gives up on a soldier farther away than this
	Spread = 6,              -- picking targets: studs of extra distance a monster "costs" per squad mate already on it
	Separation = 1.15,       -- soldiers keep this x their radii apart (gentle push)
	IdleRegen = 0.05,        -- a soldier not hit for RegenDelay heals this fraction of its health a second
	RegenDelay = 3,
	Radius = 1.1,            -- a soldier's radius for monsters (studs, x its look scale)
}

-- Rally point and formation: Out studs in front of the barracks' front edge, soldiers side by side RankGap apart; a
-- second rank forms RowGap further out once a rank holds RankMax (squads hold at most 5, so only in Soldier stress).
Barracks.Rally = { Out = 6, RankGap = 3.3, RankMax = 5, RowGap = 3 }

-- Training and caps (performance: every soldier is a moving model). A barracks trains one soldier at a time. A new
-- barracks sends out its first soldiers MusterSeconds apart. A player keeps at most MaxPerPlayer soldiers, the server
-- MaxPerServer, shared fairly between the players who own barracks (never less than MinPerPlayer each); a barracks
-- that can't train because of a cap shows it (model attribute SquadCapped).
Barracks.MusterSeconds = 1.2
Barracks.MaxPerPlayer = 15
Barracks.MaxPerServer = 40
Barracks.MinPerPlayer = 6
Barracks.DeathLinger = 0.9          -- seconds a fallen soldier's model stays for the client's fall-over (then destroyed)
Barracks.Log = true                 -- server Output: soldier deaths, retrains, 10-second squad totals; "Verbose" adds every kill

-- Clients (SoldierController).
Barracks.Client = {
	AnimRadius = 140,        -- soldiers farther from the camera than this aren't animated
	BarDistance = 90,        -- a hurt soldier's health bar shows within this (training shows on the barracks' tag)
	WalkStride = 4.2,        -- studs per walk cycle (two steps; x look scale)
}

Barracks.Items = {
	{
		Id = "MilitiaCamp", Name = "Militia Camp", Category = "Structure", Chance = 6, World = nil,
		Description = "A timber hut that trains two spear militia to guard the ground in front of it.",
		Color = Color3.fromRGB(156, 110, 66), Style = "Wood",
		Kind = "Barracks", Stats = { Health = 493 }, Shelter = false, Snap = false,
	},
	{
		Id = "PikemanLodge", Name = "Pikeman Lodge", Category = "Structure", Chance = 60, World = nil,
		Description = "A sturdier lodge whose pikemen hold the line a little longer.",
		Color = Color3.fromRGB(132, 98, 62), Style = "Wood",
		Kind = "Barracks", Stats = { Health = 1390 }, Shelter = false, Snap = false,
	},
	{
		Id = "FootmanHall", Name = "Footman Hall", Category = "Structure", Chance = 2200, World = nil,
		Description = "A stone hall of three footmen with swords and round shields.",
		Color = Color3.fromRGB(170, 166, 160), Style = "Stone",
		Kind = "Barracks", Stats = { Health = 7020 }, Shelter = false, Snap = false,
	},
	{
		Id = "ShieldbearerGarrison", Name = "Shieldbearer Garrison", Category = "Structure", Chance = 1e5, World = nil,
		Description = "Veteran footmen in heavy mail; they hit harder and train faster.",
		Color = Color3.fromRGB(150, 148, 164), Style = "Stone",
		Kind = "Barracks", Stats = { Health = 39100 }, Shelter = false, Snap = false,
	},
	{
		Id = "SandguardOutpost", Name = "Sandguard Outpost", Category = "Structure", Chance = 3e5, World = 2,
		Description = "A sandstone outpost of the desert guard. Only found in the Desert.",
		Color = Color3.fromRGB(222, 188, 132), Style = "Stone",
		Kind = "Barracks", Stats = { Health = 64100 }, Shelter = false, Snap = false,
	},
	{
		Id = "BogwardenLodge", Name = "Bogwarden Lodge", Category = "Structure", Chance = 1e7, World = 4,
		Description = "Cypress halls of the swamp knights. Only found in the Swamp.",
		Color = Color3.fromRGB(104, 90, 64), Style = "Wood",
		Kind = "Barracks", Stats = { Health = 311000 }, Shelter = false, Snap = false,
	},
	{
		Id = "KnightsHold", Name = "Knights' Hold", Category = "Structure", Chance = 1e8, World = nil,
		Description = "Plate-armoured knights with longswords march from its gate.",
		Color = Color3.fromRGB(140, 148, 164), Style = "Stone",
		Kind = "Barracks", Stats = { Health = 876000 }, Shelter = false, Snap = false,
	},
	{
		Id = "LionheartBarracks", Name = "Lionheart Barracks", Category = "Structure", Chance = 2e10, World = nil,
		Description = "Four knights of the lion banner. Few monsters get past them.",
		Color = Color3.fromRGB(236, 224, 200), Style = "Marble",
		Kind = "Barracks", Stats = { Health = 9500000 }, Shelter = false, Snap = false,
	},
	{
		Id = "FrostwatchBarracks", Name = "Frostwatch Barracks", Category = "Structure", Chance = 1.2e11, World = 3,
		Description = "An ice-walled hall of the frost guard. Only found in the Snow.",
		Color = Color3.fromRGB(176, 220, 245), Style = "Ice",
		Kind = "Barracks", Stats = { Health = 21300000 }, Shelter = false, Snap = false,
	},
	{
		Id = "EmberguardGarrison", Name = "Emberguard Garrison", Category = "Structure", Chance = 1e13, World = 5,
		Description = "Paladins forged in the volcano's heat. Only found in the Volcano.",
		Color = Color3.fromRGB(255, 120, 40), Style = "Magma",
		Kind = "Barracks", Stats = { Health = 156000000 }, Shelter = false, Snap = false,
	},
	{
		Id = "GildedPaladinHall", Name = "Gilded Paladin Hall", Category = "Structure", Chance = 6e13, World = nil,
		Description = "A white and gold hall of paladins with great warhammers.",
		Color = Color3.fromRGB(250, 242, 222), Style = "Marble",
		Kind = "Barracks", Stats = { Health = 349000000 }, Shelter = false, Snap = false,
	},
	{
		Id = "StarwardenGarrison", Name = "Starwarden Garrison", Category = "Structure", Chance = 8e16, World = nil,
		Description = "Paladins sworn to the stars, quick to train and slow to fall.",
		Color = Color3.fromRGB(120, 190, 255), Style = "Crystal",
		Kind = "Barracks", Stats = { Health = 8890000000 }, Shelter = false, Snap = false,
	},
	{
		Id = "VoidguardLegionHall", Name = "Voidguard Legion Hall", Category = "Structure", Chance = 2e20, World = nil,
		Description = "Five champions in dark crystal plate with glowing greatswords.",
		Color = Color3.fromRGB(96, 64, 176), Style = "Crystal",
		Kind = "Barracks", Stats = { Health = 301000000000 }, Shelter = false, Snap = false,
	},
	{
		Id = "EternalLegionCitadel", Name = "Eternal Legion Citadel", Category = "Structure", Chance = 1.2e23, World = nil,
		Description = "The last legion. Its champions shine with every colour.",
		Color = Color3.fromRGB(244, 244, 252), Style = "Marble",
		Kind = "Barracks", Stats = { Health = 5350000000000 }, Shelter = false, Snap = false,
	},
}

return Barracks
