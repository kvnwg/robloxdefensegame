-- TurretShow: the client side of the new turrets (Controllers.TurretShowController and its Folder TurretFx): who is posed how
-- often, how many loose things there may be, and how a held monster looks. What each rarity may show is TurretActRules.ShowByTier.
return {
	-- a turret is posed every frame up to Near studs from the camera, FarHz times a second up to Far, and not at all past it
	-- or when it is out of view (then only its throws go on)
	Near = 90,
	Far = 260,
	FarHz = 15,
	ThrowFar = 340,        -- things in the air are drawn up to here

	-- What all shows together may move on one client (Controllers.TurretFx.Director).
	Budget = {
		Desktop = 900, Phone = 500, Low = 400, -- parts in a frame (Low: Settings > Performance, on any device)
		Share = 0.92,         -- it hands out so much of that: what begins all of a sudden fits into the rest
		-- What a show gives up, step by step, once that isn't enough: it is posed in every so many frames; this share of its loose cubes and
		-- dust; its small movements in steps so much coarser than a pixel. Costs = about what is left of its cost (for reckoning only).
		Levels = {
			{ Every = 1, Cubes = 0.5, Coarse = 3, Costs = 0.8 },
			{ Every = 2, Cubes = 0.35, Coarse = 3, Costs = 0.42 },
			{ Every = 3, Cubes = 0.2, Coarse = 4, Costs = 0.28, Slow = 0.4 },
		},
		SlowFps = 40, SlowEvery = 2, -- under so many frames a second (most phones) nothing is posed less than every second one; Slow = what it costs then
		OwnMost = 2,          -- your own turrets never go further than this
		Acts = 1500,          -- a castle's special room in the middle of its one action counts so much more, an idle one so much less
		PerStud = 10, PerTier = 60, -- who is more important, of two players' turrets in view: nearer by so many points a stud, rarer by so many a tier
		Every = 0.25,         -- seconds between two looks at who pays
		Wait = 3, Calm = 2.5, -- seconds a show keeps what it began with at most; seconds it must fit before anybody gets more again
		Memory = 0.6,         -- seconds in which a show that is over is forgotten (about)
	},
	-- What this player could see of it (Controllers.TurretFx.Eye): what moved less than so many pixels stays where it is; the picture is
	-- reckoned so much wider than it is; nothing is closer to the eye than Nearest studs
	Eye = { Pixels = 0.6, Wider = 1.12, Nearest = 4 },

	LowShare = 0.4,        -- Settings > Performance: this much of the loose cubes
	MaxThrows = 90,        -- things flying or rolling at once, all turrets together
	OwnThrows = 25,        -- the last so many of them only for your own turrets
	MaxCubes = 160,        -- single cubes (s:Cube) at once, all turrets together (Low: x LowShare)
	MaxBeams = 40,         -- beams of light at once, all turrets together
	SpareProps = 12,       -- thrown things of one kind kept for the next throw
	MaxActors = 260,       -- helpers and other posed things (s:Actor) at once, all turrets together: only a stop for something gone wrong, a show
	                       -- without its train is no show (what they cost is the Budget's matter)
	OwnActors = 60,        -- the last so many of them only for your own turrets
	SpareActors = 24,      -- of one kind kept
	MaxRopes = 70,         -- ropes, tongues and trunks (s:Rope) at once, all turrets together

	-- the whole picture for a moment (s:Lens, Controllers.TurretFx.Lens; Infinite only): seconds to fade in and out, seconds between
	-- two of them, whichever turrets start them, and the cinema bars (behind the HUD), as a strip of film with holes
	Lens = { In = 0.18, Out = 0.35, Gap = 7, Order = -10, BarColour = Color3.fromRGB(12, 11, 16), HoleColour = Color3.fromRGB(232, 222, 200),
		-- a bone with a name on a chain that drops in from the top (look.Tag): where (share of the screen's width), how far down its
		-- middle hangs (share of the height), seconds it falls and is pulled up again, degrees and speed it swings
		Tag = { X = 0.22, Y = 0.34, In = 0.3, Out = 0.22, Swing = 15, Hz = 1.5, Calm = 2.4, Wide = 330, High = 104, Links = 6,
			Bone = Color3.fromRGB(255, 233, 178), Edge = Color3.fromRGB(58, 32, 20), Ink = Color3.fromRGB(74, 38, 22), Sub = Color3.fromRGB(196, 44, 52), Chain = Color3.fromRGB(240, 181, 69) } },

	-- the last seconds again as light (s:Film, s:Replay, s:Echo; Controllers.TurretFx.Replay)
	Replay = {
		Hz = 10, Seconds = 3.2,  -- pictures a second, and how far back they go
		MaxFilmed = 110,         -- parts on one picture
		MaxLit = 84,             -- blocks of light at once, all reels and echoes together (Low: x LowShare)
		Small = 0.8,             -- studs: anything smaller isn't filmed
		Body = 5,                -- blocks one monster's echo is made of
		Jump = 45,               -- studs from one picture to the next: farther than that it is another thing
	},

	-- The biggest shows take turns on the lane (Services.ActTurns): seconds one waits at most until the others are done, seconds between
	-- two of them, seconds after which one that doesn't ask any more is forgotten
	Turns = { Wait = 4, Gap = 0.2, Forget = 2.5 },

	-- a boss of the game as a turret's animal (s:Pet; Controllers.TurretFx.Pets). At Size 1 it fits into Wide x High x Long studs.
	Pets = {
		Wide = 10, High = 8.5, Long = 12, Over = 1.3, -- (up to so much more in one direction, when it is thin in the others)
		AllFours = 58,           -- degrees one that walks upright bends down to run on all fours
		Stride = 0.85,           -- radians the legs swing at a gallop
		Sit = 0.62, SitUpright = 0.72, -- how far it lowers itself to sit, x the length of its legs
		Step = 0.05,             -- its size is written again when it changed by this much
		Far = 340,               -- studs from the camera: not drawn past it
		Clear = 6,               -- whoever is closer to it than this sees through it
	},

	-- the running lamps on the foot of a Mythic or rarer turret (TurretKit:Trim)
	Lamps = { Hz = 7, Dim = 0.55 }, -- steps a second; how dark the others are

	-- What the server writes on a monster (docs/design-review/castle/TURRET-BUILD.md, "Show messages"). The only place these
	-- names are written on the client.
	Attr = { Kind = "HoldKind", Until = "HoldUntil", Shrug = "ShrugAt", Burn = "BurnUntil", Soak = "SoakUntil",
		Tiny = "TinyUntil", TinyTo = "TinyTo", -- (shrunk until then, to this share of its size)
		Coat = "Coat" }, -- ("Frosted 1234.5": what it wears, until when; Services.Combos)

	-- Shrunk monsters (Controllers.TurretFx.Tiny)
	Tiny = {
		Seconds = 0.42, Wobble = 9, -- how long it takes, down and up again, and how much it wobbles
		Hz = 24, MaxAFrame = 8,     -- changes of size: a monster's a second, all monsters' a frame
		Radius = 150,               -- farther from the camera than this it is one change
	},

	-- How held monsters look (Controllers.TurretFx.Held). Times in seconds, lengths x the monster's size, angles in degrees.
	Held = {
		In = 0.16, Out = 0.2,       -- easing into and out of the pose
		BeatsPerSecond = 2,         -- one beat for every dancer (and the disco), counted from server time
		Unknown = "Stuck",          -- a kind this client doesn't know is shown as this one
		GoneMax = 2.6,              -- a monster hidden longer than this is shown whatever the server says
		BackSeconds = 0.5,          -- the tumble it comes back with
		BackHigh = 1.6,
		LandSeconds = 0.45,         -- one a show carried to the end gets up again
		Upside = { High = 14, Fall = 0.35 }, -- falling up (Snow Globe): studs; how much of the time each fall takes
		Globe = { High = 13.5, Rise = 0.22, Fall = 0.26 }, -- the same in the globe somebody shakes: studs; seconds up and down
		ShrugSeconds = 0.35, ShrugBy = 0.13,
		Marks = 14, MarkHz = 4, MarkRadius = 120, -- burning and soaked monsters: how many, how often, how near
	},
}
