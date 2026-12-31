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
		-- What a show gives up, step by step, once that isn't enough: it is posed in every so many frames; this share of its loose cubes and
		-- dust; its small movements in steps so much coarser than a pixel. Costs = about what is left of its cost (for reckoning only).
		Levels = {
			{ Every = 1, Cubes = 0.5, Coarse = 3, Costs = 0.8 },
			{ Every = 2, Cubes = 0.35, Coarse = 3, Costs = 0.42 },
			{ Every = 3, Cubes = 0.2, Coarse = 4, Costs = 0.28 },
		},
		OwnMost = 2,          -- your own turrets never go further than this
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

	-- the running lamps on the foot of a Mythic or rarer turret (TurretKit:Trim)
	Lamps = { Hz = 7, Dim = 0.55 }, -- steps a second; how dark the others are

	-- What the server writes on a monster (docs/design-review/castle/TURRET-BUILD.md, "Show messages"). The only place these
	-- names are written on the client.
	Attr = { Kind = "HoldKind", Until = "HoldUntil", Shrug = "ShrugAt", Burn = "BurnUntil", Soak = "SoakUntil",
		Tiny = "TinyUntil", TinyTo = "TinyTo" }, -- (shrunk until then, to this share of its size)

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
		ShrugSeconds = 0.35, ShrugBy = 0.13,
		Marks = 14, MarkHz = 4, MarkRadius = 120, -- burning and soaked monsters: how many, how often, how near
	},
}
