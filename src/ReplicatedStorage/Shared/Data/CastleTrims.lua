-- CastleTrims: what a castle part wears besides its walls: what is on top (battlements or a roof), the roof's colour, the colour of its
-- banners and flags, and the sign on them. User requests 2026-12-31: "but what i also want to give the players is freedom. where they
-- can build their unique looking castles as well", "i want it to feel like a gaem where u can actualyl build a sick looking castle".
-- Looks never change strength, and none is for sale. How a part writes it down, who may wear what: Util.CastleTrim; how it is laid:
-- Util.CastleMasonry, Util.CastleShapes. How it was chosen: docs/design-review/castle/look-button/NOTE.md
local rgb = Color3.fromRGB
local GOLD = { rgb(236, 190, 82), rgb(222, 174, 68) }

-- A dye: Roof (its tiles), Edge (its ribs, where the style's aren't gold), Cloth, Mark (the sign on the cloth and its hem)
local function dye(name, roof, edge, cloth, mark) return { Name = name, Roof = roof, Edge = edge, Cloth = cloth, Mark = mark or GOLD } end

local Data = {
	Dyes = {
		Red = dye("RED", { rgb(190, 62, 54), rgb(172, 53, 47), rgb(208, 84, 72) }, { rgb(122, 36, 32), rgb(110, 32, 28) }, { rgb(196, 62, 54), rgb(176, 52, 46) }),
		Orange = dye("ORANGE", { rgb(208, 110, 61), rgb(194, 99, 53), rgb(222, 128, 76) }, { rgb(150, 72, 38), rgb(140, 66, 34) }, { rgb(222, 122, 48), rgb(202, 106, 40) }, { rgb(255, 238, 206), rgb(244, 224, 188) }),
		Gold = dye("GOLD", { rgb(228, 176, 72), rgb(210, 158, 58), rgb(242, 194, 98) }, { rgb(150, 102, 34), rgb(136, 92, 30) }, { rgb(240, 188, 72), rgb(222, 170, 56) }, { rgb(128, 40, 40), rgb(114, 34, 34) }),
		Green = dye("GREEN", { rgb(84, 142, 84), rgb(74, 128, 74), rgb(104, 160, 102) }, { rgb(48, 88, 52), rgb(42, 78, 46) }, { rgb(66, 140, 78), rgb(56, 124, 68) }),
		Teal = dye("TEAL", { rgb(48, 148, 147), rgb(42, 134, 135), rgb(66, 166, 163) }, { rgb(24, 92, 94), rgb(20, 82, 84) }, { rgb(40, 142, 142), rgb(34, 126, 128) }),
		Blue = dye("BLUE", { rgb(68, 119, 190), rgb(60, 107, 174), rgb(86, 138, 206) }, { rgb(42, 79, 134), rgb(38, 72, 123) }, { rgb(58, 108, 182), rgb(50, 96, 166) }),
		Violet = dye("VIOLET", { rgb(128, 88, 176), rgb(114, 76, 160), rgb(146, 108, 194) }, { rgb(78, 50, 114), rgb(70, 44, 102) }, { rgb(124, 80, 174), rgb(108, 68, 156) }),
		Rose = dye("ROSE", { rgb(224, 94, 118), rgb(208, 82, 106), rgb(238, 116, 138) }, { rgb(146, 48, 70), rgb(132, 42, 62) }, { rgb(214, 80, 106), rgb(196, 68, 94) }, { rgb(255, 240, 226), rgb(246, 226, 210) }),
		White = dye("WHITE", { rgb(236, 232, 224), rgb(222, 217, 207), rgb(246, 243, 236) }, { rgb(168, 164, 158), rgb(154, 150, 144) }, { rgb(244, 240, 230), rgb(228, 223, 211) }, { rgb(46, 70, 124), rgb(40, 62, 112) }),
		Black = dye("BLACK", { rgb(72, 74, 88), rgb(62, 64, 77), rgb(88, 91, 106) }, { rgb(40, 41, 50), rgb(35, 36, 44) }, { rgb(58, 60, 72), rgb(50, 52, 63) }),
	},
	Paints = { "Red", "Orange", "Gold", "Green", "Teal", "Blue", "Violet", "Rose", "White", "Black" }, -- in the order of the screen
	Mast = { rgb(104, 70, 40), rgb(94, 62, 35) }, -- what a flag hangs from, in every style

	-- What can be on top: Kind "Teeth" (battlements) or "Roof" (needs a part that takes a roof). Free = everybody has it; the others
	-- come with the first rolled structure that wears it (Outfits)
	Tops = {
		Square = { Name = "SQUARE TEETH", Kind = "Teeth", Free = true },
		Stakes = { Name = "STAKES", Kind = "Teeth", Free = true },
		Steps = { Name = "STEPPED TEETH", Kind = "Teeth", Free = true },
		Balls = { Name = "RAILING", Kind = "Teeth", Free = true },
		Horns = { Name = "HORNS", Kind = "Teeth" },
		Fangs = { Name = "FANGS", Kind = "Teeth" },
		Rocks = { Name = "BROKEN ROCK", Kind = "Teeth" },
		Cogs = { Name = "COG TEETH", Kind = "Teeth" },
		Cone = { Name = "POINTED ROOF", Kind = "Roof", Free = true },
		Dome = { Name = "DOME", Kind = "Roof" },
		Spire = { Name = "SPIRE", Kind = "Roof" },
	},
	TopOrder = { "Square", "Stakes", "Steps", "Balls", "Horns", "Fangs", "Rocks", "Cogs", "Cone", "Dome", "Spire" },

	-- What the four materials wear when nothing else is chosen (these are the looks that are baked in Studio)
	Own = {
		Stone = { Teeth = "Square", Roof = "Cone", Paint = "Blue", Flag = "Blue", Sign = "Crown" },
		Timber = { Teeth = "Stakes", Roof = "Cone", Paint = "Orange", Flag = "Red", Sign = "Axe" },
		Sandstone = { Teeth = "Steps", Roof = "Cone", Paint = "Teal", Flag = "Red", Sign = "Sun", GoldEdge = true },
		Marble = { Teeth = "Balls", Roof = "Cone", Paint = "Rose", Flag = "Rose", Sign = "Flower", GoldEdge = true },
	},

	-- Signs: 7 x 7 cubes, rows from the top. These are everybody's; each rolled structure brings one more (Outfits)
	Signs = {
		Crown = "#..#..#/#..#..#/##.#.##/#######/#######/......./#######",
		Axe = "##.#.##/#######/#######/##.#.##/...#.../...#.../...#...",
		Sun = "...#.../.#...#./..###../#.###.#/..###../.#...#./...#...",
		Flower = "#..#..#/#.###.#/#######/.#####./...#.../##.#.##/.#####.",
		Star = "...#.../...#.../#######/.#####./..###../.##.##./.#...#.",
		Heart = ".##.##./#######/#######/#######/.#####./..###../...#...",
		Sword = "...#.../..###../..###../..###../#######/...#.../..###..",
		Skull = ".#####./#######/#..#..#/#..#..#/#######/.#.#.#./.#.#.#.",
	},
	SignOrder = { "Crown", "Axe", "Sun", "Flower", "Star", "Heart", "Sword", "Skull" },
}

