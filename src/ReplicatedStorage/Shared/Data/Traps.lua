--[[
Traps: structures that hurt monsters by doing something you can see (user request 2026-12-16, "i just need u to come
up with more creative ideas thatn just blocks of buildings"). Array ordered from most common to rarest, like
Data.Structures (ItemCatalog loads both; these are Category "Structure", so they count toward the structure cap and
roll structure traits).
  Kind "AxeArch"     Pendulum Axe Arch: a heavy axe swings across the opening and chops monsters walking under it.
  Kind "ShockFence"  Lightning Fence: two pylons; monsters crossing the line between them get zapped (fliers too).
  Kind "Brazier"     Flame Brazier: bursts in a ring of fire that runs out across the ground.
Fields: Id, Name, Category, Chance, World (nil = every world, number = exclusive to that world), Description, Color,
Kind, Style (the look: Wood, Stone, Metal, Magma, Marble, Crystal, Ice, Sky), Stats = { Health, Regen }.
Size, swing / zap / burst timing and the damage come from GameConfig.Traps by tier (Util.TrapRules); Health is 0.8x
(arches) or 0.6x (fences, braziers) a wall of the same Chance, with Regen from Epic up as on the spiked rings.
]]

return {
	{
		Id = "IronFireBowl", Name = "Iron Fire Bowl", Category = "Structure", Chance = 7, World = nil,
		Description = "An iron fire bowl. Every few seconds it bursts and fire runs out across the ground.",
		Color = Color3.fromRGB(96, 98, 112),
		Kind = "Brazier", Stats = { Health = 360, Regen = 0 }, Shelter = false, Snap = false,
		Style = "Metal",
	},
	{
		Id = "ChoppingArch", Name = "Chopping Arch", Category = "Structure", Chance = 28, World = nil,
		Description = "A timber arch with a woodcutter's axe swinging under it. Monsters walk in; not all walk out.",
		Color = Color3.fromRGB(150, 104, 62),
		Kind = "AxeArch", Stats = { Health = 897, Regen = 0 }, Shelter = false, Snap = false,
		Style = "Wood",
	},
	{
		Id = "CopperCoilFence", Name = "Copper Coil Fence", Category = "Structure", Chance = 55, World = nil,
		Description = "Two copper coils on wooden poles. Monsters crossing between them get a nasty shock.",
		Color = Color3.fromRGB(184, 116, 70),
		Kind = "ShockFence", Stats = { Health = 914, Regen = 0 }, Shelter = false, Snap = false,
		Style = "Wood",
	},
	{
		Id = "IronPendulumGate", Name = "Iron Pendulum Gate", Category = "Structure", Chance = 6000, World = nil,
		Description = "A stone gate with an iron blade that never stops swinging.",
		Color = Color3.fromRGB(132, 128, 140),
		Kind = "AxeArch", Stats = { Health = 10300, Regen = 0 }, Shelter = false, Snap = false,
		Style = "Stone",
	},
	{
		Id = "SunforgeBrazier", Name = "Sunforge Brazier", Category = "Structure", Chance = 1.5e+5, World = 2,
		Description = "A sandstone brazier lit from the desert sun. Its ring of fire runs far.",
		Color = Color3.fromRGB(210, 154, 92),
		Kind = "Brazier", Stats = { Health = 33200, Regen = 100 }, Shelter = false, Snap = false,
		Style = "Stone",
	},
	{
		Id = "StormPylons", Name = "Storm Pylons", Category = "Structure", Chance = 6e+5, World = nil,
		Description = "Steel pylons crackling with storm power. Every zap jumps on to the next monster.",
		Color = Color3.fromRGB(104, 118, 150),
		Kind = "ShockFence", Stats = { Health = 62200, Regen = 187 }, Shelter = false, Snap = false,
		Style = "Metal",
	},
	{
		Id = "CinderCleaverArch", Name = "Cinder Cleaver Arch", Category = "Structure", Chance = 4e+7, World = 5,
		Description = "A basalt arch from the volcano. Its cleaver glows with the lava inside it.",
		Color = Color3.fromRGB(255, 112, 40),
		Kind = "AxeArch", Stats = { Health = 559000, Regen = 3350 }, Shelter = false, Snap = false,
		Style = "Magma",
	},
	{
		Id = "AuroraPylons", Name = "Aurora Pylons", Category = "Structure", Chance = 2e+10, World = 3,
		Description = "Ice pylons with the northern lights caught between them. Fliers get zapped too.",
		Color = Color3.fromRGB(120, 230, 200),
		Kind = "ShockFence", Stats = { Health = 7.04e+6, Regen = 42200 }, Shelter = false, Snap = false,
		Style = "Ice",
	},
	{
		Id = "DragonfireBrazier", Name = "Dragonfire Brazier", Category = "Structure", Chance = 9e+10, World = nil,
		Description = "Dragonfire in a basalt bowl. Every burst sends out two rings of fire.",
		Color = Color3.fromRGB(255, 96, 40),
		Kind = "Brazier", Stats = { Health = 1.39e+7, Regen = 83400 }, Shelter = false, Snap = false,
		Style = "Magma",
	},
	{
		Id = "TempestSpires", Name = "Tempest Spires", Category = "Structure", Chance = 5e+13, World = nil,
		Description = "Two spires that pull a thunderstorm down between them.",
		Color = Color3.fromRGB(150, 170, 255),
		Kind = "ShockFence", Stats = { Health = 2.46e+8, Regen = 2.46e+6 }, Shelter = false, Snap = false,
		Style = "Sky",
	},
	{
		Id = "PhoenixBrazier", Name = "Phoenix Brazier", Category = "Structure", Chance = 8e+14, World = nil,
		Description = "A phoenix feather burns in its bowl. Its rings of fire keep coming back.",
		Color = Color3.fromRGB(255, 214, 120),
		Kind = "Brazier", Stats = { Health = 8.65e+8, Regen = 8.65e+6 }, Shelter = false, Snap = false,
		Style = "Marble",
	},
	{
		Id = "TwinMoonArch", Name = "Twin Moon Arch", Category = "Structure", Chance = 4e+16, World = nil,
		Description = "Two crescent blades swing in turn under a marble arch. Nothing slips between them.",
		Color = Color3.fromRGB(226, 232, 255),
		Kind = "AxeArch", Stats = { Health = 6.81e+9, Regen = 1.02e+8 }, Shelter = false, Snap = false,
		Style = "Marble",
	},
	{
		Id = "StarcurrentFence", Name = "Starcurrent Fence", Category = "Structure", Chance = 4e+19, World = nil,
		Description = "A current of starlight runs between two crystal pylons.",
		Color = Color3.fromRGB(110, 84, 220),
		Kind = "ShockFence", Stats = { Health = 1.18e+11, Regen = 2.36e+9 }, Shelter = false, Snap = false,
		Style = "Crystal",
	},
	{
		Id = "EternalPendulum", Name = "Eternal Pendulum", Category = "Structure", Chance = 3e+23, World = nil,
		Description = "A crystal arch whose blades have swung since before time began.",
		Color = Color3.fromRGB(52, 44, 92),
		Kind = "AxeArch", Stats = { Health = 9e+12, Regen = 1.8e+11 }, Shelter = false, Snap = false,
		Style = "Crystal",
	},
	{
		Id = "EverflameBrazier", Name = "Everflame Brazier", Category = "Structure", Chance = 8e+23, World = nil,
		Description = "The first flame, still burning. Its rings of fire sweep the ground clean.",
		Color = Color3.fromRGB(255, 240, 222),
		Kind = "Brazier", Stats = { Health = 1.05e+13, Regen = 2.1e+11 }, Shelter = false, Snap = false,
		Style = "Crystal",
	},
}
