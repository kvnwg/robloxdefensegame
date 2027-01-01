-- CastleParts: the numbers of castle parts made of cubes (the castle rework, docs/design-review/castle/PROPOSAL.md and
-- BUILD.md parts B and C; user requests 2026-12-31: "made of voxels and actualyl crumble as they are being destroyed", "and
-- then rebuild when they regen", "even if they are just a tiny bit left, they still need to be fully destroyed before the
-- enemy can move on from that piece", "make the structures have more cubes", "please feel free to just make bigger rooms"). A
-- test so far: nothing in the running game uses it but ADMIN > TOOLS "Cube test".
-- What the cubes of a part are and look like: Util.CastleMasonry. The maths: Util.CastleParts. The drawing:
-- Controllers.CastleCubesController. The test: Services.CastleTest. The meshes: tools/castle/bake_looks.luau.
-- Sizes are in cubes (Cells, rows) unless a line says studs.
local rgb = Color3.fromRGB

local GOLD = { rgb(230, 179, 72), rgb(216, 164, 58) }
local BOARDS = { rgb(176, 128, 78), rgb(161, 115, 67), rgb(188, 139, 87), rgb(168, 121, 72) }
local DARK_WOOD = { rgb(112, 76, 43), rgb(100, 67, 37) }
-- A ladder's rails and rungs, so that it reads on a small screen: pine where the woodwork is dark, dark rails where it isn't
local IRON, IRON_POINT = { rgb(82, 82, 94), rgb(68, 68, 80) }, { rgb(166, 164, 172), rgb(150, 148, 158) } -- a gate's grate
local PINE_LADDER, DARK_LADDER = { rgb(214, 158, 92), rgb(246, 212, 152) }, { rgb(104, 70, 40), rgb(238, 200, 136) }

local Data = {
	Tag = "CastlePart", -- CollectionService tag of a Model to draw; its PrimaryPart is the part's box
	Cube = 0.75, -- studs
	Variants = 2, -- looks of a room's side and of a slanted wall, per style (Seed picks them)
	Faces = 6, -- looks of a straight wall (Util.CastleMasonry: FACES): five in a row, built one after the other, are all different
	LastFrac = 0.05, -- the last row along the ground stands from here down to 0 health

	-- Cells = { along X, up, along Z }; the front is -Z. The part's box is exactly this big; battlements and roofs rise above it.
	-- Last = what stands to the very end: the Middle rows of a solid wall, the whole Ring of a room.
	-- A room is hollow and square: walls Thick cubes deep, a floor and a ceiling one cube thick, beams right under the ceiling.
	-- Its sides: 1 = front (-Z), 2 = right (+X), 3 = back (+Z), 4 = left (-X). Every one can have a doorway (model attribute
	-- Open) and has a window when it doesn't. (docs/design-review/castle/BUILD.md part E: Data.CastleFurniture counts on these)
	Shapes = {
		Wall = { Cells = { 24, 16, 6 }, Last = "Middle" },
		Room = {
			Cells = { 24, 16, 24 }, Hollow = true, Last = "Ring", Thick = 2,
			-- the openings, in the middle of a side: cells across, the rows they reach over (the topmost one is an arch: Arch cells)
			Door = { Width = 6, From = 1, To = 11, Arch = 2 },
			Window = { Width = 4, From = 4, To = 10, Arch = 2 },
			Beams = { 4, 9, 14, 19 }, -- the cells along Z they lie in
			-- the way up, in the back right corner: a hole through the ceiling (attribute Hatch) or the floor (HatchBelow: the ladder
			-- of the room below comes up there), first and last cell; the ladder on the back wall, a rung every Step rows
			Hatch = { X = { 16, 21 }, Z = { 16, 21 }, Ladder = { 17, 20 }, Step = 2 },
		},
	},
	-- What is on top (model attribute Roof): battlements all round, a pointed roof, or nothing (a part stands on it)
	Roofs = { "Battlements", "Pointed", "Flat" },
	Eave = 2, -- cubes a pointed roof sticks out over the wall

	-- Cubes lie in stones (Util.CastleMasonry): boxes of a few cubes with one colour and one relief. A stone looks the same as one
	-- box, as single cubes and in a mesh, so nothing changes when a part switches from one to the other.
	-- Studs between neighbouring stones (the joints): half of it on each side; Joints = the roles that have none
	Groove = 0.045,
	NoJoint = { Inner = true, Deck = true, Fill = true, Roof = true, RoofEdge = true, Merlon = true, Cap = true, Finial = true, Rail = true, Beam = true, Ladder = true },
	Edge = 0.02, -- studs a stone's side lies back where nothing is beside it (its Inset counts for the way it faces)
	Core = { Front = 0.5, Back = 0.06, Top = 0.16, Edge = 0.12, Seam = 0.008, Shade = 0.42 }, -- the dark mortar behind the joints: studs behind
	-- the face, before the back of its cube, under the top, from a broken edge; Shade = its colour against the wall's
	Pane = { Front = 0.56, Back = 0.12 }, -- the same behind the panes of a window
	Hung = { Beam = true, Ladder = true }, HungLap = 0.17, -- what is put up in a room: it reaches this many studs into what it touches
	RoofLap = 0.3, -- studs a roof's step reaches down behind the step below it, so no daylight shows between them
	TopLap = 0.08, -- studs battlements and roofs reach down into what they stand on
	LapJoint = 0.035, -- how far the sides of a stone lie back that reaches into a wall (brackets): never in one plane with that wall's joints
	LapIn = 0.006, -- studs the free sides of such a piece lie further in: never in one plane with what it reaches into (two colours
	-- in one plane flicker)
	Low = 0.36, -- studs: a flat stone's height (the caps of battlements)
	FacetIn = 0.012, -- studs every other facet of a round tower lies lower, where two tops would lie in one plane

	-- A part is drawn in sections of about 4 x 4 x 4 studs: only those that lose cubes are drawn stone by stone.
	-- The cells along X and Z where a new section starts, and the rows of one section. (Side: a room's side, seen as the front one)
	Sections = {
		Wall = { X = { 6, 12, 18 }, Z = {}, Rows = 6 }, WallTop = { X = { 12 }, Z = {}, Rows = 6 },
		Side = { X = { 7, 15 }, Z = {}, Rows = 6 }, Floor = { X = { 8, 15 }, Z = { 8, 15 }, Rows = 6 }, Ceiling = { X = { 8, 15 }, Z = { 8, 15 }, Rows = 6 },
		RoomTop = { X = { 8, 16 }, Z = { 8, 16 }, Rows = 6 },
	},

	-- Styles: colours per role; every stone takes one of its role's at random, never the one beside it. Tint: a stone is up to this much
	-- lighter or darker. A role a style doesn't list takes RoleOf's.
	Tint = 0.05,
	RoleOf = {
		Merlon = "Wall", Cap = "Trim", Frame = "Trim", Key = "Trim", Corbel = "Trim", Cornice = "Trim", Base = "Trim", Quoin = "Trim",
		Post = "Trim", Deck = "Floor", FloorEdge = "Trim", Rail = "InnerBand", Beam = "InnerBand", Patch = "Wall", InnerTile = "InnerLow",
		RoofEdge = "Roof", Eave = "Beam", Fill = "Base", Hood = "Trim", String = "Cornice", Step = "Base", Pole = "InnerBand",
	},
	Material = { Default = "SmoothPlastic", Window = "Neon" },
	-- roles that look like another one in a part that doesn't stand on the ground
	Upper = { Marble = { Foot = "Base" } },
	Styles = {
		Timber = {
			Wall = { rgb(241, 227, 197), rgb(235, 219, 187), rgb(246, 233, 205) }, -- plaster
			Base = { rgb(160, 155, 147), rgb(148, 143, 135), rgb(171, 166, 157) },
			Trim = { rgb(112, 76, 43), rgb(101, 68, 37) }, -- beams
			Plank = { rgb(168, 118, 67), rgb(152, 105, 58), rgb(181, 130, 76), rgb(160, 111, 62) },
			Corbel = { rgb(196, 148, 92), rgb(184, 136, 82) }, -- the ends of the joists
			Merlon = { rgb(168, 118, 67), rgb(152, 105, 58), rgb(181, 130, 76) },
			Shutter = { rgb(82, 142, 98), rgb(72, 128, 87) },
			Leaf = { rgb(104, 156, 72), rgb(88, 138, 60) }, Flower = { rgb(232, 88, 96), rgb(248, 200, 88), rgb(240, 240, 232) },
			Floor = BOARDS, FloorEdge = DARK_WOOD,
			Inner = { rgb(243, 226, 194), rgb(238, 220, 187) },
			InnerLow = { rgb(178, 127, 76), rgb(165, 116, 67), rgb(189, 138, 85) }, InnerBand = DARK_WOOD, Ladder = PINE_LADDER,
			Fill = { rgb(142, 100, 58), rgb(130, 90, 51) },
			Roof = { rgb(208, 110, 61), rgb(194, 99, 53), rgb(222, 128, 76) }, RoofEdge = { rgb(150, 72, 38), rgb(140, 66, 34) },
			Cloth = { rgb(196, 62, 54), rgb(176, 52, 46) }, ClothTrim = GOLD, Grate = IRON, GratePoint = IRON_POINT,
			Finial = GOLD, Window = { rgb(240, 180, 92), rgb(226, 163, 78) },
		},
		Stone = {
			Wall = { rgb(181, 177, 168), rgb(166, 162, 154), rgb(194, 189, 179), rgb(154, 150, 143) },
			Base = { rgb(146, 142, 136), rgb(135, 131, 125), rgb(156, 152, 145) },
			Trim = { rgb(220, 212, 195), rgb(208, 200, 182) },
			Moss = { rgb(132, 158, 98), rgb(118, 145, 86), rgb(144, 168, 108) }, Slit = { rgb(44, 42, 48) },
			Cloth = { rgb(58, 108, 182), rgb(50, 96, 166) }, ClothTrim = GOLD,
			Floor = BOARDS, FloorEdge = { rgb(158, 154, 146), rgb(145, 141, 134), rgb(170, 165, 156) },
			Inner = { rgb(236, 225, 201), rgb(231, 219, 194) },
			InnerLow = { rgb(146, 102, 61), rgb(134, 93, 54), rgb(157, 111, 68) }, InnerBand = DARK_WOOD, Ladder = PINE_LADDER,
			Fill = { rgb(134, 129, 122), rgb(121, 116, 109) },
			Roof = { rgb(68, 119, 190), rgb(60, 107, 174), rgb(86, 138, 206) }, RoofEdge = { rgb(42, 79, 134), rgb(38, 72, 123) },
			Grate = IRON, GratePoint = IRON_POINT,
			Eave = DARK_WOOD, Finial = GOLD, Window = { rgb(240, 184, 100), rgb(226, 167, 84) },
		},
		Sandstone = {
			Wall = { rgb(222, 182, 122), rgb(209, 166, 106), rgb(232, 195, 138), rgb(215, 174, 114) },
			Base = { rgb(191, 147, 93), rgb(180, 136, 84), rgb(201, 157, 102) },
			Trim = { rgb(186, 112, 68), rgb(172, 101, 59) },
			Band = { rgb(44, 142, 142), rgb(38, 126, 128) }, Cream = { rgb(246, 230, 194), rgb(240, 222, 183) },
			Cap = { rgb(246, 230, 194), rgb(240, 222, 183) },
			Screen = { rgb(116, 74, 44), rgb(104, 65, 38) },
			Floor = { rgb(238, 220, 182), rgb(230, 210, 170) }, FloorEdge = { rgb(44, 142, 142), rgb(38, 126, 128) },
			FloorTile = { rgb(190, 116, 72), rgb(178, 106, 64) },
			Deck = { rgb(224, 190, 136), rgb(214, 178, 122), rgb(232, 200, 148) },
			Inner = { rgb(247, 226, 186), rgb(243, 220, 178) },
			InnerLow = { rgb(44, 142, 142), rgb(38, 126, 128) }, InnerTile = { rgb(246, 234, 206), rgb(240, 226, 194) },
			InnerBand = { rgb(186, 112, 68), rgb(172, 101, 59) }, Ladder = DARK_LADDER,
			Fill = { rgb(182, 138, 86), rgb(168, 126, 77) },
			Roof = { rgb(48, 148, 147), rgb(42, 134, 135), rgb(66, 166, 163) }, RoofEdge = GOLD,
			Cloth = { rgb(196, 62, 54), rgb(176, 52, 46) }, ClothTrim = GOLD, Grate = IRON, GratePoint = IRON_POINT,
			Eave = { rgb(186, 112, 68), rgb(172, 101, 59) }, Finial = GOLD, Window = { rgb(242, 176, 88), rgb(228, 158, 74) },
		},
		Marble = {
			Wall = { rgb(238, 233, 222), rgb(227, 220, 206), rgb(246, 242, 233), rgb(232, 226, 212) },
			Base = { rgb(206, 198, 186), rgb(194, 186, 174), rgb(216, 209, 197) },
			Trim = GOLD, Post = { rgb(252, 249, 243), rgb(246, 242, 234) }, Foot = GOLD, -- (gold: its foot on the ground, windows and doors, the top)
			Cornice = { rgb(248, 245, 238), rgb(238, 233, 223) }, Corbel = { rgb(248, 245, 238), rgb(238, 233, 223) },
			Merlon = { rgb(252, 249, 243), rgb(244, 239, 230) }, Rail = { rgb(252, 249, 243), rgb(244, 239, 230) },
			Inlay = { rgb(160, 164, 178), rgb(147, 151, 165) }, -- (grey: it has to go with every colour of roof and cloth)
			Floor = { rgb(244, 240, 231), rgb(236, 230, 219) }, FloorEdge = GOLD, FloorTile = { rgb(214, 128, 144), rgb(204, 116, 133) },
			Deck = { rgb(226, 219, 206), rgb(216, 208, 194), rgb(234, 228, 216) },
			Inner = { rgb(238, 178, 186), rgb(234, 171, 180) },
			InnerLow = { rgb(248, 244, 236), rgb(240, 235, 225) }, InnerBand = GOLD, Ladder = DARK_LADDER, Beam = { rgb(250, 246, 239), rgb(242, 237, 228) },
			Fill = { rgb(204, 196, 184), rgb(190, 182, 170) },
			Roof = { rgb(224, 94, 118), rgb(208, 82, 106), rgb(238, 116, 138) }, RoofEdge = GOLD,
			Cloth = { rgb(214, 80, 106), rgb(196, 68, 94) }, ClothTrim = GOLD, Grate = IRON, GratePoint = IRON_POINT,
			Eave = GOLD, Finial = GOLD, Window = { rgb(244, 194, 114), rgb(230, 177, 96) },
		},
	},

	-- When nothing can be merged at all, a part is drawn as few plain boxes, one per role: these roles count as another there
	PlainAs = {
		Moss = "Wall", Corbel = "Cornice", Quoin = "Frame", Key = "Frame", Hood = "Frame", Patch = "Inner", InnerTile = "InnerLow", Cream = "Band",
		FloorTile = "Floor", FloorEdge = "Floor", Flower = "Leaf", Screen = "Window", RoofEdge = "Roof", Cap = "Merlon",
	},

	-- The order cubes go in (Util.CastleParts.Order), in cubes: far from the hits counts Spread a cube, low counts RowStep a
	-- row. Spread over RowStep = how deep the bite where it is hit gets before the rest starts to go.
	Crumble = {
		Spread = 1.7, RowStep = 1.5, Ragged = 7, -- (Ragged: whole stones and clumps of them go sooner or later by up to this)
		HitHeight = 0.35, -- height counts this much in the distance to a hit
		BaseLate = 100, CarryLate = 400, LastLate = 2000, -- the floor, what carries something, the last rows
		TopEarly = 8, -- roofs and battlements go this much sooner
		Reach = 14, -- a ceiling or roof cube hangs at most this many cubes from one that rests on something (whole rooms need 13)
		PostWidth = 2, -- the posts that stay under something it carries, cubes thick
	},

	-- Building back up (Util.CastleParts.Rise): row by row, from the middle of a row outwards, a little ragged
	Rebuild = {
		RowStep = 6, Sweep = 0.35, Ragged = 5,
		Seconds = 3, -- from nothing to whole
		Few = 3, Quick = 1.6, -- so many build themselves up at once like that; when there are more (the wave is over) each is quicker,
		Spread = 250, -- the nearest first: studs from the camera a second,
		Wait = 1.3, -- and one there is no room for (stone by stone) waits so many seconds at most, then it goes look by look,
		Gap = 0.35, -- seconds between two of its looks at most (a wall that lacks only its big front doesn't wait the whole time for it)
		Late = 0.4, AtOnce = 3, -- a slow machine (parts get their turn so many seconds late): no more than so many at once then, look by look
		Fly = 0.45, -- of those, the flight of one cube: out of the ground beside the part, in an arc, into its place
		From = { 2, 6 }, -- studs outside the part it starts from
		Arc = 4, -- studs the arc rises above the straight line
		Spin = 5, -- radians a second while it flies
	},

	-- How a part follows its health (CastleCubesController)
	Break = {
		Tick = 0.1, -- a part changes this often (seconds); the cubes that go next light up for one tick first
		Longest = 1, -- and at least this often when a whole castle breaks or builds up at once
		Beats = 6, -- parts hit together change in turn, spread over this many moments of a tick
		CatchUp = 0.2, -- seconds until what stands matches the health
		Chunk = 0.12, -- this share of a part lost at once breaks out as one lump, pushed harder
		HitsEvery = 0.35, -- a new hit changes the order at most this often
		HitsKept = 5, HitApart = 2, -- the last hits that count, and how far apart (studs) they must be to count as two
		LooseTilt = 4, LooseShift = 0.05, -- the next cubes to go (Quality.Loose) sit crooked (degrees, studs)
		Chips = 3, ChipEvery = 0.3, -- a hit its own cubes can't answer at once: so many loose ones fly off, at most this often
		Share = 0.3, -- of the room left in the air, what one part may use in one tick; the rest of its cubes just go or come
		AtOnce = 0.4, -- more than this share of a part in one go: without lighting up first
		Spare = 45, Fill = 0.85, -- parts kept free under Quality.Singles; a broken section is drawn stone by stone while no more
		-- than this share of the rest is used (stones break into more pieces later on)
		Rising = 2, -- times Quality.Singles while a part builds itself up (after the wave: no monsters then)
		Pieces = 1.35, -- parts a stone is drawn with while its cubes come, on average
		-- What is quiet is merged again, broken as it is: all of a part that nothing has hit for Quiet seconds; every SetEvery
		-- seconds, while it takes hits, all but the sections the next Ahead (share) of its cubes go from. When it saves SetFrom parts
		Quiet = 1.2, SetEvery = 0.8, Ahead = 0.08, SetFrom = 6,
		Step = 0.3, FarStep = 0.6, -- a part there is no room for single stones for changes this often at most; one that is too far away
		CloseEvery = 0.4, CloseLeast = 25, -- how often "too far away" (Quality.Close) is set anew by the room there is, studs at least
		Slice = 0.003, -- seconds a frame for all of this: what doesn't fit waits for the next frame, the longest waiting first
		Forget = 12, -- seconds a part has to be whole and quiet until its single cubes go (1 to 2 MB each)
	},
	-- A whole part that comes down (what held it up broke) or goes back up after the wave, and how one arrives that somebody else
	-- or a saved design puts up
	Drop = {
		Gravity = 110, Longest = 1.1, -- studs/s2; seconds at most
		UpSeconds = 0.8, -- back up to its place
		Dip = 0.5, DipSeconds = 0.22, -- studs it sinks in as it lands, and springs back
		From = 14, Every = 0.05, -- arriving: from so many studs up, one after the other (seconds; the lowest first)
		Fresh = 2, -- seconds after it was built that a part counts as new
	},
	-- What slides: a gate's grate and the bars in a doorway whose other side is down
	Slide = {
		Every = 0.12, -- seconds between two looks at who is near
		Seconds = 0.45, -- all the way up or down
		Near = 9, Clear = 16, -- in a fight it goes up for this player within Near studs, unless a monster is within Clear studs
	},
	Fall = {
		Gravity = 62, -- studs/s2
		Out = { 2.5, 8 }, Up = { 1, 7 }, Lump = 1.7, -- the push away from the part (studs/s); Lump = times that for a lump
		Spin = 7, -- radians a second at most
		Bounce = 0.34, Drag = 0.55, Rest = 5, -- up again with this share, sideways left, rests below this speed (studs/s)
		Life = 1.5, -- seconds until it is gone
		Shrink = { { 1.05, 0.66 }, { 1.3, 0.33 } }, -- { after seconds, size }
	},
	Flash = {
		Color = rgb(255, 247, 228), Hot = 0.8, -- a cube about to go: this much of the colour
		Land = { 0.7, 0.35 }, Step = 0.07, -- a cube that lands: these shares, Step seconds each
	},

	Fx = {
		Far = 220, -- studs from the camera: farther (or off screen) cubes just go and come, no flying ones
		Near = 40, -- closer than this counts as on screen
		DustEvery = 0.12, DustPuffs = 12, Dust = 7, -- seconds between puffs, puffs that can hang at once, particles each
		SoundEvery = 0.16,
		BreakSound = "Break", BreakVolume = 0.6, -- names in Data.Audio.Sfx; volumes x theirs
		BuildSound = "AssembleTick", BuildVolume = 0.5, DoneSound = "AssembleLock", DoneVolume = 0.6,
		LandSound = "LogThud", LandVolume = 1, LandDust = 16, -- a whole part comes down
		SlideSound = "AssembleStart", SlideVolume = 0.35, ClangSound = "AssembleLock", ClangVolume = 0.45, -- grates and bars
	},

	-- The meshes of whole looks (Controllers.CastleCubes.Bake). They are made in Studio by tools/castle/bake_looks.luau and kept
	-- in ReplicatedStorage; what isn't there is merged on the player's machine, the way the monsters' parts are, and so is
	-- what is left of a broken part; if Roblox can't do that either, it is drawn as plain boxes.
	-- (ADMIN > TOOLS "Cube test: baked / merged / boxes" goes through the three.)
	Bake = {
		Folder = "CastleLooks", -- in ReplicatedStorage
		WholeFidelity = "Automatic", Fidelity = "Precise", -- RenderFidelity: Automatic = simpler far away; the second for what is merged here
		Merge = true, -- merge on the player's machine what isn't baked
		Most = 90, -- boxes in one merge (a piece of furniture with more becomes two parts)
		SetMost = 150, SoonMost = 80, -- the same for what is left of a broken part: at rest, and where it is being hit
		Gap = 0.05, SoonGap = 0, -- seconds between two of those; when a part waits for it
		Together = 3, -- merges under way at once when a part waits for them
		SlowFrame = 1 / 40, Rest = 2, -- while frames take longer than this, a merge is followed by a rest of so many times its length
		Patience = 60, -- the nearest part gets its merge first, but a second of waiting counts for so many studs
		Slice = 0.002, Many = 6, ManySlice = 0.005, -- seconds a frame for working out new looks; with so many parts waiting
		Wait = 6, -- seconds a part keeps its old looks at most while its new ones are being merged
		-- which looks these are: tools/castle/looks_tests.luau works it out again and says what belongs here when a look has changed
		Version = 81220,
	},

	-- Caps by quality: High = the player's graphics slider at 8 or more, Low = Settings > Performance, Phone = touch only.
	-- Singles = parts in broken sections: what is being hit is drawn stone by stone up to so many, over it a part crumbles in
	-- steps, as one mesh (CastleCubes.Draw); Close = studs from the camera a part is drawn stone by stone at all, Loose = cubes
	-- that sit crooked in a broken part, Moving = cubes in the air (over it they just go or come), Setup = parts placed a frame,
	-- Rooms = the nearest ones that are furnished, Hot / Dust = on or off
	Quality = {
		High = { Singles = 1800, Close = 170, Loose = 10, Moving = 280, Setup = 260, Rooms = 14, Hot = true, Dust = true },
		Normal = { Singles = 1100, Close = 140, Loose = 6, Moving = 180, Setup = 180, Rooms = 9, Hot = true, Dust = true },
		Low = { Singles = 130, Close = 60, Loose = 0, Moving = 50, Setup = 80, Rooms = 2, Hot = false, Dust = false },
		Phone = { Singles = 400, Close = 90, Loose = 3, Moving = 70, Setup = 80, Rooms = 4, Hot = true, Dust = true },
	},
	-- Furniture in the rooms (Controllers.CastleCubes.Decor; the pieces: Data.CastleFurniture)
	Decor = {
		Folder = "CastleFurniture", -- the baked pieces, in ReplicatedStorage
		Near = 45, Slack = 5, -- studs from the camera to the room: furnished up to here, and put away this much farther out
		Every = 0.25, -- seconds between two looks at which rooms are near
		Soon = 0.03, -- the same while more rooms wait to be furnished (one at a time)
		PerFrame = 12, -- parts placed a frame
		Holds = 0.5, -- a piece stands while at least this share of the cubes under or behind it is there
		FallSeconds = 0.5, Tip = 1.2, -- it tips over by this (radians) and breaks into Bits cubes of Bit studs
		Bits = 5, Bit = 0.6,
		DropSeconds = 0.4, DropEvery = 0.07, -- coming back: one after the other, from
		DropFrom = { Floor = CFrame.new(0, 2.5, 0), Wall = CFrame.new(0, 1.5, 0), Ceiling = CFrame.new(0, -1.2, 0) },
		SwaySeconds = 1.6, SwaySpeed = 7, SwayTurn = 0.12, -- what hangs loose swings when the room is hit (radians)
		-- the one soft light, in the room the player stands in while more than From of it stands; Up = studs over its middle
		Light = { Color = rgb(255, 214, 160), Brightness = 0.9, Range = 20, Up = 2, From = 0.5 },
	},

	-- WHAT CAN BE BUILT (castle step 1, docs/design-review/castle/BUILD.md part F; behind GameConfig.Castle.On). Everything
	-- lies on one lattice round the map centre: Step cubes (2.25 studs) along X and Z, Rows cubes (12 studs) up. A part goes
	-- on in steps of Unit cubes (4.5 studs = a wall's thickness = a doorway), or in the middle of a side; every size below is
	-- a whole number of Steps, so parts always meet without gaps. The maths: Util.CastleGrid (lattice, what is solid),
	-- CastleJoin (where a part may go), CastleGraph (what holds what up), CastleWays (doorways, hatches, walks).
	Build = {
		Step = 3, Unit = 6, Rows = 16, Levels = 8, -- (Levels: 8 storeys, 96 studs)
		Door = { Width = 6, Top = 12 }, -- a doorway: cubes wide, and the row it reaches up to
		FlatFace = 12, -- a round tower's side is flat for this many cubes where a part joins it
		Hatch = 6, -- a hatch is this many cubes square
		Ladder = 1.5, -- studs a ladder is wide and deep (a whole number of cubes)
		Landing = 5, -- cubes in front of a doorway that a hatch keeps clear of (3.75 studs)
		Rail = { Thick = 1, High = 3 }, -- the battlements round a walk (what one bumps into; two of a wall's six cubes)
		Order = { "Wall", "SlantWall", "Gate", "Room", "TowerRound", "TowerSquare", "Bridge", "Stairs" }, -- in the build bar
		-- the looks everybody has, the first one when none is asked for; roofs; and the bracket a turret hangs on, per look
		-- (Util.ItemModels: Style, Color)
		Styles = { "Stone", "Timber", "Sandstone", "Marble" },
		Roofs = { "Battlements", "Pointed" },
		Brackets = {
			Timber = { Style = "Wood", Color = rgb(168, 118, 67) }, Stone = { Style = "Stone", Color = rgb(160, 155, 147) },
			Sandstone = { Style = "Stone", Color = rgb(222, 190, 134) }, Marble = { Style = "Marble", Color = rgb(236, 234, 228) },
		},
		-- Cells: { along X, up, along Z }, front = -Z, as above. Body: how it is made:
		--   Solid, Slant (a wall at 45 degrees from its left end to its back end), Hollow, Round (hollow), Arch (only the walk
		--   on top, open underneath), Stairs (up from the front to a landing at the back)
		-- Top: one can walk on it and build on it (Stairs: only walk, on the landing). Ground: only on the ground.
		-- Doors: per side (1 front, 2 right, 3 back, 4 left) the cells a doorway may lie in. Ends: the sides a gate's passage
		-- opens on. Hangs: no legs, so on the ground it needs a neighbour as well (monsters on foot walk under it and can't
		-- break it: a tower on free bridges would be out of their reach). Cost: of the castle size.
		-- Mounts: turrets go on its sides and its top ("All") or its top only ("Top"); Inset: studs kept free along the edge of
		-- its top; Flat: studs in the middle of a side that are flat enough to hang one on. Health: of a wall's. Slant: what it becomes turned by 45 degrees.
		Shapes = {
			Wall = { Name = "Wall", Cells = { 24, 16, 6 }, Body = "Solid", Top = true, Mounts = "All", Cost = 1, Health = 1, Slant = "SlantWall" },
			-- it fills a 4 x 4 unit corner: its two ends are exactly as wide as a wall and lie in the sides 4 and 3. Band: z - x in
			-- cells, from the outer to the inner face (5.3 studs thick, so that the walk on it is as wide as on a wall)
			SlantWall = { Name = "Slanted wall", Cells = { 24, 16, 24 }, Body = "Slant", Band = { -2, 8 }, Top = true, Mounts = "All", Cost = 1, Health = 1, Slant = "Wall" },
			Gate = {
				Name = "Gate", Cells = { 24, 16, 12 }, Body = "Hollow", Top = true, Ground = true, Gate = true, Mounts = "All", Inset = 0.75, Cost = 1, Health = 1.5,
				Inside = { 6, 0, 18, 12 }, Floor = 0, Ceiling = 13, Ends = { 1, 3 }, -- the passage: 9 studs wide, 9.75 high
				Shaft = { 6, 1, 18, 11 }, -- where a ladder may go up (not under the battlements)
				Reach = 18, -- (Crumble.Reach) what sticks out over its arch hangs from the brackets beside it
				Doors = { { 6, 18 }, { 1, 11 }, { 6, 18 }, { 1, 11 } },
			},
			Room = {
				Name = "Room", Cells = { 24, 16, 24 }, Body = "Hollow", Top = true, Mounts = "All", Inset = 1.6, Cost = 1, Health = 1,
				Inside = { 2, 2, 22, 22 }, Floor = 1, Ceiling = 15, Doors = { { 2, 22 }, { 2, 22 }, { 2, 22 }, { 2, 22 } },
			},
			-- Rows3: how far it reaches to each side of its middle, per 3 cubes along Z (what is solid; it is drawn rounder)
			TowerRound = {
				Name = "Round tower", Cells = { 24, 16, 24 }, Body = "Round", Rows3 = { 6, 9, 12, 12, 12, 12, 9, 6 }, Thick = 2, Top = true, Mounts = "All", Inset = 2.7, Flat = 9, Cost = 1, Health = 1,
				Floor = 1, Ceiling = 15, Doors = { { 7, 17 }, { 7, 17 }, { 7, 17 }, { 7, 17 } },
			},
			TowerSquare = {
				Name = "Square tower", Cells = { 18, 16, 18 }, Body = "Hollow", Top = true, Mounts = "All", Inset = 1.6, Cost = 1, Health = 0.9,
				Inside = { 2, 2, 16, 16 }, Floor = 1, Ceiling = 15, Doors = { { 2, 16 }, { 2, 16 }, { 2, 16 }, { 2, 16 } },
			},
			Bridge = { Name = "Bridge", Cells = { 24, 16, 6 }, Body = "Arch", Reach = 26, Deck = 13, Top = true, Hangs = true, Mounts = "Top", Cost = 1, Health = 0.6 },
			Stairs = { Name = "Stairs", Cells = { 6, 16, 24 }, Body = "Stairs", Run = 18, Cost = 1, Health = 0.5 },
		},		-- the colours of the plain boxes (GameConfig.Castle.Plain)
		Plain = {
			Wall = { 201, 193, 178 }, SlantWall = { 201, 193, 178 }, Gate = { 185, 106, 82 }, Room = { 227, 207, 166 },
			TowerRound = { 159, 179, 200 }, TowerSquare = { 134, 157, 181 }, Bridge = { 168, 131, 92 }, Stairs = { 183, 160, 128 },
		},

	},

	-- ADMIN > TOOLS "Castle" (Services.CastleService Sample), and the picture docs/design-review/castle/step1.jpg:
	-- { shape, X, Z, storey, quarter turns, style, roof } in steps of 2.25 studs from the map centre, in building order (no style:
	-- the player's own). Summit is also what the cube test puts up (Services.CastleTest)
	Samples = {
		-- four corner towers, walls between them, a gate, a keep in the yard, a bridge from it to the wall
		Ring = {
			{ "TowerRound", -20, -20 }, { "Wall", -12, -17 }, { "Gate", -4, -18 }, { "Wall", 4, -17 }, { "TowerRound", 12, -20 },
			{ "Wall", 15, -12, 0, 1 }, { "Wall", 15, -4, 0, 1 }, { "Wall", 15, 4, 0, 1 }, { "TowerRound", 12, 12 },
			{ "Wall", 4, 15 }, { "Wall", -4, 15 }, { "Wall", -12, 15 }, { "TowerRound", -20, 12 },
			{ "Wall", -17, 4, 0, 1 }, { "Wall", -17, -4, 0, 1 }, { "Wall", -17, -12, 0, 1 },
			{ "Room", -4, -1 }, { "Room", -4, -1, 1 }, { "Bridge", -1, 7, 0, 1 }, { "TowerSquare", -3, 0, 2 },
			{ "TowerRound", -20, -20, 1 }, { "TowerRound", 12, -20, 1 }, { "Room", -4, -20, 1 },
		},
		-- eight sides with slanted corners, a keep of four towers in the middle, a bridge to every side
		Star = {
			{ "SlantWall", 8, -16 }, { "SlantWall", 8, 8, 0, 3 }, { "SlantWall", -16, 8, 0, 2 }, { "SlantWall", -16, -16, 0, 1 },
			{ "Gate", -8, -17 }, { "Wall", 0, -16 }, { "Wall", 14, -8, 0, 1 }, { "Wall", 14, 0, 0, 1 },
			{ "Wall", 0, 14 }, { "Wall", -8, 14 }, { "Wall", -16, 0, 0, 1 }, { "Wall", -16, -8, 0, 1 },
			{ "TowerSquare", -6, -6 }, { "TowerSquare", 0, -6 }, { "TowerSquare", -6, 0 }, { "TowerSquare", 0, 0 },
			{ "Bridge", 6, 1 }, { "Bridge", -14, -3 }, { "Bridge", -3, 6, 0, 1 }, { "Bridge", 1, -14, 0, 1 },
			{ "TowerSquare", -6, -6, 1 }, { "TowerSquare", 0, -6, 1 }, { "TowerSquare", -6, 0, 1 }, { "TowerSquare", 0, 0, 1 },
			{ "Room", -4, -4, 2 }, { "TowerRound", -4, -4, 3 }, { "TowerSquare", -16, -4, 1 }, { "TowerSquare", 10, -2, 1 },
		},
		-- 60 parts: a stone curtain wall with a tall gatehouse, slanted at the back, round a marble palace that climbs to one high
		-- tower; bridges from the palace to the walls, stairs up from the yard
		Summit = {
			Open = { "29@1", "30@1" }, -- the doors of the palace (ways opened by hand: Util.CastlePlan)
			{ "TowerRound", -26, -22, 0, 0, "Stone" }, { "Wall", -18, -19, 0, 0, "Stone" }, { "TowerSquare", -10, -22, 0, 0, "Stone" },
			{ "Gate", -4, -21, 0, 0, "Stone" }, { "TowerSquare", 4, -22, 0, 0, "Stone" }, { "Wall", 10, -19, 0, 0, "Stone" },
			{ "TowerRound", 18, -22, 0, 0, "Stone" },
			{ "Wall", 22, -14, 0, 1, "Stone" }, { "Wall", 22, -6, 0, 1, "Stone" }, { "Wall", 22, 2, 0, 1, "Stone" }, { "SlantWall", 16, 10, 0, 3, "Stone" },
			{ "Wall", 8, 16, 0, 0, "Stone" }, { "Wall", 0, 16, 0, 0, "Stone" }, { "Wall", -8, 16, 0, 0, "Stone" }, { "Wall", -16, 16, 0, 0, "Stone" },
			{ "SlantWall", -24, 10, 0, 2, "Stone" }, { "Wall", -24, 2, 0, 1, "Stone" }, { "Wall", -24, -6, 0, 1, "Stone" }, { "Wall", -24, -14, 0, 1, "Stone" },
			-- the gatehouse and the front towers
			{ "TowerSquare", -10, -22, 1, 0, "Stone" }, { "TowerSquare", 4, -22, 1, 0, "Stone" }, { "Bridge", -4, -20, 1, 0, "Stone" },
			{ "TowerSquare", -10, -22, 2, 0, "Timber", "Pointed" }, { "TowerSquare", 4, -22, 2, 0, "Timber", "Pointed" },
			{ "TowerRound", -26, -22, 1, 0, "Stone" }, { "TowerRound", 18, -22, 1, 0, "Stone" },
			{ "TowerRound", -26, -22, 2, 0, "Timber", "Pointed" }, { "TowerRound", 18, -22, 2, 0, "Timber", "Pointed" },
			-- the palace
			{ "Room", -8, -2, 0, 0, "Marble" }, { "Room", 0, -2, 0, 0, "Marble" }, { "Room", -8, 6, 0, 0, "Marble" }, { "Room", 0, 6, 0, 0, "Marble" },
			{ "TowerSquare", -14, 1, 0, 0, "Marble" }, { "TowerSquare", 8, 1, 0, 0, "Marble" },
			{ "Bridge", -22, 3, 0, 0, "Marble" }, { "Bridge", 14, 3, 0, 0, "Marble" },
			{ "Room", -8, -2, 1, 0, "Marble" }, { "Room", 0, -2, 1, 0, "Marble" }, { "Room", -8, 6, 1, 0, "Marble" }, { "Room", 0, 6, 1, 0, "Marble" },
			{ "TowerSquare", -14, 1, 1, 0, "Marble" }, { "TowerSquare", 8, 1, 1, 0, "Marble" },
			{ "TowerSquare", -14, 1, 2, 0, "Marble" }, { "TowerSquare", 8, 1, 2, 0, "Marble" },
			{ "TowerSquare", -14, 1, 3, 0, "Marble", "Pointed" }, { "TowerSquare", 8, 1, 3, 0, "Marble", "Pointed" },
			{ "TowerSquare", -8, -2, 2, 0, "Marble", "Pointed" }, { "TowerSquare", 2, -2, 2, 0, "Marble", "Pointed" },
			{ "Room", -4, 6, 2, 0, "Marble" }, { "Room", -4, 6, 3, 0, "Marble" }, { "TowerRound", -4, 6, 4, 0, "Marble" }, { "TowerRound", -4, 6, 5, 0, "Marble", "Pointed" },
			-- the wall is higher at the back
			{ "SlantWall", 16, 10, 1, 3, "Stone" }, { "SlantWall", -24, 10, 1, 2, "Stone" }, { "Wall", 8, 16, 1, 0, "Stone" }, { "Wall", 0, 16, 1, 0, "Stone" },
			{ "Wall", -8, 16, 1, 0, "Stone" }, { "Wall", -16, 16, 1, 0, "Stone" },
			-- up from the yard
			{ "Stairs", 20, -12, 0, 0, "Stone" }, { "Stairs", -22, -12, 0, 0, "Stone" },
		},
	},

	HighFrom = 8, -- the graphics slider from which "High" counts

	-- parts kept for the next time: Keep once nothing has moved for TrimAfter seconds, until then as many as Quality.Singles
	Pool = { Keep = 400, TrimAfter = 20, TrimAFrame = 20 },

	-- ADMIN > TOOLS "Cube test" (Services.CastleTest)
	Test = {
		Folder = "CastleTest",
		Step = 0.2, -- seconds between two hits
		HitHeight = 3, -- studs above the part's foot: a monster's height
		Settle = 12, -- whole and quiet first: the looks get merged, and the numbers to compare with
		Crumble = 6, Hold = 3, HoldAt = 0.01, Gone = 3, Rebuild = 4.5, Rest = 2, -- seconds of each phase
		Rounds = 3,
		Empty = 3, -- seconds before they stand: the frame time without them
		Castle = "Summit", -- the 60 parts (Samples)
		Breaking = 5, -- parts that take hits: those on the ground nearest to the player
		Half = 3, HalfAt = 0.5, HalfHold = 6, -- then every third part of the castle is half broken for so long, and comes back
		Tiers = { 1, 4, 7, 10, 2, 5, 8, 3, 6, 9 }, -- how rich the rooms are furnished, one after the other
		OneAway = 34, -- studs in front of the player for the two small ones; what they are, as in Samples, their front at the player:
		-- a piece of wall and a gate, a tower with two rooms on top; the ground floor breaks, the rest falls
		One = {
			Break = { 1, 2, 3 },
			{ "Gate", -4, 0, 0, 0, "Stone" }, { "Wall", 4, 1, 0, 0, "Stone" }, { "TowerSquare", -10, -1, 0, 0, "Stone" },
			{ "TowerSquare", -10, -1, 1, 0, "Timber" }, { "TowerSquare", -10, -1, 2, 0, "Timber", "Pointed" },
		},
		-- rooms to walk through: a gate into a row of four, one per style, stairs up at the end, a tower with a ladder behind
		Rooms = {
			Open = { "2@1", "4@1" },
			{ "Room", -16, 0, 0, 0, "Stone" }, { "Room", -8, 0, 0, 0, "Timber" }, { "Room", 0, 0, 0, 0, "Sandstone" }, { "Room", 8, 0, 0, 0, "Marble" },
			{ "TowerRound", 0, 8, 0, 0, "Sandstone" }, { "TowerRound", 0, 8, 1, 0, "Sandstone", "Pointed" }, { "TowerSquare", -7, 8, 0, 0, "Timber" },
			{ "TowerSquare", -7, 8, 1, 0, "Timber", "Pointed" }, { "Stairs", 16, 0, 0, 0, "Marble" },
		},
	},
}

-- Stonework of their own for rolled structures (Data.CastleRooms Items). Like = the material it is nearest to (the second word there): what
-- isn't listed here is that one's, and so are floors, ceilings, ladders, grates and roofs (Util.CastleShapes), which cost no new looks then
local function like(base: string, own)
	for role, colors in pairs(Data.Styles[base]) do own[role] = own[role] or colors end
	own.Like = base
	return own
end
local BONE, BRASS = { rgb(240, 228, 200), rgb(228, 214, 182), rgb(247, 239, 218) }, { rgb(214, 158, 66), rgb(198, 142, 54), rgb(228, 176, 84) }
-- bones of a dragon on dark earth
Data.Styles.DragonboneBarricade = like("Sandstone", {
	Wall = { rgb(104, 62, 60), rgb(92, 54, 54), rgb(114, 70, 66) }, Base = { rgb(84, 56, 58), rgb(74, 48, 52), rgb(94, 64, 64) },
	Trim = BONE, Cream = BONE, Cap = BONE, Merlon = BONE, Band = { rgb(104, 62, 60), rgb(92, 54, 54) }, Slit = { rgb(46, 24, 32), rgb(40, 20, 28) },
})
-- black rock with fire in its cracks
Data.Styles.MagmaRampart = like("Stone", {
	Wall = { rgb(70, 62, 70), rgb(60, 53, 61), rgb(80, 71, 78), rgb(54, 48, 56) }, Base = { rgb(50, 44, 52), rgb(44, 39, 46), rgb(57, 50, 58) },
	Trim = { rgb(96, 84, 90), rgb(86, 75, 82) }, Merlon = { rgb(62, 55, 63), rgb(72, 64, 71) }, Window = { rgb(255, 132, 36), rgb(255, 168, 56) },
})
-- a clock the size of a castle: night blue plates, brass wheels
Data.Styles.StarwheelHall = like("Stone", {
	Wall = { rgb(58, 68, 112), rgb(51, 60, 101), rgb(66, 77, 124) }, Base = { rgb(62, 58, 76), rgb(54, 51, 68), rgb(71, 66, 85) },
	Trim = BRASS, Merlon = BRASS, Slit = { rgb(32, 34, 62), rgb(28, 30, 55) }, Window = { rgb(255, 214, 120), rgb(250, 198, 98) },
})

return Data
