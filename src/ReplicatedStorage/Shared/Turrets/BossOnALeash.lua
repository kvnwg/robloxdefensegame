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
	},
}
