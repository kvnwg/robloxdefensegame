-- CastleRooms: the special rooms of a castle, which work with the turrets beside them (user requests 2026-12-31: "a sepcific type of
-- turret might be buffed by a certain type of tower ... but it has to make sense", "what i also want to give the players is freedom.
-- where they can build their unique looking castles as well"; the plan: docs/design-review/castle/COMBOS.md parts 2, 5, 6 and 11).
-- Only with GameConfig.Castle.On and GameConfig.Combos, both. They come out of normal rolls: today's 55 walls, rooms, barricades and
-- platforms each are one of them, in several rarities (Items). Rules: Util.RoomRules. Server: Services.CastleRooms. What moves on
-- them: Util.RoomModels and Controllers.CastleRoomsController.
local rgb = Color3.fromRGB

return {
	-- How many turrets one serves (coat rooms: how many of its outer sides), by its rarity: { from this tier on, so many }
	Serves = { { 1, 2 }, { 4, 3 }, { 7, 4 } },
	Beside = 3, -- a turret on the ground counts too when it stands right up against the room: studs between the two at most (0: never)

	-- Name, Role = what it does in a few words (cards), Unit = what the number on its card counts. Shape = the castle part it is (Data.CastleParts.Build). Theme = how it is furnished
	-- (Data.CastleFurniture). Goes = the turrets it serves (Data.Combos Turrets Goes), Coat = it puts that coat on monsters instead.
	-- Color = of the line of cubes to what it works with (Pool = on the ground where its coat goes, if that is another), Light = its glow. Built = it is in the game.
	-- The strength of a room is in Data.Combos SetOff (Feed, Hot, Drift): it is paid from the combo purse of the turret.
	Rooms = {
		Kitchen = {
			Name = "Kitchen", Role = "Feeds hungry turrets", Unit = "TURRETS FED", Shape = "Room", Theme = "Kitchen", Goes = "Eats", Built = true,
			Color = rgb(255, 205, 84), Light = rgb(255, 226, 150),
			Every = 8,      -- seconds between two snacks for the same turret (several: in turn, each as often)
			Wind = 0.45,    -- seconds the cook swings before it flies
			Fly = 0.75,     -- seconds in the air (Arc = studs it rises over the straight way)
			Arc = 7,
		},
		Forge = {
			Name = "Forge", Role = "Makes heavy things red hot", Unit = "TURRETS HEATED", Shape = "Room", Theme = "Forge", Goes = "Solid", Built = true,
			Color = rgb(255, 96, 40), Light = rgb(255, 150, 60),
		},
		Windmill = {
			Name = "Windmill", Role = "Blows light things on", Unit = "TURRETS HELPED", Shape = "TowerRound", Theme = "Workshop", Goes = "Light", Built = true,
			Color = rgb(214, 244, 255), Light = rgb(240, 252, 255),
		},
		WaterSpout = {
			Name = "Water Spout", Role = "Soaks monsters before it", Unit = "SIDES SOAKED", Shape = "TowerSquare", Theme = "Bath", Coat = "Wet", Built = true,
			Color = rgb(70, 170, 255), Light = rgb(150, 214, 255),
			Every = 6,      -- seconds between two spits
			Swell = 0.7,    -- seconds its lions fill their cheeks before
			Fly = 0.45,     -- seconds until the water is all the way out
			Out = 16,       -- studs from the wall
			Spread = 3,     -- studs wider on both sides than the wall it comes from
			High = 9,       -- studs above the ground the water still reaches
			Seconds = 5,    -- so long they stay wet
		},
		StormSpire = {
			Name = "Storm Spire", Role = "Lightning for metal turrets", Unit = "TURRETS CHARGED", Shape = "TowerSquare", Theme = "Storm", Goes = "Metal", Built = true,
			Color = rgb(255, 232, 70), Light = rgb(255, 246, 190), -- (its lightning is yellow; blue is the one on a wet monster)
			Every = 7,      -- seconds between two bolts for the same turret (several: in turn, each as often)
			Gather = 0.8,   -- seconds its cloud swells and grumbles before
			Run = 0.35,     -- seconds the spark runs down the wire to the turret
		},
		Observatory = {
			Name = "Observatory", Role = "Widens what comes from the sky", Unit = "TURRETS WIDENED", Shape = "TowerSquare", Theme = "Observatory", Goes = "Sky", Built = true,
			Color = rgb(190, 140, 255), Light = rgb(225, 200, 255),
		},
		IceHouse = {
			Name = "Ice House", Role = "Frosts monsters before it", Unit = "SIDES FROSTED", Shape = "TowerRound", Theme = "Cold", Coat = "Frosted", Built = true,
			Color = rgb(190, 240, 255), Light = rgb(225, 250, 255),
			Every = 7, Swell = 0.7, Fly = 0.6, Out = 16, Spread = 0, High = 9, Seconds = 6, -- (as the Water Spout's: its doors open, the cold rolls out)
		},
		TarKettle = {
			Name = "Tar Kettle", Role = "Tars monsters before it", Unit = "SIDES TARRED", Shape = "Gate", Theme = "Guard", Coat = "Tarred", Built = true,
			Color = rgb(255, 128, 36), Light = rgb(255, 170, 90), Pool = rgb(44, 34, 40), -- (its lines are the fire it waits for)
			Every = 8, Swell = 0.8, Fly = 0.5, Out = 14, Spread = 1, High = 14, Seconds = 7, -- (the kettle rocks, and tips over)
		},
	},
	-- With many of them in one castle they take turns, so that one sees one thing after the other: seconds from one to the next, and the
	-- longest one waits for that (Kitchen, Storm Spire and the three that put a coat on)
	Turns = { Gap = 0.4, Most = 1.6 },
	Order = { "Kitchen", "Forge", "Windmill", "WaterSpout", "StormSpire", "Observatory", "IceHouse", "TarKettle" },

	-- What each of the 55 is: { room, the one of Data.CastleParts Build.Styles its look is nearest to }. Each is a look of its own too
	-- (its id is the look's id): whoever has ever rolled it may wear it on any castle part, in every run. Until a look is drawn
	-- (Data.CastleParts Styles has its id) it is shown as the one it is nearest to.
	Items = {
		TimberShack = { "Kitchen", "Timber" }, WildflowerWall = { "Kitchen", "Timber" }, CactusThornWall = { "Kitchen", "Sandstone" },
		CypressRaft = { "Kitchen", "Timber" }, BarnFortress = { "Kitchen", "Timber" }, MarbleFortress = { "Kitchen", "Marble" },
		DriftwoodPontoon = { "Kitchen", "Timber" }, MoonstoneHall = { "Kitchen", "Marble" }, GalaxyHall = { "Kitchen", "Stone" },

		ClayBrickWall = { "Forge", "Sandstone" }, GraniteKeep = { "Forge", "Stone" }, CobaltBastion = { "Forge", "Stone" },
		MagmaRampart = { "Forge", "Stone" }, CinderCitadel = { "Forge", "Stone" }, PrismaticRampart = { "Forge", "Marble" },
		StarforgedBulwark = { "Forge", "Sandstone" }, WorldsmithFortress = { "Forge", "Marble" },

		LogHut = { "Windmill", "Timber" }, TowerHut = { "Windmill", "Timber" }, ThornwoodWall = { "Windmill", "Timber" },
		SkyCitadel = { "Windmill", "Marble" }, CelestineBarricade = { "Windmill", "Marble" }, CloudbreakPlatform = { "Windmill", "Marble" },
		StarwheelHall = { "Windmill", "Stone" },

		SandstoneBulwark = { "WaterSpout", "Sandstone" }, StoneKeep = { "WaterSpout", "Stone" }, StiltPlatform = { "WaterSpout", "Timber" },
		BoardwalkPier = { "WaterSpout", "Timber" }, CoralReefHold = { "WaterSpout", "Sandstone" }, SunstonePalace = { "WaterSpout", "Sandstone" },
		TidewallBastion = { "WaterSpout", "Stone" }, SunkenCathedral = { "WaterSpout", "Stone" }, EternityCitadel = { "WaterSpout", "Marble" },

		WatchtowerPost = { "StormSpire", "Timber" }, IronColossusWall = { "StormSpire", "Stone" }, StormglassKeep = { "StormSpire", "Stone" },
		HauntedMausoleum = { "StormSpire", "Stone" }, ThunderheadBarricade = { "StormSpire", "Marble" }, CumulusSpireHall = { "StormSpire", "Marble" },
		PulsarBarricade = { "StormSpire", "Stone" },

		AuroraDeck = { "Observatory", "Marble" }, AegisWallOfDawn = { "Observatory", "Sandstone" }, HaloDeck = { "Observatory", "Marble" },
		NebulaDais = { "Observatory", "Stone" },

		ScaffoldDeck = { "IceHouse", "Timber" }, IceBlockFort = { "IceHouse", "Marble" }, SnowIgloo = { "IceHouse", "Marble" },
		CrystalBastion = { "IceHouse", "Marble" }, DawnwardRampart = { "IceHouse", "Sandstone" }, BlackstarBarricade = { "IceHouse", "Stone" },

		IronGateBarricade = { "TarKettle", "Stone" }, ObsidianSpikeWall = { "TarKettle", "Stone" }, DragonboneBarricade = { "TarKettle", "Sandstone" },
		GravebondBarricade = { "TarKettle", "Stone" }, ParadoxBarrier = { "TarKettle", "Stone" },
	},

	-- Before one is placed (Controllers.CastleLinks): a line of cubes from the giver to the taker. Studs and seconds
	Links = {
		Cube = 0.95, Gap = 2.2,  -- a cube's size, from cube to cube
		Speed = 9,               -- studs a second they run along
		Rise = 4,                -- how much the line bows up, plus Bow of its length
		Bow = 0.12,
		Wants = 4,               -- so many of what would take it in, but isn't touched, have an edge round them
		Most = 6, MostCubes = 90, MostCubesTouch = 50, -- lines, cubes at once
		Near = 0.16, Seconds = 0.22, -- a cube grows and shrinks over this share of the way; seconds until a new line has come out of its giver
		Fill = 0.72,             -- how see-through the glow over both ends is (the line round them isn't)
		Up = 1.6,                -- studs over the roof and over the turret where it begins and ends
		Ground = 0.62, Thick = 0.35, -- where a Water Spout wets the ground: how see-through, studs thick
	},
	-- What the cook throws whom (Util.RoomModels Snack); anybody else gets a bun
	Snacks = {
		RockGoat = "Pie", Mousetrap = "Cheese", BananaMonkey = "Banana", ChickenCoop = "Corn", TheFisherman = "Bun", HornetHive = "Honey",
		GardenGnomes = "Pie", HotPotato = "Potato", FrogKing = "Honey", MonsterFlinger = "Meat", GiantCat = "Fish", HungryChest = "Meat", PartyCake = "Cream",
		TwoDoors = "Meat", DragonEgg = "Meat",
	},
	-- How they are drawn (Controllers.CastleRoomsController). Studs from the camera
	Draw = {
		See = 260, Move = 150,   -- a room's loose things are there up to See, they move up to Move
		Loose = { Desktop = 90, Phone = 44, Low = 14 }, -- cubes that fly about by themselves at once (smoke, water, crumbs)
		Idle = 0.4,              -- what is only for looks gets this share of them: the rest is for what happens
		-- a thing falls off when the room has less of its health left than this: what is on the roof first, what stands on the ground last;
		-- and one that is hit itself when that hit took so much of the room's health (Near = studs from it)
		Stands = { Top = 0.5, High = 0.35, Low = 0.18 }, Hit = 0.12, Near = 5,
		Puff = 0.7,              -- seconds between two puffs of a chimney
		Snack = 1.7,             -- how big a snack is in the air, x the one on the plate (one has to see it from the ground)
		Turn = 24, Gale = 560,   -- degrees a second the sails turn: always, and when a gust comes
		Wire = { Parts = 5, Sag = 0.09, Thick = 0.2 }, -- a spire's wire: pieces, how far it hangs through (x its length), studs thick
	},
}
