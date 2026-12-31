-- CastleParts: the numbers of castle parts made of cubes (the castle rework, docs/design-review/castle/PROPOSAL.md and
-- BUILD.md part B; user requests 2026-12-31: "made of voxels and actualyl crumble as they are being destroyed", "and then
-- rebuild when they regen", "even if they are just a tiny bit left, they still need to be fully destroyed before the enemy
-- can move on from that piece"). Step 0, a test: nothing in the running game uses it but ADMIN > TOOLS "Cube test".
-- The maths: Util.CastleParts. The drawing: Controllers.CastleCubesController. The test: Services.CastleTest.
-- Sizes are in cubes (Cells, rows) unless a line says studs.
local rgb = Color3.fromRGB

return {
	Tag = "CastlePart", -- CollectionService tag of a Model to draw; its PrimaryPart is the solid box (floor to walk)
	Cube = 1.5, -- studs
	Variants = 3, -- looks per shape and style (Seed picks one); each is worked out once and kept
	LastFrac = 0.05, -- the last row along the ground stands from here down to 0 health

	-- Cells = { along X, up, along Z }; the front (a room's door) is -Z. The box a player stands on is exactly this big;
	-- battlements and roofs rise above it. Last = what stands to the very end: the Middle row of a solid wall, the whole
	-- Ring of a room.
	Shapes = {
		Wall = { Cells = { 8, 6, 3 }, Last = "Middle" },
		Room = {
			Cells = { 8, 6, 8 }, Hollow = true, Last = "Ring",
			Door = { Width = 2, Height = 4 },
			Window = { Width = 2, Height = 2, Row = 2 }, -- in every wall but the door's
		},
	},
	-- What is on top (model attribute Roof): battlements all round, a pointed roof, or nothing (a part stands on it)
	Roofs = { "Battlements", "Pointed", "Flat" },
	Eave = 1, -- cubes a pointed roof sticks out over the wall

	-- How the cubes of a whole part are merged into blocks, so it reads as masonry of cubes and not as a flat slab:
	-- { wide, high, weight }. Neighbouring blocks never share a shade.
	Blocks = {
		Ashlar = { { 2, 1, 5 }, { 1, 1, 2 }, { 2, 2, 2 }, { 1, 2, 1 }, { 3, 1, 2 } },
		Planks = { { 4, 1, 3 }, { 3, 1, 4 }, { 2, 1, 3 } },
		Courses = { { 2, 1, 6 }, { 1, 1, 1 }, { 3, 1, 2 } },
		Slabs = { { 2, 2, 5 }, { 3, 2, 2 }, { 2, 1, 2 }, { 1, 2, 1 } },
	},
	-- Studs the faces that show lie back from the part's own box: one of Relief per block and per cube, plus RoleInset, so
	-- every edge catches the light and the trims stand out. Never past the box: parts that touch never overlap.
	Relief = { 0, 0.05, 0.1 },
	RoleInset = { Wall = 0.1, Window = 0.3, Merlon = 0.05, Floor = 0.03 },
	Groove = 0.035, -- studs a cube is smaller on every side: the joints between cubes
	RoleGroove = { Roof = 0 }, -- a roof has no filling behind it: open joints would let daylight through
	CoreInset = 0.5, -- behind the joints lies a dark filling, this far inside; Core = its colour against the first wall colour
	Core = 0.45,
	RoofLap = 0.25, -- studs a roof's step reaches down behind the step below it, so no daylight shows between them
	StepHeight = 0.3, -- a room's doorstep: flat stones this high

	-- Styles: colours per role (blocks take one each at random, Tint varies a single cube a little) and
	-- which blocks its walls are laid in.
	Styles = {
		Timber = {
			Blocks = "Planks",
			Wall = { rgb(160, 112, 63), rgb(143, 98, 54), rgb(173, 123, 71), rgb(151, 104, 58) },
			Trim = { rgb(99, 67, 31), rgb(110, 75, 38) },
			Floor = { rgb(185, 138, 87), rgb(171, 125, 75) },
			Roof = { rgb(200, 105, 58), rgb(180, 90, 47), rgb(190, 97, 52) },
			Window = { rgb(255, 204, 120) },
		},
		Stone = {
			Blocks = "Ashlar",
			Wall = { rgb(179, 175, 166), rgb(165, 161, 153), rgb(191, 186, 176), rgb(153, 149, 142) },
			Trim = { rgb(216, 208, 191), rgb(205, 197, 179) },
			Floor = { rgb(168, 123, 76), rgb(153, 112, 63) },
			Roof = { rgb(63, 112, 180), rgb(54, 98, 159), rgb(58, 105, 170) },
			Window = { rgb(255, 207, 122) },
		},
		Sandstone = {
			Blocks = "Courses",
			Wall = { rgb(217, 176, 116), rgb(204, 160, 100), rgb(226, 188, 131), rgb(210, 168, 108) },
			Trim = { rgb(178, 112, 66), rgb(166, 102, 58) },
			Floor = { rgb(168, 123, 76), rgb(153, 112, 63) },
			Roof = { rgb(46, 139, 139), rgb(38, 122, 124), rgb(42, 131, 132) },
			Window = { rgb(255, 196, 110) },
		},
		Marble = {
			Blocks = "Slabs",
			Wall = { rgb(236, 231, 220), rgb(224, 217, 202), rgb(244, 240, 231), rgb(230, 223, 209) },
			Trim = { rgb(224, 174, 73), rgb(210, 159, 60) },
			Floor = { rgb(185, 138, 87), rgb(171, 125, 75) },
			Roof = { rgb(217, 86, 111), rgb(196, 71, 95), rgb(207, 79, 103) },
			Window = { rgb(255, 214, 138) },
		},
	},
	-- Roles that aren't in a style's own list take another's: battlements are wall
	RoleOf = { Merlon = "Wall" },
	Material = { Default = "SmoothPlastic", Window = "Neon" },
	Tint = 0.05, -- a single cube is up to this much lighter or darker than its block

	-- The order cubes go in (Util.CastleParts.Order), in cubes: far from the hits counts Spread a cube, low counts RowStep a
	-- row. Spread over RowStep = how deep the bite where it is hit gets before the rest starts to go.
	Crumble = {
		Spread = 1.7, RowStep = 1.5, Ragged = 1.6,
		HitHeight = 0.35, -- height counts this much in the distance to a hit
		BaseLate = 40, CarryLate = 200, LastLate = 1000, -- the bottom row, what carries something, the last row
		RoofEarly = 4, -- roofs go this much sooner
		Reach = 3, -- a floor or roof cube hangs at most this many cubes from one that rests on something
	},

	-- Building back up (Util.CastleParts.Rise): row by row, from the middle of a row outwards, a little ragged
	Rebuild = {
		RowStep = 6, Sweep = 0.35, Ragged = 2.5,
		Seconds = 3, -- from nothing to whole
		Fly = 0.45, -- of those, the flight of one cube: out of the ground beside the part, in an arc, into its place
		From = { 2, 6 }, -- studs outside the part it starts from
		Arc = 4, -- studs the arc rises above the straight line
		Spin = 5, -- radians a second while it flies
	},

	-- How a part follows its health (CastleCubesController)
	Break = {
		Tick = 0.1, -- a part changes this often (seconds); the cubes that go next light up for one tick first
		Beats = 6, -- parts hit together change in turn, spread over this many moments of a tick
		CatchUp = 0.2, -- seconds until what stands matches the health
		Chunk = 0.12, -- this share of a part lost at once breaks out as one lump, pushed harder
		HitsEvery = 0.25, -- a new hit changes the order at most this often
		HitsKept = 5, HitApart = 2, -- the last hits that count, and how far apart (studs) they must be to count as two
		Loose = 8, LooseTilt = 3, LooseShift = 0.05, -- the next cubes to go sit crooked (degrees, studs)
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
		DustEvery = 0.12, DustPuffs = 6, Dust = 7, -- seconds between puffs, puffs that can hang at once, particles each
		SoundEvery = 0.16,
		BreakSound = "Break", BreakVolume = 0.6, -- names in Data.Audio.Sfx; volumes x theirs
		BuildSound = "AssembleTick", BuildVolume = 0.5, DoneSound = "AssembleLock", DoneVolume = 0.6,
	},

	-- Whole parts as one mesh: every cube of a look merged into one part (and its windows into another) on the player's
	-- machine, one look after the other, the way the monsters' parts are merged. Until a look is ready, or if Roblox
	-- can't merge it, its parts are drawn as blocks. (ADMIN > TOOLS "Cube test: merged looks on / off" compares the two.)
	Bake = {
		Enabled = true, Chunk = 80, -- cubes made a frame
		Gap = 0.1, -- seconds between two looks
	},

	-- Caps by quality: High = the player's graphics slider at 8 or more, Low = Settings > Performance, Phone = touch only.
	-- Singles = cubes standing one by one (a part that would go over is drawn in blocks), Split = parts drawn that way at
	-- once, Moving = cubes in the air (over it they just go or come), Setup = parts placed a frame, Hot / Dust = on or off
	Quality = {
		High = { Singles = 2600, Split = 14, Moving = 280, Setup = 260, Hot = true, Dust = true },
		Normal = { Singles = 1700, Split = 9, Moving = 180, Setup = 180, Hot = true, Dust = true },
		Low = { Singles = 500, Split = 3, Moving = 50, Setup = 80, Hot = false, Dust = false },
		Phone = { Singles = 700, Split = 4, Moving = 70, Setup = 80, Hot = true, Dust = true },
	},
	HighFrom = 8, -- the graphics slider from which "High" counts

	-- parts kept for the next time: Keep once nothing has moved for TrimAfter seconds, until then as many as Singles
	Pool = { Keep = 400, TrimAfter = 20, TrimAFrame = 20 },

	-- ADMIN > TOOLS "Cube test" (Services.CastleTest)
	Test = {
		Folder = "CastleTest",
		Step = 0.2, -- seconds between two hits
		HitHeight = 3, -- studs above the part's foot: a monster's height
		Settle = 12, -- whole and quiet first: the looks get merged, and the numbers to compare with
		Crumble = 6, Hold = 3, HoldAt = 0.01, Gone = 2, Rebuild = 4, Rest = 2, -- seconds of each phase
		Rounds = 3,
		-- 60 parts: a square of rooms and walls round the plaza
		Empty = 3, -- seconds before they stand: the frame time without them
		Side = 7, -- parts along one side between two corners (odd: a tower stands in the middle)
		Towers = 5, MiddleTowers = 4, -- storeys of the corner towers and of those in the middle of a side
		Styles = { "Stone", "Timber", "Sandstone", "Marble" }, -- one per side
		Breaking = 5, -- parts that take hits
		OneAway = 24, -- studs in front of the player for "one wall"
	},
}
