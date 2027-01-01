-- Boss on a Leash: the last boss you beat (the first one of the world when you haven't beaten any), and it thinks it is a dog now.
-- It sits on the roof of a doghouse that is far too small for it, with a spiked collar on, and charges at the crowd till its chain is
-- out. CLANG. Then it runs round at the end of it, and the chain mows the lane. Every third time it remembers what it was.
-- Act: Services.Acts.BossOnALeash.
return {
	Id = "BossOnALeash", Name = "Boss on a Leash", Category = "Turret", Chance = 7e23, World = nil,
	Description = "It used to be the end of the wave. Now it knows sit.",
	Color = Color3.fromRGB(72, 104, 226),
	Mounts = { "Ground", "Roof", "Wall" },
	Act = {
		Label = "Boss on a Leash", Blurb = "The last boss you beat charges till its chain is out, and the chain mows down the lane",
		Every = 4.5, Range = 100, Full = 36, Bank = 16, Lob = true,
		Tags = {
			{ Key = "Charge", Label = "GOOD BOSS", Color = "Gold", Detail = "Runs through everybody in its way, to the end of its chain, and lands on its back" },
			{ Key = "Move", Label = "CHAIN SWEEP", Color = "Blue", Detail = "Runs round at the end of its chain, which hits everybody between the doghouse and it and trips some of them" },
			{ Key = "Big", Label = "TRUE SIZE", Color = "Red", Detail = "Every third time it grows as big as it ever was, and slams down" },
		},
		Chain = 74,                     -- studs, from the doghouse
		Go = 0.38, Run = 0.62,          -- seconds: down from its roof, and to the end of the chain
		Ahead = 44,                     -- studs: monsters nearer than that pull it less and less to the side
		Lands = 15,                     -- studs in front of it where it comes down
		Wide = 15,                      -- studs its charge is wide
		Yank = 0.52, Flop = 17,         -- seconds till it is up again; studs round it that feel it fall
		Turn = { 34, 84 },              -- degrees it runs round: a little to one side, and right through them to the other
		TurnFor = { 0.34, 0.8 },        -- seconds that takes
		Trip = 3, TripBy = { 9, 6, 0.6 }, -- so many it trips on every 12 degrees: studs along with it, studs high, seconds
		Reach = 8,                      -- studs the boss itself reaches past the end of its chain
		-- of its damage: the charge, the fall, the first sweep, the second
		Share = { 0.36, 0.16, 0.1, 0.38 },
		-- the big one, every third time
		BigEvery = 6.4, BigRun = 0.5,   -- seconds it is worth; seconds it runs
		BigAt = { 36, 56 },             -- studs from the doghouse, at least and at most
		Pump = 0.32, Roar = 0.42,       -- seconds: each of the three times it grows, and the roar
		Slam = { 18, 33, 48 },          -- studs: the ground shakes in three rings
		RingFor = 0.13,                 -- seconds from one to the next
		-- Piloting (docs/design-review/piloting/PLAN.md): you are the boss, and that is your ball. A press throws it where you point; run there, through as many
		-- of them as you can on the way, and catch it: you come down on them with all your weight, bigger every time. The third time as big as you ever were
		Pilot = {
			Pointer = "Point", Keys = { Move = "RUN", Button = "THROW BALL" }, Fetch = "FETCH!",
			Crowd = 1.03, Ghost = 0.75, Seat = { X = 4.4, Y = 0, Z = 0.8 }, Word = { X = 0.5, Y = 0.2 },
			Leap = 0.45,                                 -- seconds from its roof into the lane
			Speed = 46, Quick = 6, Soft = 7, Body = 4.5, -- studs a second, how soon it has that speed, studs before the point where it slows down, studs it keeps off walls
			Lead = 38, Slack = 4, Apart = 24,            -- studs your point is ahead of it at most; studs of chain that are always left; farther from the server's than this: pulled over
			Size = { 1.5, 1.9, 2.35 },                   -- how big it is: at first, after one catch, after two
			Wide = { 13, 15, 18 }, Again = 1.3, Run = 0.045, -- studs it runs over, seconds until it runs over the same one again, and the share of what it has saved up that is
			Trip = 1, TripBy = { 4, 5, 0.5 }, Trips = 0.16,  -- so many it sends head over heels every Trips seconds: studs aside, studs high, seconds (from their Grit)
			Fly = { 0.62, 0.021 }, Far = 15,             -- seconds the ball is in the air, and more for every stud; nearer than Far is no throw
			Catch = 9, Bound = 0.2,                      -- studs from where it comes down; seconds from the catch down to the ground
			Slam = { 12, 17, 21 }, Share = 0.7, Knock = { 3, 4, 0.4 }, -- studs a catch is felt (too near, the first, the second), its share of what is saved up; how it throws them
			-- the third: seconds till it comes down, studs of its three rings, seconds until it can run again
			True = { Wait = 0.52, Rings = { 18, 31, 44 }, After = 0.3 },
			Row = 3, Most = 7, Back = 0.75,              -- catches to the big one; seconds it saves up at most; seconds till a missed ball is back
			Full = 30, Good = 0.8, Spots = 2, Around = 15, -- as good as it gets: so much of what there is in the Spots thickest places (studs round them); who counts at most
			Score = { Catch = 0.3, Near = 0.12, Miss = 0.15 },
			Tell = 0.12,
			Glide = { 34, 42 },
			Camera = { Back = 33, Up = 30, Ahead = -1, Follow = 7, Turn = 1.1, Close = { 20, 40 }, Low = -89, High = 89, Fov = 58, Wide = 1.75, Dive = 0.6, Small = { Ahead = -4.5, Fov = 62 } },
		},
	},
}