-- What each of the 55 rolled structures (Data.CastleRooms Items) looks like as a look: the walls of the material it is nearest to, and
-- these: roof colour, banner colour, name of its sign, the sign; Teeth, Roof where they aren't the material's own
local function out(paint, flag, name, art, more)
	local o = more or {}
	o.Paint, o.Flag, o.SignName, o.Art = paint, flag, name, art
	return o
end
Data.Outfits = {
	TimberShack = out("Green", "Orange", "HAMMER", ".#####./.######/.#####./...#.../...#.../...#.../...#..."),
	WildflowerWall = out("Rose", "Green", "DAISY", ".#.#.#./.#####./###.###/.#####./.#.#.#./...#.../..###.."),
	CactusThornWall = out("Green", "Gold", "CACTUS", "...#.../...#..#/#..#..#/#..####/####.../...#.../..###..", { Teeth = "Stakes" }),
	CypressRaft = out("Teal", "White", "FISH", "......./.###..#/#####.#/##.####/#####.#/.###..#/......."),
	BarnFortress = out("Red", "White", "HORSESHOE", ".#####./##...##/#.....#/#.....#/#.....#/##...##/.#...#."),
	MarbleFortress = out("Gold", "Violet", "COLUMN", "#######/.#####./..#.#../..#.#../..#.#../.#####./#######", { Teeth = "Square" }),
	DriftwoodPontoon = out("Blue", "Teal", "ANCHOR", "..###../..#.#../...#.../.#####./...#.../#..#..#/.#####."),
	MoonstoneHall = out("Violet", "Blue", "MOON", "..####./.###.../###..../###..../###..../.###.../..####.", { Roof = "Dome" }),
	GalaxyHall = out("Violet", "Black", "SPIRAL", "#######/......#/#####.#/#...#.#/#.###.#/#.....#/#######", { Roof = "Dome", Teeth = "Balls" }),

	ClayBrickWall = out("Red", "Orange", "BRICKS", "###.###/###.###/......./#.###.#/#.###.#/......./###.###", { Teeth = "Square" }),
	GraniteKeep = out("Black", "Red", "ROOK", "##.#.##/#######/.#####./..###../..###../.#####./#######"),
	CobaltBastion = out("Blue", "White", "SHIELD", "#######/#..#..#/#..#..#/#######/#..#..#/.#.#.#./..###..", { Roof = "Spire", Teeth = "Horns" }),
	MagmaRampart = out("Red", "Black", "FLAME", "...#.../.#.##../.#####./#######/###.###/##...##/.#####.", { Teeth = "Rocks" }),
	CinderCitadel = out("Black", "Orange", "VOLCANO", "..#.#../...#.../......./..###../.##.##./.#####./#######", { Roof = "Spire", Teeth = "Horns" }),
	PrismaticRampart = out("Teal", "White", "PRISM", "...#.../..#.#../..#.#../.#...#./.#...#./#.....#/#######", { Roof = "Spire" }),
	StarforgedBulwark = out("Black", "Gold", "ANVIL", ".#.#.#./......./#######/.######/..###../..###../.#####.", { Roof = "Spire", Teeth = "Horns" }),
	WorldsmithFortress = out("Gold", "Black", "PLANET", "......#/..###.#/.####../.#####./..####./#.###../#......", { Roof = "Dome", Teeth = "Horns" }),

	LogHut = out("Green", "Green", "PINE", "...#.../..###../.#####./..###../.#####./#######/...#..."),
	TowerHut = out("Blue", "Gold", "HOUSE", "...#.../..###../.#####./#######/.##.##./.##.##./.##.##.", { Roof = "Spire" }),
	ThornwoodWall = out("Violet", "Black", "LEAF", "...#.../..###../.##.##./###.###/###.###/.##.##./...#..."),
	SkyCitadel = out("Blue", "White", "WINGS", "#..#..#/##.#.##/#######/.#####./..###../...#.../.......", { Roof = "Spire", Teeth = "Square" }),
	CelestineBarricade = out("Teal", "Blue", "GEM", ".#####./#.#.#.#/#######/.#####./.#####./..###../...#...", { Teeth = "Steps" }),
	CloudbreakPlatform = out("White", "Teal", "CLOUD", "......./...##../.#####./.######/#######/#######/.......", { Roof = "Dome" }),
	StarwheelHall = out("Violet", "Gold", "WHEEL", ".#####./##.#.##/#..#..#/#######/#..#..#/##.#.##/.#####.", { Roof = "Dome", Teeth = "Cogs" }),

	SandstoneBulwark = out("Orange", "Teal", "PYRAMID", "...#.../...#.../..###../..###../.#####./.#####./#######", { Roof = "Dome" }),
	StoneKeep = out("Green", "Blue", "KEY", "..###../..#.#../..###../...#.../...##../...#.../...##..", { Teeth = "Horns" }),
	StiltPlatform = out("Teal", "Orange", "DUCK", ".##..../###..../.##...#/.######/.######/..####./......."),
	BoardwalkPier = out("White", "Blue", "BOAT", "...#.../...##../...###./...#.../#######/.#####./.......", { Teeth = "Balls" }),
	CoralReefHold = out("Rose", "Teal", "SHELL", "..###../.#.#.#./#.#.#.#/#.#.#.#/.#####./..###../.#####.", { Roof = "Dome" }),
	SunstonePalace = out("Gold", "Orange", "PALM", ".##.##./###.###/#..#..#/..###../...#.../...#.../..###..", { Roof = "Dome", Teeth = "Balls" }),
	TidewallBastion = out("Teal", "White", "WAVES", "......./.##..##/#..##../......./.##..##/#..##../.......", { Teeth = "Steps" }),
	SunkenCathedral = out("Teal", "Violet", "TRIDENT", "#..#..#/#..#..#/#..#..#/#######/...#.../...#.../...#...", { Roof = "Spire" }),
	EternityCitadel = out("Gold", "White", "HOURGLASS", "#######/.#...#./..###../...#.../..#.#../.#####./#######", { Roof = "Spire", Teeth = "Horns" }),

	WatchtowerPost = out("Red", "Gold", "EYE", "......./..###../.#...#./#.###.#/.#...#./..###../.......", { Teeth = "Square" }),
	IronColossusWall = out("Black", "Black", "HELMET", "..###../.#####./#######/#..#..#/###.###/.##.##./.##.##.", { Teeth = "Horns" }),
	StormglassKeep = out("Violet", "Blue", "BOLT", "...###./..###../.###.../.#####./...##../..##.../..#....", { Roof = "Spire" }),
	HauntedMausoleum = out("Black", "Green", "GHOST", "..###../.#####./#..#..#/#..#..#/#######/#######/#.#.#.#", { Roof = "Spire", Teeth = "Horns" }),
	ThunderheadBarricade = out("Black", "Gold", "STORM", "..###../.#####./#######/......./...##../..##.../...#...", { Teeth = "Horns" }),
	CumulusSpireHall = out("Blue", "Rose", "BALLOON", "..###../.#####./.#####./..###../..#.#../......./..###..", { Roof = "Spire" }),
	PulsarBarricade = out("Teal", "Black", "PULSAR", "...#.../...#.../..###../#######/..###../...#.../...#...", { Teeth = "Horns" }),

	AuroraDeck = out("Green", "Violet", "STAG", "#.#.#.#/#.#.#.#/.##.##./..###../..###../..###../...#...", { Roof = "Dome" }),
	AegisWallOfDawn = out("White", "Gold", "DAWN", "...#.../.#.#.#./......./..###../.#####./#######/.......", { Teeth = "Square" }),
	HaloDeck = out("Gold", "Rose", "BELL", "...#.../..###../.#####./.#####./.#####./#######/...#...", { Roof = "Dome" }),
	NebulaDais = out("Rose", "Violet", "COMET", "#..#.../.#..#../..####./#.#####/.######/..#####/...###.", { Roof = "Dome" }),

	ScaffoldDeck = out("Gold", "Orange", "GEAR", "..#.#../.#####./###.###/.#...#./###.###/.#####./..#.#.."),
	IceBlockFort = out("Blue", "Teal", "SNOWFLAKE", "#..#..#/.#.#.#./..###../#######/..###../.#.#.#./#..#..#", { Teeth = "Square" }),
	SnowIgloo = out("White", "Blue", "PAW", "..#.#../#.#.#.#/#.....#/..###../.#####./.#####./.##.##.", { Roof = "Dome", Teeth = "Square" }),
	CrystalBastion = out("Violet", "Rose", "CRYSTAL", "...#.../..###../#.###../#.###.#/#.###.#/#######/.#####.", { Roof = "Spire", Teeth = "Horns" }),
	DawnwardRampart = out("Rose", "Orange", "KNIGHT", "...##../..####./.##.###/.######/...####/..####./.######", { Teeth = "Square" }),
	BlackstarBarricade = out("Black", "White", "BAT", "#.....#/##.#.##/#######/#######/#.###.#/...#.../.......", { Teeth = "Horns" }),

	IronGateBarricade = out("Orange", "Black", "GRATE", "#######/#.#.#.#/#######/#.#.#.#/#######/#.#.#.#/#.#.#.#", { Teeth = "Stakes" }),
	ObsidianSpikeWall = out("Violet", "Red", "CROSSED SWORDS", "#.....#/.#...#./..#.#../...#.../.##.##./.#...#./#.....#", { Teeth = "Stakes" }),
	DragonboneBarricade = out("Red", "Green", "HORNS", "#.....#/##...##/.#####./.#.#.#./.#####./..###../..#.#..", { Teeth = "Fangs" }),
	GravebondBarricade = out("Green", "White", "BONES", "##...##/###.###/..###../...#.../..###../###.###/##...##", { Teeth = "Horns" }),
	ParadoxBarrier = out("Rose", "Gold", "ENDLESS", "......./.##.##./#..#..#/#..#..#/#..#..#/.##.##./.......", { Roof = "Dome", Teeth = "Steps" }),
}

-- Art[sign][row from the top][column] = is there a cube of the sign? (a rolled structure's sign goes by its item id)
Data.Art = {}
local function read(sign, text)
	local rows = {}
	for y, line in ipairs(string.split(text, "/")) do
		rows[y] = {}
		for u = 1, #line do rows[y][u] = line:sub(u, u) == "#" end
	end
	Data.Art[sign] = rows
end
for sign, text in pairs(Data.Signs) do read(sign, text) end
for id, o in pairs(Data.Outfits) do read(id, o.Art) end

return Data
