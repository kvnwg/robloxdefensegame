-- Dice Thrower: a giant cup on a board game shakes and throws a die as big as a monster, painted like the die its owner has
-- equipped. The number on top is how many explosions follow. A 1 is one sad puff; a 6 throws again at once.
-- Nothing is staked and nothing is lost: it is a die that is thrown, as in any board game. Act: Services.Acts.DiceThrower.
return {
	Id = "DiceThrower", Name = "Dice Thrower", Category = "Turret", Chance = 2e9, World = nil,
	Description = "Throws a giant die, painted like your own. The number on top is the number of explosions. A six throws again!",
	Color = Color3.fromRGB(122, 62, 190),
	Mounts = { "Ground", "Roof", "Wall" },
	Act = {
		Label = "Giant Die", Blurb = "Throws a giant die: the number on top is the number of explosions, and a six throws again",
		Every = 2.8, Range = 62, Full = 16, Bank = 9, Lob = true,
		Tags = {
			{ Key = "Blast", Label = "1 TO 6 BANGS", Color = "Orange", Detail = "The number on top of the die is how many explosions go off round it" },
			{ Key = "Again", Label = "SIX: AGAIN", Color = "Gold", Detail = "A six throws the next die at once" },
		},
		-- its own numbers
		Shake = 0.5,          -- seconds the cup rattles before the die flies
		Again = 0.62,         -- after a six the next throw comes in this share of Every
		Pack = 11,            -- studs: the crowd it aims at
		FlySpeed = 60,        -- studs a second through the air...
		FlyMin = 0.6,         -- ...but at least so many seconds
		Skip = 9,             -- studs it tumbles on from where it lands
		Tumble = 0.75,        -- seconds that takes
		Size = 3.4,           -- the die, in studs of a Common (x its ModelScale: 5.6)
		Squash = 7,           -- studs round the landing die that are hit
		Apart = 0.13,         -- seconds between two explosions
		Reach = 13,           -- studs from the die the explosions go off in
		Boom = 6,             -- studs of one explosion
		-- what a throw spends, in parts of Every: Land when it comes down and Each for every explosion (3.5 on average: 1 in all)
		Land = 0.23, Each = 0.22,
		-- piloted: you shake the cup and throw, and then you cheat a little: a big hand tips the die onto a better side
		Pilot = {
			Pointer = "Point", Keys = { Move = "AIM", Button = "SHAKE", Hold = true },
			Crowd = 1.15,         -- it is paid for hitting many at most so much (Data.Piloting; bench -pAll)
			Seat = { X = 3.4, Y = 0, Z = 1.6 },
			Word = { X = 0.5, Y = 0.26 },
			Big = 1.25,           -- the die, next to the one it throws by itself
			Speed = 52, Air = { 0.45, 0.8 }, -- studs a second through the air, but so many seconds
			Skew = 24,            -- degrees it lies turned away from you, so that you see two of its sides
			Rolls = 1,            -- so many times it goes over by itself
			Tip = 0.24,           -- seconds to go over onto another side
			Tips = 3,             -- so many pushes
			Fuse = 1.15, More = 0.7, -- seconds it waits for your first push, and for another one
			Early = 0.22,         -- seconds before it lies still that a push counts already
			Near = 9,             -- it doesn't come closer to the turret than that
			Hand = 6,             -- studs from its middle your hand goes at most
			Late = 0.2,           -- the server waits so much longer: your push is on its way
			Lead = 0.16, Apart = 0.085, -- its number counts: seconds to the first explosion, between two
			Shares = { Land = 0.14, Tip = 0.07 }, -- of what it saved up: when it comes down, each time it goes over; the rest: its explosions
			Few = 3,              -- a lower number than this leaves some of that for the next throw
			Most = 5, Fill = 1.8, -- seconds of DPS it can save up for one throw, and how many a second
			Strict = 2, Score = 0.4, -- how good: the number, 1 to 6, to that power; how much a throw counts
			Glide = { 34, 46 },
			Camera = { Back = 7, Up = 14, Side = -6.5, Low = -89, High = 89, Fov = 52, Turn = 1.6, Loose = 11, See = 0.95,
				Die = { Back = 15, Up = 15, Fov = 46, Over = 3.2, In = 0.75, Soft = 7, Leave = 10 }, -- while it lies there: from so far off, looking so far over it (the card), that much of the way there; you point farther off than Leave: back
				Small = { Die = { Back = 16, Up = 16, Fov = 46, Over = 2.2, In = 0.75, Soft = 7, Leave = 10 } } },
		},
	},
}
