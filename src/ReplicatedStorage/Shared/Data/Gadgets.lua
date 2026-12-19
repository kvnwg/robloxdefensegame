--[[
Gadgets: structures that do something you can see (user request 2026-12-16, "i just need u to come up with more
creative ideas thatn just blocks of buildings u know?"). No silent % boosts: each one moves monsters or players.

War bells (Kind "Bell"): a bell in a frame or tower. While ground monsters are near, it rings every Every seconds: the
  bell swings, a golden shockwave runs over the ground to its Radius and a deep toll sounds. Every ground monster in the
  radius turns on the bell and attacks it for Lure seconds (EnemyService:Lure). Bosses keep at it BossLure of that and
  are never stopped; flyers and ghosts ("Phase") don't hear it. From Mythic up the shockwave also stops monsters for
  Stop seconds (no damage). Bells are solid and built to take a beating (HealthK).
Launch pads (Kind "LaunchPad"): a flat spring pad with arrows. A player who steps on it is thrown in a high arc onto the
  nearest roof or deck within the arrows' cone and Range (else onto the ground ahead); the arc shows as a dotted line
  near the pad and while placing it (Util.LaunchPadMath, Controllers.LaunchPadController). Monsters walk over it (not
  solid, never attacked): every ground monster standing on it is thrown back the way they came (towards their rift),
  Fling studs, and takes Stats.Damage when it lands. Bosses and flyers are never thrown. No cooldown (user request
  2026-12-17, "for launch board structures, anyone who steps on it getse launched, no cool down"): a player is thrown
  every time they step on, and the pad never recharges or stops at a few monsters (until then: 0.9 s between a
  player's launches, 3 to 8 monsters at a time and 1.1 to 2.2 s of recharge).

Items: Category "Structure", Kind "Bell" | "LaunchPad", Chance (1 in N), World (nil = every world, number = exclusive),
Color, Style (the model's look: Wood, Stone, Sand, Storm, Crystal for bells; Wood, Metal, Sky, Magma, Crystal for pads),
Description. Footprint, Health, Regen and the per-tier numbers below are filled in by Util.GadgetMath (ItemCatalog).
Tier rows are indexed by rarity Order (1 Common .. 10 Infinite).
]]

local Gadgets = {}

Gadgets.Bell = {
	Width = { 7, 7.5, 8, 9, 10, 11, 12, 13, 14, 15 },          -- footprint (square, studs)
	Height = { 10, 11, 12, 13.5, 15, 16.5, 18, 19.5, 21, 23 },  -- footprint height (studs)
	Radius = { 28, 32, 36, 42, 48, 55, 62, 70, 78, 88 },        -- monsters within this of its centre hear it (flat, to their edge)
	Every = { 7, 6.5, 6, 5.5, 5, 4.6, 4.2, 3.8, 3.4, 3 },      -- seconds between rings (it only rings while ground monsters are near)
	Lure = { 4.5, 4.7, 4.9, 5.1, 5.3, 5.5, 5.7, 5.9, 6.1, 6.4 }, -- seconds a monster keeps after it after a ring
	Stop = { 0, 0, 0, 0, 0, 0.5, 0.6, 0.7, 0.85, 1 },          -- Mythic+: the shockwave stops monsters this long (no damage, not bosses)
	HealthK = 450,              -- Health = HealthK x Chance^0.45 (walls and rooms are about 250-300): it draws the crowd
	RegenFrac = { 0, 0, 0, 0, 0, 0, 0, 0, 0, 0 }, -- Regen = this x Health a second. All 0: structures don't heal (user request 2026-12-19, "remove regen on structures"; was 0.3% to 2% from Epic up)
	BossLure = 0.35,            -- bosses keep after it this share of Lure: they turn on it, then go on (unless it is in their way)
	StopImmune = 2.5,           -- a monster stopped by a bell can't be stopped by a bell again for this long (seconds)
	MaxLured = 150,             -- monsters lured per ring at most (nearest first)
	TickSeconds = 0.25,         -- how often a bell checks for monsters (StructureEffectService)
	LogSeconds = 5,             -- Studio: what each bell did, every this many seconds
	-- clients (StructureFxController)
	Fx = {
		Swing = 0.5,            -- radians the bell swings out on a ring
		SwingSeconds = 2.4,     -- how long the swing takes to die down
		SwingHz = 1.25,         -- swings a second
		WaveSeconds = 0.75,     -- the shockwave reaches the edge of the radius in this long
		WaveFade = 0.35,        -- then fades out over this long
		Pops = 10,              -- "!" pops over the nearest lured monsters per ring (LowFx: half)
		PopSeconds = 0.75,
	},
}

Gadgets.LaunchPad = {
	Width = { 7, 7.5, 8, 9, 10, 11, 12, 13, 14, 15 },          -- footprint (square, studs)
	Height = { 1, 1, 1.05, 1.1, 1.15, 1.2, 1.25, 1.3, 1.35, 1.4 }, -- the pad's top above the ground (studs)
	-- players (client side: Util.LaunchPadMath, Controllers.LaunchPadController)
	Range = { 40, 44, 48, 54, 60, 68, 76, 85, 95, 105 },       -- furthest landing spot (flat studs from the pad's centre)
	MaxRise = { 26, 28, 30, 32, 34, 37, 40, 43, 46, 50 },      -- the highest roof it reaches, above the pad's top (studs)
	Gravity = { 150, 160, 170, 180, 190, 205, 220, 235, 250, 270 }, -- the arc's pull (studs/s^2): rarer pads throw faster
	ConeDeg = 40,               -- roofs within this angle of the pad's arrows count
	MinRange = 6,               -- landing spots closer than this don't count
	MaxDrop = 6,                -- roofs lower than the pad's top by more than this don't count
	EdgeMargin = 1.8,           -- landing spots stay this far inside a roof's edge
	Lift = { Base = 6, PerStud = 0.16, Min = 8, Max = 26, Retry = 8, Tries = 3 }, -- the arc's top above its higher end; +Retry when something is in the way
	Samples = 14,               -- the arc is checked for things in the way in this many pieces
	MaxTargets = 6,             -- roofs tried per launch at most, nearest first (each costs up to Lift.Tries x Samples casts)
	GroundFrac = 0.6,           -- no roof in reach: you land this share of Range ahead (shorter if that spot is taken)
	RootHeight = 3,             -- where the flight ends above the landing spot (a character's root above its feet)
	Cooldown = 0,               -- seconds after you land before a pad throws you again: none since 2026-12-17 (was 0.9)
	BlockedRetry = 0.5,         -- a flight knocked off its arc lets go; the pad under you waits this long (no bouncing every frame)
	MinReportGap = 0.25,        -- the server ignores a player's launch reports closer together than this (every flight lasts longer)
	MaxPadDistance = 14,        -- the server only counts a launch this close to the pad (studs)
	OffPlan = 7,                -- the flight lets go if the player ends up this far off the arc (hit something)
	-- the dotted arc near a pad and while placing one (DotSize 0.5 until 2026-12-17: about 3 px on a phone at 20 studs, lost
	-- against the hills and the gold coin piles)
	Preview = { Near = 26, Dots = 14, DotSize = 0.8, Refresh = 0.25 },
	-- monsters (server side: StructureEffectService, EnemyService:Fling)
	Fling = { 16, 18, 20, 23, 26, 29, 33, 37, 42, 48 },         -- how far back a monster is thrown (studs)
	DpsFrac = 0.6,              -- landing hit = this x the DPS of a turret of the same Chance (role x1), with mutation and trait
	FlingArc = { Frac = 0.45, Min = 4, Max = 18 }, -- the throw's top above the straight line: this share of its length
	FlingTime = { Base = 0.45, PerStud = 0.012 },  -- seconds in the air
	LandStun = 0.35,            -- seconds a thrown monster lies still after it lands
	FlingImmune = 1,            -- seconds after a monster lands before it can be thrown again (that monster; the pad doesn't wait)
	MinFling = 6,               -- no safe spot this far back: it isn't thrown (it just takes no hit)
	FlingMaxRadius = 460,       -- thrown monsters never land farther than this from the map centre
	FlingMaxClimb = 12,         -- or more than this above or below where they stood (cliffs, the edge mountains)
	TickSeconds = 0.1,          -- how often a pad looks for monsters on it (0.25 until 2026-12-17; now every one is thrown)
	HealthK = 220,              -- Health = HealthK x Chance^0.45 (monsters don't attack it; hazards can)
	RegenFrac = { 0, 0, 0, 0, 0, 0, 0, 0, 0, 0 }, -- structures don't heal (2026-12-19)
	LogSeconds = 5,
}

Gadgets.Items = {
	-- war bells
	{
		Id = "WatchBell", Name = "Watch Bell", Category = "Structure", Chance = 55, World = nil,
		Description = "A camp bell on a timber frame. When it rings, every monster nearby turns on it.",
		Color = Color3.fromRGB(198, 138, 70), Kind = "Bell", Style = "Wood",
	},
	{
		Id = "BronzeWarBell", Name = "Bronze War Bell", Category = "Structure", Chance = 3300, World = nil,
		Description = "A heavy bronze bell in a stone arch. Its toll pulls a whole lane off you.",
		Color = Color3.fromRGB(206, 142, 66), Kind = "Bell", Style = "Stone",
	},
	{
		Id = "DuneCaller", Name = "Dune Caller", Category = "Structure", Chance = 450000, World = 2,
		Description = "A sandstone bell tower. The desert hears it for miles.",
		Color = Color3.fromRGB(236, 190, 112), Kind = "Bell", Style = "Sand",
	},
	{
		Id = "ThunderclapBell", Name = "Thunderclap Bell", Category = "Structure", Chance = 3.5e10, World = nil,
		Description = "Storm iron and blue fire. Its shockwave stops monsters dead for a moment.",
		Color = Color3.fromRGB(116, 156, 255), Kind = "Bell", Style = "Storm",
	},
	{
		Id = "StarfallBell", Name = "Starfall Bell", Category = "Structure", Chance = 7e16, World = nil,
		Description = "A crystal bell under a crown of stars. Nothing nearby can ignore it.",
		Color = Color3.fromRGB(150, 226, 255), Kind = "Bell", Style = "Crystal",
	},
	-- launch pads
	{
		Id = "SpringBoard", Name = "Spring Board", Category = "Structure", Chance = 7.5, World = nil,
		Description = "A plank on big springs. Step on it to fly onto a roof. Monsters get thrown back.",
		Color = Color3.fromRGB(214, 160, 92), Kind = "LaunchPad", Style = "Wood",
	},
	{
		Id = "CoilPad", Name = "Coil Pad", Category = "Structure", Chance = 1400, World = nil,
		Description = "Steel coils under a riveted plate. Throws you higher and monsters further.",
		Color = Color3.fromRGB(82, 172, 236), Kind = "LaunchPad", Style = "Metal",
	},
	{
		Id = "GalePad", Name = "Gale Pad", Category = "Structure", Chance = 650000, World = nil,
		Description = "A cloud-white pad with a gust trapped inside.",
		Color = Color3.fromRGB(176, 232, 255), Kind = "LaunchPad", Style = "Sky",
	},
	{
		Id = "EruptionPad", Name = "Eruption Pad", Category = "Structure", Chance = 4.5e7, World = 5,
		Description = "A vent of living lava. Whatever steps on it goes up.",
		Color = Color3.fromRGB(255, 118, 46), Kind = "LaunchPad", Style = "Magma",
	},
	{
		Id = "CometPad", Name = "Comet Pad", Category = "Structure", Chance = 4e14, World = nil,
		Description = "A golden star plate. It throws you like a comet and monsters like pebbles.",
		Color = Color3.fromRGB(255, 214, 110), Kind = "LaunchPad", Style = "Crystal",
	},
}

return Gadgets
