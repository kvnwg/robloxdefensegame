-- CastleFurniture: colours, themes and rules of the furniture in castle rooms (docs/design-review/castle/BUILD.md part D; user,
-- 2026-12-31: "and also add furniture and decorations and stuff inside, voxel"). The pieces are drawn in Shared.Furniture.<Group>,
-- the maths is Util.CastleFurniture (what stands where), the drawing Controllers.CastleCubes.Decor.
-- Sizes in studs unless a line says cubes.
local hex = Color3.fromHex

return {
	Cube = 0.375, -- a furniture cube (a quarter of the first castle cubes, half of the small ones)
	RugStep = 0.12, -- a rug is one flat layer this high
	Groups = { "Bedroom", "Kitchen", "Library", "Armoury", "Treasury", "Alchemy", "Trophies", "Music", "Garden", "Throne", "Bath", "War",
		"Nursery", "Wizard", "Special", "Tower", "Guard", "Walls", "Ceilings", "Rugs", "Small" },
	Folder = "CastleFurniture", -- ReplicatedStorage: the baked meshes (tools/castle/bake_furniture.luau)

	-- Tiers look different in three steps (simple and warm, rich, unreal); what stands in the room follows the exact tier.
	Tiers = { "Common", "Uncommon", "Rare", "Epic", "Legendary", "Mythic", "Divine", "Celestial", "Cosmic", "Infinite" },
	RankOf = { 1, 1, 1, 2, 2, 2, 3, 3, 3, 3 },

	-- A kit = the furniture colours that go with a style of castle part. More styles later: give each the kit that suits it.
	KitOf = { Timber = "Timber", Stone = "Stone", Sandstone = "Sandstone", Marble = "Marble" },
	DefaultKit = "Stone",
	-- { simple, rich, unreal } or one colour for all three
	Kits = {
		Timber = {
			wood = { hex("#a85f2e"), hex("#74391f"), hex("#1f5a4a") }, cloth = hex("#d6402f"), accent = hex("#efb63c"),
			rock = hex("#a39a8e"), glow = hex("#a4ff5a"),
		},
		Stone = {
			wood = { hex("#7d5436"), hex("#4d3029"), hex("#2b3476") }, cloth = hex("#2f69d0"), accent = hex("#dfe5f0"),
			rock = hex("#8d919c"), glow = hex("#66e8ff"),
		},
		Sandstone = {
			wood = { hex("#b0562f"), hex("#7c2b26"), hex("#5b2c74") }, cloth = hex("#1b9a94"), accent = hex("#f39a35"),
			rock = hex("#cda06c"), glow = hex("#ffd24d"),
		},
		Marble = {
			wood = { hex("#cda77c"), hex("#6b2d4c"), hex("#1a6b7a") }, cloth = hex("#e0577a"), accent = hex("#8c74dd"),
			rock = hex("#ddd4c6"), glow = hex("#ff86e4"),
		},
	},
	ByRank = { trim = { hex("#737b8c"), hex("#f2b42c"), hex("#ffdf86") } }, -- iron, gold, star gold
	Colors = {
		linen = hex("#f3e7cb"), paper = hex("#f8edd0"), white = hex("#f8f5ee"), straw = hex("#eac04e"), ink = hex("#2b2533"),
		red = hex("#db4231"), orange = hex("#f28d2e"), yellow = hex("#ffd440"), green = hex("#62b33c"), leaf = hex("#4c9c40"),
		teal = hex("#2ba296"), blue = hex("#3b78dc"), sky = hex("#93d3f6"), purple = hex("#8b52d2"), pink = hex("#f494b5"),
		brown = hex("#8b5b35"), tan = hex("#d5a270"), skin = hex("#f0b98d"), grey = hex("#9b9ca5"), steel = hex("#b9c3d0"),
		iron = hex("#59607a"), copper = hex("#d37c45"), gold = hex("#f6ba2e"), bone = hex("#f0e8d2"), stone = hex("#a9a49b"),
		soot = hex("#3b3539"), water = hex("#52b8ec"), soil = hex("#5b3b2a"), slime = hex("#74cf45"), dragon = hex("#46b98a"),
		void = hex("#241d52"),
		-- these glow (Neon)
		goo = hex("#86ff4e"), fire = hex("#ff7b1f"), flame = hex("#ffcb3d"), star = hex("#fff3b8"), spark = hex("#93f1ff"),
		heart = hex("#ff5b80"), ember = hex("#ff4a26"), violet = hex("#b57bff"),
	},
	Neon = { glow = true, goo = true, fire = true, flame = true, star = true, spark = true, heart = true, ember = true, violet = true },
	Shade = 0.13, Light = hex("#fff6e0"), Dark = hex("#1d1530"), -- one step ("wood-1") goes this far towards Light or Dark

	-- What must stay free. Sides: 1 = the front (-Z, the room's own door), 2 = right (+X), 3 = back (+Z), 4 = left (-X).
	Keep = {
		Width = 4.5, Height = 7.5, Depth = 2.5, -- in the middle of a side that is open: this wide, high and deep
		Hole = 8.25, Reveal = 0.375, -- the doorway itself reaches this high: nothing hangs in front of it (what sticks out this far)
		Way = 4, WayHeight = 7.5, -- a way this wide and high joins the open sides, the ladder and the middle of the room (a player is 4 wide
		-- with the arms and 5 to 5.5 high). A table in the middle: the way goes round it
		Front = true, -- side 1 always counts as open
		AllSides = false, -- true = every side counts as open (then nothing ever stands in the middle of a wall: no bed, no table)
		Small = 6, -- a room not even this far from its middle to a wall: the ways may meet a little beside the middle
		Flat = 7.8, -- the straight side of a round tower, as far as things go there (the round wall sets in beside it)
		Passage = 5, -- a gate: this much stays free in the middle, all the way through
		Hatch = { Size = 4.5, X = 1, Z = 1, Beam = 0.75 }, -- Beam = the short beam beside the hole, this wide. Hatch = true: the ladder's own corner, from the floor to the ceiling: this big, X and Z from -1 to 1 between the walls (1, 1 = the back corner on the right)
	},
	Window = { Width = 3, From = 2.25, To = 7.5 }, -- a closed wall has one in the middle, this high above the floor (when the room
	-- doesn't say): nothing hangs in front of it, and what stands there is low or the room's big piece

	Layout = {
		Step = 0.375, WallGap = 0, Gap = 0.2, HeadGap = 0.3, -- against the walls: tried every Step studs, Gap between two pieces
		SideLuck = 2.2, SpotLuck = 0.5, Side = { -1.2, 0, 0.4, 0 }, -- chance, and how much each side is liked
		HeroMiddle = 1.5, HeroBack = 2.5, Prefer = 1.2, HideWindow = 1.6, Beside = 0.6, Crowd = 0.9,
		Together = 3.4, RoundCorner = 0.7, SetGap = 0.6, -- what belongs together (a theme's Sets) stands this near each other; round a corner counts for less
		Eye = 5, HangSide = 0.15, HangLow = 1.4, HangGap = 0.12, TopGap = 0.25, HangTries = 6, HangStep = 0.375, HangDown = 3, HangOff = 0.12,
		Above = 0.9, CrowdWall = 0.6, SharedWall = 2,
		Neck = 3, -- studs between two beams (the gap in the middle and one on either side): the top of what hangs there is no deeper
		CeilingSpots = { { 0, 0 }, { -1, 1 }, { 1, 1 }, { -1, -1 }, { 1, -1 }, { -1, 0 }, { 1, 0 }, { 0, 1 }, { 0, -1 } }, -- from -1 to 1 between the walls
		RugTries = 6, RugStep = 0.375, RugTurn = 0.3, RugUnder = 6, RugMost = 0.4, -- a rug may lie under things, at most this much of it
		FillFirst = 1, -- of what stands on the floor, so many come from Fill rather than Key: rooms of one kind differ
		FloorFirst = 4, -- so many things stand on the floor before the walls get theirs
		CountedFor = 15, -- Count is for a room of 15 x 15 studs inside; a bigger one gets more
	},
	-- One room, all pieces together. 5,000 triangles = 416 boxes at 12 each; Kept = places held back for walls, ceiling and rug.
	-- Spiral = so many boxes more for a shelf that winds up a round tower.
	Limits = { Pieces = 14, Boxes = 416, Kept = 4, Spiral = 130 },
	-- How many of what, Common to Infinite
	Count = {
		Floor = { 5, 5, 6, 6, 6, 7, 7, 7, 7, 7 },
		Wall = { 2, 3, 3, 3, 4, 4, 4, 4, 4, 4 },
		Top = { 1, 1, 1, 1, 2, 2, 2, 2, 2, 2 },
	},
	Shared = { -- for every theme, when its own things leave a wall or a table bare
		Wall = { "SlimePortrait", "AdmiralDuck", "CastlePainting", "SeaPainting", "HouseBanner", "CuckooClock", "CatClock", "HandCandle", "SmallShield",
			"KnickKnacks", "PartyFlags", "OverDoorAntlers", "SleepyBats", "SwordfishOver", "GiantFork", "IvyGarland", "KnittingSpider", "OtherHalf",
			"KnightTapestry", "LongBanner", "CowPortrait", "HighShelf", "BirdHouse", "ComplaintBox", "ButterflyBoard", "ServantBell", "AxeTarget", "TheatreMasks" },
		Top = { "HalfCake", "MugWithFace", "SleepyCat", "SkullCandle", "FruitBowl", "Teapot", "TinyTree", "SnowGlobe", { "JarOfFireflies", 3 }, "OpenTome" },
	},

	-- What the towers and the gate can be (Util.CastleFurniture.ThemeFor); a room can be all that isn't Special and has no Of
	ThemesOf = {
		TowerRound = { "SpiralLibrary", "Observatory", "Pigeons", "Alchemy", "Lookout", "Wizard" },
		TowerSquare = { "Lookout", "Library", "Pigeons", "Armoury", "Alchemy", "Workshop" },
		Gate = { "Guard" },
	},
	-- What only a special room of the castle asks for (Data.CastleRooms Theme: the windmill's workshop, the water spout's bath ...)
	AlsoOf = { TowerRound = { "Workshop" }, TowerSquare = { "Bath", "Observatory" } },
	-- What a room can be. An entry = "Piece" or { "Piece", from tier, to tier } (1 = Common, 10 = Infinite). Hero: the one big thing you
	-- know the room by; Key: what belongs to it; Fill: what may stand there too; Rug and Ceiling: one of them. Sets: what stands next to
	-- each other when it is there ("Hero" = the room's big thing). Special = only for the room of that name
	-- (Theme never picks it). Of = only for towers or gates (ThemesOf). Own = nothing from Shared.
	-- Spiral (round towers) = a shelf that winds up the wall, one of Pieces on each of the sixteen sides, the first From studs above
	-- the floor, each at most Rise higher than the one before; with fewer than Least sides in a row the Hero stands there instead.
	Themes = {
		Bedroom = {
			Name = "Bedroom",
			Hero = { { "StrawBed", 1, 2 }, { "CosyBed", 2, 4 }, { "PosterBed", 5, 7 }, { "StarBed", 8, 10 } },
			Key = { "Nightstand", "Wardrobe", "Vanity", "BunnySlippers" }, Fill = { "ReadingChair", "BookPile", "PartyCactus", "TowelGhost", "Bookcase" },
			Wall = { "Curtains", "CowPortrait", "CuckooClock", "KnittingSpider", "SleepyBats" },
			Ceiling = { { "ToyAirship", 1, 7 }, { "WheelChandelier", 1, 4 }, { "GoldChandelier", 5, 7 }, { "PaperDragon", 2, 6 }, { "FlyingBooks", 8, 10 }, { "GrumpyCloud", 8, 10 } }, Rug = { "RoundRug", "BearRug" },
			Sets = { { "Hero", "Nightstand", "BunnySlippers" }, { "Wardrobe", "Vanity" }, { "ReadingChair", "BookPile", "Bookcase" } },
		},
		Kitchen = {
			Name = "Kitchen",
			Hero = { "CookHearth" }, Key = { "KitchenCounter", "PumpSink", "CheeseCupboard", "BreadBasket" }, Fill = { "BottleRack", { "CakeCart", 4 }, { "SkeletonWaiter", 5 } },
			Wall = { "SpiceShelf", "HighShelf", "GiantFork", "ServantBell", "Curtains" }, Ceiling = { "BeeHive", "PanRack", "HerbRack", { "UpsideTea", 8 } }, Rug = { "EggRug", "WovenRug" },
			Sets = { { "KitchenCounter", "PumpSink", "CheeseCupboard" }, { "Hero", "BreadBasket" }, { "BottleRack", "CakeCart", "SkeletonWaiter" } },
		},
		Dining = {
			Name = "Dining hall",
			Hero = { "FeastTable" }, Key = { "CakeCart", "SkeletonWaiter", "BreadBasket", "CheeseCupboard" }, Fill = { "BottleRack", "RoyalGong", "OgreChair", "PumpSink", { "Gramophone", 5 } },
			Wall = { "KnightTapestry", "BoarMount", "GiantFork", "ServantBell", "PartyFlags", "HighShelf" },
			Ceiling = { { "BoneChandelier", 4, 8 }, { "WheelChandelier", 1, 3 }, { "GoldChandelier", 4, 7 }, { "PaperDragon", 3, 6 }, { "UpsideTea", 8, 10 } }, Rug = { "CheckRug", "RoyalCarpet" },
			Top = { "HalfCake", "Teapot", "FruitBowl", "SleepyCat" },
			Sets = { { "CheeseCupboard", "BottleRack", "BreadBasket" }, { "CakeCart", "SkeletonWaiter" }, { "RoyalGong", "OgreChair" } },
		},
		Library = {
			Name = "Library",
			Hero = { "LadderCase" }, Key = { "ReadingChair", "Bookcase", "BookPile" }, Fill = { "Globe", { "WatchingBook", 3 }, "ScrollCabinet", "SkeletonWaiter" },
			Wall = { "CuckooClock", "Curtains", "AdmiralDuck", "CowPortrait" },
			Ceiling = { { "WheelChandelier", 1, 3 }, { "FlyingBooks", 4, 10 } }, Rug = { "RoundRug", "WovenRug" },
			Top = { "SkullCandle", "OpenTome", "SleepyCat", "SnowGlobe" },
			Sets = { { "ReadingChair", "BookPile", "Globe" }, { "Hero", "Bookcase" }, { "ScrollCabinet", "WatchingBook" } },
		},
		Armoury = {
			Name = "Armoury",
			Hero = { "ArmsWall" }, Key = { "ArmourStand", "TrainingDummy", "ArrowBasket" }, Fill = { "WeaponRack", "Grindstone", "FlagBucket", { "ClockworkKnight", 7 } },
			Wall = { "HelmetShelf", "ShieldWall", "AxeTarget", "LongBanner", "KnightTapestry" }, Ceiling = { "BoneChandelier", { "WheelChandelier", 1, 5 }, { "GoldChandelier", 6, 10 } }, Rug = { "WovenRug", "BearRug" },
			Sets = { { "Hero", "ArmourStand" }, { "WeaponRack", "ArrowBasket", "Grindstone" }, { "TrainingDummy", "FlagBucket" } },
		},
		Workshop = {
			Name = "Workshop",
			Hero = { "Workbench" }, Key = { "ClockworkKnight", "BeaverSaw", "Blueprint", "PaintPots" }, Fill = { "Grindstone", "SheepCatapult", { "Orrery", 7 } },
			Wall = { "ToolWall", "ComplaintBox", "BirdHouse", "HighShelf" }, Ceiling = { "ToyAirship", { "WheelChandelier", 1, 5 }, { "GoldChandelier", 6, 10 } }, Rug = { "CheckRug" },
			Top = { "MugWithFace", "SnowGlobe", "Teapot" },
			Sets = { { "Hero", "Blueprint" }, { "Grindstone", "PaintPots", "BeaverSaw" } },
		},
		Treasury = {
			Name = "Treasury",
			Hero = { "GoldPile" }, Key = { "MimicChest", "PiggyBank", "GemPedestal", "DuckScales", "GoldenGoose" }, Fill = { "CrownCushion", { "DragonNest", 6 } },
			Wall = { "VaultDoor", "CowPortrait", "SlimePortrait", "HandCandle", "LongBanner" }, Ceiling = { { "BoneChandelier", 1, 6 }, { "WheelChandelier", 1, 2 }, { "GoldChandelier", 3, 8 }, { "LittleGalaxy", 9, 10 } }, Rug = { "RoyalCarpet", "TreasureRug" },
			Sets = { { "Hero", "MimicChest" }, { "PiggyBank", "DuckScales" }, { "GemPedestal", "GoldenGoose", "CrownCushion" } },
		},
		Alchemy = {
			Name = "Alchemist's lab",
			Hero = { "AlchemyBench" }, Key = { "Cauldron", "SpecimenShelf", "GlowShrooms" }, Fill = { { "WatchingBook", 3 }, "SnapPlant", "ScrollCabinet", "BookPile" },
			Wall = { "PotionShelf", "HighShelf", "ButterflyBoard", "SleepyBats" }, Ceiling = { "StuffedCroc", "BeeHive", "HerbRack" }, Rug = { { "WovenRug", 1, 4 }, { "RuneCircle", 5, 10 } },
			Top = { "SkullCandle", "JarOfFireflies", "OpenTome", "SleepyCat" },
			Sets = { { "Hero", "SpecimenShelf" }, { "Cauldron", "GlowShrooms" }, { "ScrollCabinet", "WatchingBook", "BookPile" } },
		},
		Trophies = {
			Name = "Trophy room",
			Hero = { "DragonSkull" }, Key = { "PartyBear", "TrophyCase", "HeroBust" }, Fill = { "ReadingChair", { "MimicChest", 4 }, "ArmourStand", "GoldenGoose" },
			Wall = { "SlimeMount", "FishMount", "OtherHalf", "OverDoorAntlers", "SwordfishOver", "KnightTapestry" }, Ceiling = { { "WheelChandelier", 1, 5 }, { "GoldChandelier", 6, 10 }, "StuffedCroc" }, Rug = { "BearRug" },
			Sets = { { "TrophyCase", "HeroBust" }, { "ReadingChair", "PartyBear" }, { "MimicChest", "GoldenGoose" } },
		},
		Music = {
			Name = "Music room",
			Hero = { "SkeletonPiano", { "DrumKit", 1, 5 }, { "PipeOrgan", 6, 10 } }, Key = { "Harp", "Gramophone", "TubaPlant" }, Fill = { "ReadingChair", "HornStand", "RoyalGong", "HeroBust" },
			Wall = { "LuteWall", "TheatreMasks", "Curtains", "PartyFlags" }, Ceiling = { { "PaperDragon", 1, 8 }, { "WheelChandelier", 1, 4 }, { "GoldChandelier", 4, 8 }, { "LittleGalaxy", 9, 10 } }, Rug = { "RoundRug", "CheckRug" },
			Sets = { { "ReadingChair", "Gramophone" }, { "Harp", "TubaPlant" }, { "HornStand", "RoyalGong" } },
		},
		Garden = {
			Name = "Garden room",
			Hero = { "FlowerBed", "FrogFountain" }, Key = { "SmilingSunflower", "PumpkinHouse", "SnapPlant", "PartyCactus" }, Fill = { "GlowShrooms", "TubaPlant", "ReadingChair" },
			Wall = { "RoseTrellis", "IvyGarland", "BirdHouse", "ButterflyBoard" }, Ceiling = { "BeeHive", "HangingFern", { "GrumpyCloud", 5 } }, Rug = { "WovenRug" },
			Sets = { { "SmilingSunflower", "PumpkinHouse" }, { "SnapPlant", "PartyCactus" }, { "GlowShrooms", "TubaPlant" } },
		},
		Throne = {
			Name = "Throne room",
			Hero = { "FrogThrone" }, Key = { "RoyalGong", "HornStand", "CrownCushion", "ArmourStand" }, Fill = { "GemPedestal", "HeroBust", { "Harp", 4 } },
			Wall = { "RoyalBanner", "LongBanner", "KnightTapestry", "Curtains", "CowPortrait", "SlimePortrait" }, Ceiling = { { "WheelChandelier", 1, 2 }, { "GoldChandelier", 3, 8 }, { "LittleGalaxy", 9, 10 } }, Rug = { "RoyalCarpet" },
			Sets = { { "Hero", "ArmourStand" }, { "RoyalGong", "HornStand" }, { "CrownCushion", "GemPedestal" } },
		},
		Bath = {
			Name = "Bath",
			Hero = { "ClawTub" }, Key = { "RoyalLoo", "WashStand", "TowelGhost" }, Fill = { "TowelLadder", { "RudeMirror", 4 }, "BunnySlippers", "PartyCactus" },
			Wall = { "DuckShelf", "SwordfishOver", "Curtains", "SeaPainting" }, Ceiling = { { "WheelChandelier", 1, 3 }, "HangingFern", { "GrumpyCloud", 4 } }, Rug = { "BathMat" },
			Sets = { { "Hero", "TowelGhost", "BunnySlippers" }, { "WashStand", "TowelLadder", "RudeMirror" } },
		},
		War = {
			Name = "War room",
			Hero = { "MapTable" }, Key = { "SheepCatapult", "Spyglass", "TinArmy", "FlagBucket" }, Fill = { "ArmourStand", "ScrollCabinet", "WeaponRack" },
			Wall = { "PlanBoard", "AxeTarget", "LongBanner", "ShieldWall", "KnightTapestry" }, Ceiling = { { "BoneChandelier", 3, 10 }, "ToyAirship", { "WheelChandelier", 1, 5 }, { "GoldChandelier", 6, 10 } }, Rug = { "TreasureRug", "WovenRug" },
			Sets = { { "ArmourStand", "FlagBucket" }, { "ScrollCabinet", "Spyglass" }, { "WeaponRack", "TinArmy" } },
		},
		Nursery = {
			Name = "Dragon nursery",
			Hero = { "DragonNest" }, Key = { "SingedCrib", "HatchingEgg", "RockingDragon", "BlockTower", "JackInTheBox" }, Fill = { "TinArmy", "BunnySlippers", "GoldenGoose", "ReadingChair" },
			Wall = { "PartyFlags", "Curtains", "KnickKnacks", "CatClock" }, Ceiling = { "ToyAirship", "StarMobile", "PaperDragon" }, Rug = { "StarRug" },
			Sets = { { "Hero", "HatchingEgg" }, { "SingedCrib", "ReadingChair" }, { "BlockTower", "JackInTheBox", "TinArmy" } },
		},
		Wizard = {
			Name = "Wizard's study",
			Hero = { "WizardDesk" }, Key = { "Orrery", "OwlPerch", "WandStand", "RudeMirror" }, Fill = { "WatchingBook", "Bookcase", "Cauldron", "ReadingChair" },
			Wall = { "PotionShelf", "HighShelf", "SleepyBats", "KnittingSpider", "ComplaintBox" }, Ceiling = { { "WheelChandelier", 1, 2 }, { "FlyingBooks", 3, 7 }, "StuffedCroc", { "UpsideTea", 6, 10 }, { "LittleGalaxy", 8, 10 } }, Rug = { "RuneCircle" },
			Top = { "SkullCandle", "OpenTome", "JarOfFireflies", "SnowGlobe" },
			Sets = { { "Hero", "OwlPerch" }, { "ReadingChair", "Bookcase" }, { "Cauldron", "WandStand", "WatchingBook" } },
		},
		Observatory = {
			Name = "Observatory",
			Hero = { "GreatTelescope" }, Key = { "Orrery", "Globe", "MoonCheese", "ScrollCabinet" }, Fill = { "BookPile", "ReadingChair", "OwlPerch", "Spyglass" },
			Wall = { "PlanBoard", "CatClock", "Curtains", "ButterflyBoard" }, Ceiling = { "ToyAirship", { "StarMobile", 1, 4 }, { "LittleGalaxy", 5, 10 } }, Rug = { "StarRug", "TreasureRug" },
			Top = { "SnowGlobe", "MugWithFace", "OpenTome" },
			Sets = { { "Hero", "ScrollCabinet" }, { "ReadingChair", "BookPile", "Globe" }, { "Orrery", "MoonCheese" } },
		},
		-- towers and gates
		SpiralLibrary = {
			Name = "Spiral library", Of = "Tower",
			Spiral = { Pieces = { "SpiralBooks", "SpiralCat", "SpiralTomes", "SpiralGlobe", "SpiralReader", "SpiralMouse", "SpiralPotions" }, From = 0.9, Rise = 0.62, Least = 5 },
			Hero = { "LadderCase" }, Key = { "ReadingChair", "BookPile", "OwlPerch" }, Fill = { "Globe", { "WatchingBook", 3 }, "ScrollCabinet" },
			Wall = { "CuckooClock", "CatClock", "HandCandle" }, Ceiling = { { "WheelChandelier", 1, 3 }, { "FlyingBooks", 3, 10 } }, Rug = { "RoundRug", "StarRug" },
			Top = { "OpenTome", "SleepyCat", "SkullCandle" },
			Sets = { { "ReadingChair", "BookPile", "Globe" }, { "ScrollCabinet", "WatchingBook" } },
		},
		Lookout = {
			Name = "Lookout", Of = "Tower",
			Hero = { "LookoutDesk" }, Key = { "Spyglass", "SnackGull", "FlagBucket" }, Fill = { "ArrowBasket", "Globe", "WeaponRack", "ReadingChair" },
			Wall = { "PlanBoard", "HandCandle", "SmallShield", "AxeTarget", "ServantBell" }, Ceiling = { "AlarmBell" }, Rug = { "TreasureRug", "WovenRug" },
			Sets = { { "Hero", "SnackGull" }, { "Spyglass", "Globe" }, { "FlagBucket", "ArrowBasket", "WeaponRack" } },
		},
		Pigeons = {
			Name = "Pigeon post", Of = "Tower",
			Hero = { "PigeonPost" }, Key = { "LetterSacks", "ScrollCabinet", "OwlPerch" }, Fill = { "BookPile", "SnackGull", "ReadingChair", "Globe" },
			Wall = { "BirdHouse", "ComplaintBox", "PlanBoard", "ServantBell" }, Ceiling = { "ToyAirship", "AlarmBell" }, Rug = { "RoundRug", "CheckRug" },
			Sets = { { "Hero", "LetterSacks" }, { "ScrollCabinet", "OwlPerch" }, { "ReadingChair", "BookPile" } },
		},
		Guard = {
			Name = "Guard post", Of = "Gate", Own = true,
			Hero = { "NappingGuard" }, Key = { "GuardTable", "WeaponRack", "GuardStool" }, Fill = { "ArrowBasket", "FlagBucket" },
			Wall = { "KeyHooks", "HouseBanner", "HandCandle", "SmallShield", "LongBanner", "ServantBell" }, Ceiling = { "SockLine" }, Rug = { "ShooMat" },
			Sets = { { "GuardTable", "GuardStool" }, { "WeaponRack", "ArrowBasket", "FlagBucket" } },
		},
		-- the special rooms (PROPOSAL.md): asked for by name, never by chance
		Forge = {
			Name = "Forge", Special = true,
			Hero = { "ForgeHearth" }, Key = { "Anvil", "SwordRowTrough", "Grindstone" }, Fill = { "WeaponRack", "ArmourStand", "ArrowBasket", "PaintPots" },
			Wall = { "ToolWall", "SmallShield", "HelmetShelf", "HighShelf" }, Ceiling = { { "BoneChandelier", 4, 10 }, "WheelChandelier" }, Rug = { "CheckRug", "WovenRug" },
			Sets = { { "Hero", "SwordRowTrough" }, { "WeaponRack", "ArrowBasket", "ArmourStand" }, { "Grindstone", "PaintPots" } },
		},
		Barracks = {
			Name = "Barracks", Special = true,
			Hero = { "BunkBed" }, Key = { "CardTable", "WeaponRack", "TrainingDummy" }, Fill = { "ArrowBasket", "BottleRack", "WashStand", "ArmourStand", "FlagBucket" },
			Wall = { "HelmetShelf", "AxeTarget", "SmallShield", "LongBanner" }, Ceiling = { "SockLine" }, Rug = { "WovenRug", "BearRug" },
			Sets = { { "WeaponRack", "ArmourStand", "ArrowBasket" }, { "WashStand", "BottleRack" }, { "TrainingDummy", "FlagBucket" } },
		},
		Storm = {
			Name = "Storm Spire", Special = true,
			Hero = { "StormCoil" }, Key = { "JarBattery", "Workbench", "Spyglass" }, Fill = { "Blueprint", "ClockworkKnight", "GlowShrooms", "WandStand", "GemPedestal" },
			Wall = { "PlanBoard", "ToolWall", "PotionShelf" }, Ceiling = { "GrumpyCloud" }, Rug = { "RuneCircle" },
			Sets = { { "JarBattery", "Spyglass" }, { "Workbench", "Blueprint" }, { "GlowShrooms", "WandStand" } },
		},
		Cold = {
			Name = "Ice House", Special = true,
			Hero = { "IceChest" }, Key = { "CakeCart", "BottleRack", "CheeseCupboard" }, Fill = { "BreadBasket", "BunnySlippers", "TowelGhost" },
			Wall = { "FishMount", "SwordfishOver", "HandCandle", "HighShelf" }, Ceiling = { "GrumpyCloud" }, Rug = { "BearRug" },
			Top = { "SnowGlobe", "HalfCake", "Teapot" },
			Sets = { { "Hero", "BottleRack" }, { "CakeCart", "CheeseCupboard" } },
		},
	},
}
