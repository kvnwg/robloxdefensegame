-- Combos: what makes the turrets work together (user request 2026-12-31: "i want them to compliment eachother and have interesting
-- things ... but it has to make sense"; the plan: docs/design-review/castle/COMBOS.md). Works only with GameConfig.Combos = true;
-- without it nothing here is read by the fight. Server: Services.Combos. Clients: Controllers.TurretFx.Coats.
--   * A monster wears one coat at a time (Coats). Who brings a coat gets nothing for it; who sets it off gets an extra hit.
--   * Every extra hit is paid from the turret's combo purse (Purse), so all combos together have a hard top.
--   * No combo holds, slows or moves a monster: that is Grit's (Data.Grit).
--   * The special rooms of a castle (Data.CastleRooms) are combos too: SetOff Kitchen, Forge, Windmill, StormSpire, Observatory.
local Combos = {}

---------------------------------------------------------------- the coats
-- Seconds one lasts. Burning and Wet are the engine's own fire and water (TurretActs Burn, Soak: they last as long as the act says);
-- Seconds is for those that come from a plain hit of that kind.
Combos.Coats = {
	Burning = { Seconds = 3 },
	Wet = { Seconds = 5 },
	Frosted = { Seconds = 6 },
	Iced = { Seconds = 6 },    -- frosted while it was wet: frozen through, its shards fly farther
	Tarred = { Seconds = 6 },
}

-- What a hit is, by its kind (opts.Kind, as in Data.TurretActRules Kinds)
Combos.Kinds = { Fire = "Fire", Snow = "Cold", Ice = "Cold", Water = "Water", Lightning = "Lightning", Wind = "Wind" }

---------------------------------------------------------------- the purse
-- A turret earns Rate seconds of its DPS for every second of DPS it does by itself, for each combo that worked for it in the last
-- Window seconds (one at least, so that the first one has something to spend; Most at most). So one combo is never worth more than
-- 1.3 times the turret, and all of them together never more than 1.6 times. A pilot (up to 2.25 times) doesn't make it more.
Combos.Purse = {
	Rate = 0.3, Most = 2, Window = 10,
	Hold = 3, HoldBank = 0.3,  -- seconds it holds: Hold, or this share of what the turret itself can save up (Act.Bank), if that is more
	Start = 0.5,               -- seconds in it when the turret is placed
	Least = 0.04,              -- with less than this in it a hit is a normal hit, and the coat stays on
}

---------------------------------------------------------------- what sets them off
-- Part = the extra hit, as a share of the hit that set it off; Spend = the most of its purse one of them takes (so that a log that
-- breaks ten of them in a row breaks the tenth one too)
Combos.SetOff = {
	-- heavy on ice: shards hit everybody round it (nobody there: it takes them itself)
	Shards = { Part = 0.5, Radius = 6, IcedRadius = 11, Spend = 0.3 },
	-- fire on tar: it flares up, over everybody round it; whoever is tarred as well flares up too, Chain of them at most. Tar comes seldom, so
	-- it takes nearly all there is in the purse; Now = this share at once, the rest burns Over seconds
	-- (Poured = tar comes down on a fire: as if the fire had hit it with so many seconds; Least = a spark is enough: never less than that)
	Flare = { Part = 1, Radius = 6, Now = 0.5, Over = 3, Spend = 0.85, Chain = 10, Poured = 0.6, Least = 0.3 },
	-- wind on fire: it blows on to the next To behind it
	Gust = { Part = 0.6, To = 2, Radius = 11, Over = 3, Spend = 0.4 },
	-- lightning on wet: the hit once more on top
	Bolt = { Part = 1, Spend = 0.6 },
	-- food beside somebody else's fire goes off at once: this much on top (the acts that have food: t:FireAt, t:Cooked). Reach = studs from
	-- the fire, Hands = from the potato to who holds it; Rattle = seconds from kernel to kernel, Fuse = of an egg
	Food = { Part = 0.5, Reach = 6, Spend = 0.5, Hands = 1, Rattle = 0.05, Fuse = 0.15 },
	-- a thrown monster takes its coat along: whoever is near where it lands gets it too (a fire: Seconds of the thrower's DPS each)
	Carry = { Radius = 5, To = 4, Seconds = 0.35, Over = 3, Spend = 0.5 },

	-- The special rooms of a castle (Data.CastleRooms; plan part 11). They need no coat: whoever they serve gets it.
	-- Kitchen: a snack is worth the seconds in its combo purse (at most Most), and its next go is followed by another one after Again
	-- of the usual wait (seconds: Soon at least). With less than Hungry in the combo purse it isn't hungry yet. Worth = so much of what it takes
	-- goes into the hits (they are the turret's own, bigger ones: they find a crowd better than other extra hits)
	Kitchen = { Most = 3, Worth = 0.65, Again = 0.5, Soon = 0.35, Hungry = 0.6 },
	-- Forge: what it hits with is red hot: this much of the hit once more, burning Over seconds. Warm = snow and water from there: that much at once
	Forge = { Part = 0.32, Warm = 0.2, Over = 3, Spend = 0.4,
		-- And it leaves something behind by what it is (its Break, or Leaves below): embers on the ground, and whoever comes over them later
		-- catches fire, once each. They cost nothing until somebody does. Hit = what those it hit burn for instead of Part; Lies = this much
		-- of its hits lies there in all, one monster takes Step of the hardest of them at most. Most = so many places a turret (the oldest go
		-- out), Look = seconds between two looks at who stands in them, High = studs over the ground a monster may be,
		-- Near = it was the thing itself if the hit came from within so many studs
		Hit = 0.22, Lies = 0.5, Step = 0.35, Most = 8, Look = 0.25, High = 7, Near = 12,
		-- Wide = studs to each side, Seconds it glows
		Leaves = {
			Row = { Wide = 2.4, Seconds = 3.5, Long = 12, Bend = 1.2, Tell = 4 }, -- a log, a train: a furrow all along its way (in pieces of Long at most; clients hear of every Tell studs)
			Chip = { Wide = 2.6, Seconds = 3, Same = 2.5 },                       -- a boulder, a ball: a spot wherever it hit (within Same of one: that one glows up again); also where a log bursts
			Ring = { Wide = 1.8, Seconds = 3.2, Least = 5, Widest = 15 },         -- a giant's fist: a ring of fire round where it came down
			Split = { Wide = 1.6, Seconds = 3.2, Long = 13, Same = 5 },                     -- a gravestone, a sword: a crack, on the way it hit
			Fist = { Wide = 3, Seconds = 3.2, Flies = 2 },                        -- a glove: its print, where the one it threw comes down (within Flies seconds)
		},
	},
	-- Windmill: what came down light since the last gust is blown on and comes down once more, Out studs farther from the turret: this much
	-- of what it did, over everybody within Radius. A gust at most every Every seconds; Gather = seconds its sails speed up before, Fly =
	-- seconds in the air, Turns = so far to the side it looks for a better place (degrees)
	Windmill = { Part = 0.2, Out = 10, Radius = 6, Every = 1.6, Gather = 0.4, Fly = 0.6, Spend = 0.7, Turns = { 0, 25, -25, 50, -50 } },
	-- Storm Spire: its bolt runs down the wire into the turret, which crackles until its next hit (for Holds seconds at most). From there
	-- lightning jumps on to Jumps monsters that weren't hit, each at most Reach studs from the one before: Spend of the combo purse, shared out.
	-- It is lightning: who is wet gets it twice. Hungry = with less than that in the purse the room waits
	StormSpire = { Jumps = 5, Reach = 13, Spend = 0.8, Hungry = 0.7, Holds = 5 },
	-- Observatory: what comes from the sky comes down a third wider: who stands on the rim (Wider times as far out as the hit goes; of a hit
	-- without a middle: within Near studs of one that was hit) gets this much of the hit. Nobody there: the light gathers in the middle, and those
	-- who were hit get Core of it once more. Every = seconds between two times one sees it
	Observatory = { Part = 0.8, Wider = 1.34, Near = 3.5, Core = 0.3, Spend = 0.5, Every = 0.7 },
}
-- What comes out of the Forge: its colours go so far towards these, and it leaves a spark behind every so many seconds
Combos.Hot = { Colours = { Color3.fromRGB(255, 84, 20), Color3.fromRGB(255, 176, 56) }, Mix = 0.78, Every = 0.09 }
-- What an Observatory makes that much bigger to look at: these things of the shows (Controllers.TurretFx.Stage), and every round of light,
-- ring and beam of a turret it serves
Combos.Wide = { Fist = true, Anvil = true, Palm = true, Cloud = true, Block = true, Moon = true, Cow = true, Star = true, Big = true, Hand = true, Clapper = true }
Combos.FireRest = 0.5 -- seconds after a fire dried or thawed a monster until it can catch fire

---------------------------------------------------------------- the turrets
-- Goes  = what it is, for the special rooms (part 2 of the plan): Eats, Solid, Light, Metal, Sky
-- Hits  = what its hits are besides their own kind: "Heavy" (breaks ice) or "Wind" (blows fire on); a table: only its hits of that kind
-- Break = how the ice breaks under it, and what it leaves behind when it comes out of a Forge (SetOff.Forge Leaves; Leaves = that alone)
-- Hotter = the Forge counts its hits for so many times as much (a dragon's fire: most of what it does
--           burns on by itself and isn't a hit; junk and steel balls: they hit the same ones again and again, and one only burns once)
-- Food  = it throws food: goes off beside a fire.  Throws = monsters it throws take their coat along
local E, S, L, M, Y = "Eats", "Solid", "Light", "Metal", "Sky"
Combos.Turrets = {
	-- Common
	TubeMan = { Goes = { L }, Hits = "Wind" },
	RockGoat = { Goes = { E, S }, Hits = "Heavy", Break = "Chip" },
	SpringGlove = { Goes = { S }, Throws = true, Leaves = "Fist" },
	GiantToaster = { Goes = { M } },
	Mousetrap = { Goes = { E, M }, Hits = "Heavy", Break = "Split" },
	-- Uncommon
	LogRoller = { Goes = { S }, Hits = "Heavy", Break = "Row" },
	PopcornPot = { Goes = { S, L }, Food = true },
	BananaMonkey = { Goes = { E } },
	GiantYoYo = { Goes = { S }, Hits = "Heavy", Break = "Chip" },
	ChickenCoop = { Goes = { E }, Food = true },
	-- Rare
	SnowballRoller = { Goes = { S } }, -- (at the Forge: it melts, see its act)
	TheFisherman = { Goes = { E }, Hits = "Heavy", Break = "Ring", Throws = true },
	JackInTheBox = { Goes = { M } },
	PaintPopper = { Goes = { L } },
	HornetHive = { Goes = { E } },
	-- Epic
	JunkCannon = { Goes = { M, S }, Hits = "Heavy", Break = "Chip", Hotter = 1.5 },
	GardenGnomes = { Goes = { E }, Hits = { Pot = "Heavy" }, Break = "Chip" },
	HotPotato = { Goes = { E }, Food = true },
	FrogKing = { Goes = { E }, Hits = { Flop = "Heavy" }, Break = "Ring" },
	MonsterFlinger = { Goes = { E }, Hits = "Heavy", Break = "Ring", Throws = true },
	HumanCannonball = { Goes = { M }, Hits = "Heavy", Break = "Ring" },
	-- Legendary
	DiscoBall = { Goes = { M } },
	GiantCat = { Goes = { E }, Hits = { Flop = "Heavy" }, Break = "Ring" },
	BabyVolcano = { Goes = {} },
	HungryChest = { Goes = { E, M } },
	PinballCannon = { Goes = { M, S }, Hits = "Heavy", Break = "Chip", Hotter = 1.5 },
	PartyCake = { Goes = { E } },
	-- Mythic
	DiceThrower = { Goes = { S }, Hits = "Heavy", Break = "Chip" },
	WantedPoster = { Goes = { M } },
	GenieLamp = { Goes = { Y, M }, Hits = "Heavy", Break = "Ring" },
	GiantBathtub = { Goes = { M } },
	ShrinkLamp = { Goes = { Y } },
	GraveDigger = { Goes = { S }, Hits = "Heavy", Break = "Split" },
	-- Divine
	CastleGiant = { Goes = { S }, Hits = "Heavy", Break = "Ring" },
	GhostTrain = { Goes = { S, M }, Hits = "Heavy", Break = "Row" },
	SnowGlobe = { Goes = { L } },
	TwoDoors = { Goes = { E }, Throws = true },
	HauntedOrgan = { Goes = { L } },
	TornadoJar = { Goes = { L }, Hits = "Wind" },
	-- Celestial
	DragonEgg = { Goes = { S, E }, Leaves = "Row", Hotter = 1.3 }, -- (kept warm at the Forge: its fire stays on the ground)
	ChessMaster = { Goes = { S }, Hits = "Heavy", Break = "Split" },
	RewindClock = { Goes = { M } },
	WeatherJar = { Goes = { L, Y } },
	PopUpBook = { Goes = { L }, Hits = "Heavy", Break = "Split" },
	-- Cosmic
	MoonWinch = { Goes = { Y }, Hits = "Heavy", Break = "Ring" },
	LandWhale = { Goes = { E }, Hits = "Heavy", Break = "Ring" },
	Copycat = { Goes = {}, Copies = true }, -- (what serves the one it copies serves it too)
	FlyingSaucer = { Goes = { Y, M }, Hits = { Drop = "Heavy" }, Break = "Ring", Throws = true },
	StarBear = { Goes = { Y, E }, Hits = "Heavy", Break = "Ring" },
	-- Infinite
	TheCursor = { Goes = { M }, Hits = "Heavy", Break = "Split" },
	PocketBlackHole = { Goes = { Y } },
	Playtime = { Goes = { Y }, Hits = "Heavy", Break = "Ring" },
	InstantReplay = { Goes = { Y } },
	BossOnALeash = { Goes = { E, M }, Hits = "Heavy", Break = "Ring" },
}

-- What a turret brings, and what sets a coat off: for the lines one sees before something is placed (Util.RoomRules Pairs). A taker
-- brings that coat itself, or its Hits, Food or Throws say so; Lightning: those here
Combos.Brings = {
	GiantToaster = "Burning", HotPotato = "Burning", DiscoBall = "Burning", BabyVolcano = "Burning", PartyCake = "Burning", DragonEgg = "Burning",
	GiantBathtub = "Wet", LandWhale = "Wet", SnowballRoller = "Frosted", SnowGlobe = "Frosted",
}
Combos.Lightning = { WeatherJar = true }
Combos.SetBy = { Burning = { "Wind", "Food", "Throws" }, Wet = { "Lightning", "Frosted" }, Frosted = { "Heavy" }, Tarred = { "Burning" } }
Combos.CoatColours = { Burning = Color3.fromRGB(255, 128, 36), Wet = Color3.fromRGB(70, 170, 255), Frosted = Color3.fromRGB(190, 240, 255), Tarred = Color3.fromRGB(120, 92, 74) }

-- The little pictures on the cards of the bag (Util.RoomRules Signs, Controllers.ComboSigns): the same one on two cards = those two work
-- together. Filled = it brings that, hollow = it can use it; bright once you own one of the other kind. Pictures: Data.CastleBuild
-- Glyphs; colours: of the room (Data.CastleRooms) or the coat. Gives, Takes = what the card's tooltip says.
Combos.Signs = {
	Order = { "Kitchen", "Forge", "Windmill", "StormSpire", "Observatory", "Burning", "Wet", "Frosted", "Tarred" },
	Size = 20, Gap = 7, Row = 24, Big = 28, -- px: one, between two, the row of them on a turret's card, the one on a room's picture
	Dim = 0.68, -- how far its colours go into the dark while nothing you own goes with it
	Kitchen = { Gives = "Feeds hungry turrets", Takes = "A Kitchen feeds it" },
	Forge = { Gives = "Makes heavy things red hot", Takes = "A Forge makes it red hot" },
	Windmill = { Gives = "Blows light things on", Takes = "A Windmill blows it on" },
	StormSpire = { Gives = "Charges metal turrets", Takes = "A Storm Spire charges it" },
	Observatory = { Gives = "Widens what comes from the sky", Takes = "An Observatory widens it" },
	Burning = { Gives = "Sets monsters on fire", Takes = "Does more to burning monsters" },
	Wet = { Gives = "Soaks monsters", Takes = "Does more to wet monsters" },
	Frosted = { Gives = "Frosts monsters", Takes = "Does more to frosted monsters" },
	Tarred = { Gives = "Tars monsters", Takes = "Does more to tarred monsters" },
}

---------------------------------------------------------------- how it looks (Controllers.TurretFx.Coats, SetOffs)
local function rgb(r: number, g: number, b: number) return Color3.fromRGB(r, g, b) end
local SNOW, ICE, DEEP = rgb(246, 251, 255), rgb(178, 224, 255), rgb(92, 176, 246)
local TAR, GOO, GLEAM = rgb(26, 21, 28), rgb(44, 34, 46), rgb(116, 102, 128)
local WATER = rgb(92, 172, 250)

-- What one sees over the heads of a crowd when it goes off: food flies up out of it, as big as a head (SetOffs). Cubes: { x, y, z, size x, y, z
-- (studs), colour }; Up, Pull = studs a second and a second², Seconds. A gust: the flame leans over in an arc, High studs over the heads
Combos.Marks = {
	Wind = rgb(236, 250, 255),
	Up = 15.5, Pull = 27, Seconds = 1.15, High = 3.4,
	Food = {
		PopcornPot = { { 0, 0, 0, 1.5, 1.4, 1.5, rgb(255, 246, 220) }, { 0.85, 0.35, 0.1, 1.1, 1.1, 1.1, rgb(255, 255, 255) }, { -0.8, 0.45, -0.2, 1.2, 1, 1.1, rgb(255, 239, 194) }, { 0.05, 0.95, 0.2, 1.1, 0.9, 1, rgb(255, 255, 255) }, { 0, -0.75, -0.1, 0.8, 0.6, 0.8, rgb(255, 181, 46) } },
		ChickenCoop = { { 0, 0, 0, 2.5, 0.45, 2, rgb(255, 255, 255) }, { 0.9, 0, 0.7, 1.2, 0.4, 1.3, rgb(251, 246, 234) }, { -0.1, 0.45, 0, 1.1, 0.6, 1.1, rgb(255, 184, 31) } },
		HotPotato = { { 0, -0.2, 0, 2.2, 1.1, 1.5, rgb(185, 120, 63) }, { 0, 0.5, 0, 1.7, 0.5, 1, rgb(255, 227, 138) }, { 0.2, 0.95, 0, 0.7, 0.4, 0.6, rgb(255, 247, 207) } },
	},
	-- what a Windmill's gust takes along of each of the light ones
	Light = {
		PaintPopper = { rgb(236, 58, 60), rgb(64, 140, 255), rgb(255, 208, 60) }, PopcornPot = { rgb(255, 246, 220), rgb(255, 181, 46) }, TubeMan = { rgb(255, 92, 70), rgb(255, 214, 80) },
		SnowGlobe = { rgb(246, 251, 255), rgb(190, 228, 255) }, HauntedOrgan = { rgb(178, 120, 255), rgb(120, 240, 214) }, TornadoJar = { rgb(196, 214, 224), rgb(150, 176, 196) },
		WeatherJar = { rgb(240, 246, 255), rgb(150, 190, 240) }, PopUpBook = { rgb(255, 250, 236), rgb(238, 96, 88), rgb(90, 160, 230) },
	},
}

Combos.Draw = {
	Near = { Desktop = 26, Phone = 14, Low = 8 }, -- so many of the nearest wear cubes, the others only the colour
	Radius = 110,     -- studs from the camera: farther ones only the colour
	Every = 0.25,     -- seconds between two looks at who is nearest
	Pieces = { Desktop = 90, Phone = 50, Low = 24 }, -- loose cubes of set-offs in the air at once (SetOffs)
	Embers = 0.4,     -- what lies there and glows (out of a Forge) gets this share of them at most
	Crumbs = 0.7,     -- what is only crumbs gets this share of them: the one thing a combo is known by always shows
	PerFrame = 6,     -- coats put on or changed in a frame (half with Settings > Performance)
	Widest = 0.95,    -- half the width of a slab at most, x the monster's size (horns and ears make a head wider than it is)
}

-- One look: Tint and Mix = its colours go that far towards this one (Whole: its face too, else heads baked in one piece keep theirs);
-- Puff = a small burst when it is put on. Cubes: On = "Head" (without one: the body) or "Body"; At = where on it (-1 to 1 of half its
-- size: right, up, back), Off = and so far from there, Size, both x the monster's size; Wide, Long = and that share of its width and
-- depth; Turn in degrees; Clear = see-through, Glow, Shine; Fine = not with Settings > Performance.
Combos.Looks = {
	-- snow lies on it in two steps, slides over one eye and hangs from it in icicles
	Frosted = { Tint = rgb(160, 212, 255), Mix = 0.74, Puff = "Cloud", PuffColour = SNOW, Cubes = {
		{ On = "Head", At = { 0, 1, 0 }, Off = { 0, 0.06, 0 }, Size = { 0.14, 0.32, 0.14 }, Wide = 1, Long = 1, Colour = SNOW },
		{ On = "Head", At = { 0.2, 1, 0.15 }, Off = { 0, 0.32, 0 }, Size = { 0, 0.26, 0 }, Wide = 0.6, Long = 0.6, Colour = SNOW },
		{ On = "Head", At = { -0.62, 0.72, -1 }, Off = { 0, 0, -0.03 }, Size = { 0.42, 0.42, 0.16 }, Colour = SNOW },
		{ On = "Head", At = { 1, 0.45, -0.35 }, Off = { 0.02, 0, 0 }, Size = { 0.18, 0.62, 0.18 }, Colour = DEEP, Fine = true },
		{ On = "Body", At = { -0.85, 1, 0 }, Off = { 0, 0.03, 0 }, Size = { 0.5, 0.26, 0.1 }, Long = 0.85, Colour = SNOW },
		{ On = "Body", At = { 0.45, -0.75, -1 }, Off = { 0, 0, -0.06 }, Size = { 0.2, 0.7, 0.2 }, Colour = DEEP },
		{ On = "Body", At = { -0.1, -0.7, -1 }, Off = { 0, 0, -0.05 }, Size = { 0.16, 0.44, 0.16 }, Colour = DEEP, Fine = true },
	} },
	-- frozen through: its body stands in a block of ice with broken corners, a crown of ice on its head
	Iced = { Tint = rgb(118, 190, 252), Mix = 0.8, Whole = true, Puff = "Cloud", PuffColour = ICE, Cubes = {
		{ On = "Body", At = { 0, -0.1, 0 }, Off = { 0, 0, 0 }, Size = { 0.62, 1.3, 0.62 }, Wide = 1, Long = 1, Colour = ICE, Clear = 0.42 },
		{ On = "Body", At = { -1, -0.8, -0.8 }, Off = { -0.12, -0.1, -0.12 }, Size = { 0.7, 0.8, 0.7 }, Colour = DEEP, Clear = 0.15 },
		{ On = "Body", At = { 1, 0.7, 0.5 }, Off = { 0.14, 0, 0 }, Size = { 0.6, 0.9, 0.8 }, Colour = DEEP, Clear = 0.15 },
		{ On = "Head", At = { 0, 1, 0 }, Off = { 0, 0.1, 0 }, Size = { 0.2, 0.34, 0.2 }, Wide = 1, Long = 1, Colour = SNOW },
		{ On = "Head", At = { -0.35, 1, 0.05 }, Off = { 0, 0.42, 0 }, Size = { 0.6, 0.5, 0.6 }, Colour = ICE },
		{ On = "Head", At = { 0.5, 1, 0.3 }, Off = { 0, 0.36, 0 }, Size = { 0.42, 0.34, 0.42 }, Colour = DEEP, Fine = true },
		{ On = "Head", At = { -0.4, 1, 0.1 }, Off = { 0, 0.78, 0 }, Size = { 0.32, 0.32, 0.32 }, Colour = DEEP, Fine = true },
	} },
	-- a bucket of it over the head: it runs down in strings
	Tarred = { Tint = TAR, Mix = 0.84, Puff = "Cloud", PuffColour = GOO, Cubes = {
		{ On = "Head", At = { 0, 1, 0 }, Off = { 0, 0.05, 0 }, Size = { 0.16, 0.34, 0.16 }, Wide = 1, Long = 1, Colour = TAR, Shine = 0.12 },
		{ On = "Head", At = { 0.72, 0.5, -1 }, Off = { 0, 0, -0.05 }, Size = { 0.3, 0.85, 0.16 }, Colour = TAR, Shine = 0.12 },
		{ On = "Head", At = { -0.45, 0.72, -1 }, Off = { 0, 0, -0.05 }, Size = { 0.24, 0.46, 0.14 }, Colour = TAR, Shine = 0.12 },
		{ On = "Head", At = { -0.35, 1, -0.3 }, Off = { 0, 0.23, 0 }, Size = { 0.46, 0.05, 0.2 }, Colour = GLEAM, Shine = 0.2, Fine = true },
		{ On = "Body", At = { 0, -1, 0 }, Off = { 0, 0, 0 }, Size = { 0.16, 0.34, 0.16 }, Wide = 1, Long = 1, Colour = TAR, Shine = 0.12 },
		{ On = "Body", At = { 0.5, -1, -1 }, Off = { 0, -0.32, -0.02 }, Size = { 0.28, 0.6, 0.16 }, Colour = GOO, Shine = 0.12 },
		{ On = "Body", At = { -0.4, -1, -1 }, Off = { 0, -0.22, -0.02 }, Size = { 0.2, 0.36, 0.16 }, Colour = GOO, Shine = 0.12, Fine = true },
	} },
	-- soaked: dark, and it drips from its chin and its coat
	Wet = { Tint = rgb(24, 84, 190), Mix = 0.46, Puff = "Spark", PuffColour = WATER, Cubes = {
		{ On = "Head", At = { 0.62, -1, -1 }, Off = { 0, -0.12, 0 }, Size = { 0.2, 0.46, 0.2 }, Colour = WATER, Clear = 0.15 },
		{ On = "Head", At = { -0.8, -1, -0.7 }, Off = { 0, -0.08, 0 }, Size = { 0.16, 0.32, 0.16 }, Colour = WATER, Clear = 0.15, Fine = true },
		{ On = "Head", At = { -0.3, 1, -1 }, Off = { 0, -0.2, -0.03 }, Size = { 0.24, 0.56, 0.1 }, Colour = WATER, Clear = 0.15 },
		{ On = "Body", At = { -0.55, -1, -1 }, Off = { 0, -0.16, 0 }, Size = { 0.2, 0.5, 0.2 }, Colour = WATER, Clear = 0.15 },
		{ On = "Body", At = { 0.8, -1, -0.4 }, Off = { 0, -0.1, 0 }, Size = { 0.16, 0.34, 0.16 }, Colour = WATER, Clear = 0.15, Fine = true },
	} },
	-- charred, fire all over its head: tongues of different height, none in the middle, and one on its shoulder (its fire: TurretFx.Held)
	Burning = { Tint = rgb(52, 20, 12), Mix = 0.58, Cubes = {
		{ On = "Head", At = { -0.55, 1, 0.15 }, Off = { 0, 0.42, 0 }, Size = { 0.62, 1, 0.66 }, Turn = { 0, 14, 5 }, Colour = rgb(255, 98, 26), Glow = true },
		{ On = "Head", At = { -0.6, 1, 0.1 }, Off = { -0.06, 1.12, 0 }, Size = { 0.34, 0.66, 0.36 }, Turn = { 0, 40, 10 }, Colour = rgb(255, 196, 66), Glow = true },
		{ On = "Head", At = { 0.35, 1, -0.35 }, Off = { 0, 0.2, 0 }, Size = { 0.6, 0.62, 0.56 }, Turn = { 4, -20, -6 }, Colour = rgb(255, 142, 34), Glow = true },
		{ On = "Head", At = { 0.45, 1, -0.3 }, Off = { 0.05, 0.62, 0 }, Size = { 0.28, 0.4, 0.28 }, Turn = { 0, 30, -14 }, Colour = rgb(255, 222, 92), Glow = true, Fine = true },
		{ On = "Head", At = { 0.8, 0.4, 0.6 }, Off = { 0.08, 0.1, 0 }, Size = { 0.4, 0.7, 0.4 }, Turn = { 0, 10, -12 }, Colour = rgb(255, 84, 22), Glow = true, Fine = true },
		{ On = "Body", At = { -1, 1, 0 }, Off = { -0.05, 0.14, 0 }, Size = { 0.42, 0.5, 0.42 }, Colour = rgb(255, 104, 28), Glow = true },
	} },
}

Combos.Colours = { -- of what sets them off
	Snow = SNOW, Ice = { ICE, DEEP, rgb(214, 240, 255) },
	Fire = { rgb(255, 226, 96), rgb(255, 150, 38), rgb(255, 84, 24) }, Soot = rgb(36, 28, 32),
	Scorched = rgb(72, 46, 36), Flames = { rgb(255, 84, 24), rgb(255, 122, 30), rgb(255, 152, 40) }, -- (what comes out of a Forge leaves them on the ground)
	Jolt = { rgb(255, 252, 232), rgb(255, 222, 66) }, -- (a Storm Spire's lightning: yellow, a wet monster's is blue)
	Star = { rgb(255, 250, 226), rgb(222, 196, 255), rgb(164, 112, 255) }, -- (an Observatory's)
	Bolt = rgb(150, 240, 255), Steam = rgb(240, 244, 248),
}

-- what one of a turret's hits is besides its own kind: "Heavy", "Wind" or nil
function Combos.HitOf(id: string, kind: string?): string?
	local T = Combos.Turrets[id]
	local hits = T and T.Hits
	if type(hits) == "table" then return hits[kind or ""] end
	return hits
end

return Combos
