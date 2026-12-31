-- Grit: the one shared limit on holding, slowing and moving monsters (user request 2026-12-31: "make sure they don't get
-- too op, liuke for example being able to chain CC enimies later on wil make the game unfair"; contract in
-- docs/design-review/castle/TURRET-BUILD.md "Not too strong"). Everything that stops, slows, pushes, pulls or throws a
-- monster pays from it: hit stops (D22), war bells, frost, and every new turret that holds or moves. Util.Grit does the
-- maths, EnemyService (Hold, Move, Take, Slow, Lure, Tempt, Fling, Damage) is the only way in. Tested: tools/turrets/grit_tests.luau.
-- Each monster has two allowances that refill by themselves all the time:
--   Hold  seconds it can still be made to stand (dance, slip, sleep, hit stops, and the time it spends in the air)
--   Move  studs it can still be pushed, pulled or thrown
-- However many turrets work on one monster, over T seconds it stands at most Hold.Full + Hold.Refill x T of them: at
-- least 70% of the time it walks on (82% at the last wave), and it walks much faster than the studs refill, so nobody
-- is pushed back for good. The rare-pull cutscene's freeze and shatter (EnemyService:Freeze / Knockback) are a moment of
-- the game, not a turret, and don't pay.
return {
	-- the refill falls from its early value to its late one between these waves (tighter in later waves)
	Ramp = { From = 50, To = 100 },

	Hold = {
		Full = 3,                          -- seconds a fresh monster can be held in one go
		Refill = { Early = 0.30, Late = 0.18 }, -- seconds back a second
		Min = 0.4,                         -- no hold shorter than this: less left and the monster shrugs it off
		StopShare = 0.5,                   -- hit stops may only use the allowance above this share of Full (so steady fire
		                                   -- alone never eats what a real hold needs)
	},

	Move = {
		Full = 36,                         -- studs
		Refill = { Early = 2, Late = 1.2 }, -- studs back a second...
		SpeedShare = 0.25,                 -- ...but never more than this share of the monster's own walking speed
		Min = 3,                           -- studs: a move shortened to less than this is shrugged off
		MinSeconds = 0.15,                 -- a move is never quicker than this (a longer one pays its seconds from Hold)
		-- where a thrown monster may come down (EnemyService:Move, Util.LaunchPadMath.FlingLanding)
		MaxClimb = 12,                     -- studs the ground there may be higher or lower than where it stood
		MaxRadius = 420,                   -- studs from the map centre
		ClearTop = 0.5,                    -- an arc clears what it flies over by this much
	},

	-- a lure (the hungry chest: EnemyService:Tempt): the monster still walks and still hits what it touches, so a second of it
	-- costs only a Share of a second of Hold: with nothing else on it, it can be lured 60% of the time, 36% at the last wave
	Lure = { Share = 0.5, Min = 1 }, -- Min: seconds; with less left it can resist

	-- slows don't add up: the strongest counts, and a monster never goes slower than this share of its speed
	Slow = { MinFactor = 0.6 },

	-- at most this share of the living monsters is held at one moment (never fewer than AtLeast may be)
	Share = { Of = 0.30, AtLeast = 12 },

	-- what a second of holding or a stud of moving costs. Bosses are never moved at all.
	Cost = { Normal = 1, Elite = 1.5, Boss = 3 },

	-- a monster that shrugs something off shakes for a moment (attribute ShrugAt), at most this often (seconds)
	ShrugEvery = 1,
}
