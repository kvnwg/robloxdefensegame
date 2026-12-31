-- The Hungry Chest: looks like a treasure chest. It spits gold onto the lane; monsters near it can't resist. Then jaws as wide as the
-- lane come up out of the ground round them and snap shut, and the chest on your wall munches. The dead leave bones and some gold, the
-- others are spat out chewed.
-- Act: Services.Acts.HungryChest.
return {
	Id = "HungryChest", Name = "Hungry Chest", Category = "Turret", Chance = 80e6, World = nil,
	Description = "Free gold! No questions asked. No answers given. Slight smell of goblin.",
	Color = Color3.fromRGB(255, 200, 61),
	Mounts = { "Ground", "Roof", "Wall" },
	Act = {
		Label = "Free gold", Blurb = "Lures monsters with gold, then swallows them; those that die leave extra Coins",
		Every = 2.4, Range = 54, Full = 22, Bank = 8, Lob = true,
		Tags = {
			{ Key = "Lure", Label = "CAN'T RESIST", Color = "Gold", Detail = "Its gold draws every monster within 17 studs; not flyers, ghosts and bosses" },
			{ Key = "Eat", Label = "CHOMPS", Color = "Orange", Detail = "Bites everything within 9 studs of the gold and swallows up to 7. What lives through it is spat out again" },
			{ Key = "Coins", Label = "EXTRA COINS", Color = "Yellow", Detail = "Monsters that die in it leave extra gold: at most a tenth of a wave's Coins" },
		},
		-- its own numbers
		Toss = 0.5,           -- seconds the gold flies
		Wait = 0.8,           -- seconds it lies there before the jaws come
		Lure = 17,            -- studs round it that monsters come from
		Bite = 9,             -- studs round it the jaws hit
		Swallow = 7,          -- monsters at once
		Gulp = 2.6,           -- the biggest that fits (its radius); others only get bitten
		Chew = 1.3,           -- seconds from the snap until they are back on the lane
		Snap = 0.45,          -- share of its damage in the snap; the rest is chewing
		Gold = 1,             -- extra Coins for each that dies in it (1 = what it was worth anyway)
		-- piloted (Data.Piloting; Util.PilotTricks): its mouth lies wide open at the foot of your wall and you look out of it. Three gold coins on
		-- the tongue: throw them, a trail that leads them in. The coins are out: the next press shuts it (so does one with the ring pulled
		-- back to its teeth, once somebody is in).
		Pilot = {
			Pointer = "Point", Keys = { Move = "AIM", Button = "COIN" },
			Crowd = 1.25,         -- it is paid for hitting many at most so much (Data.Piloting; bench -pAll)
			Seat = { X = 3.4, Y = 0, Z = 0.6 },
			Word = { X = 0.5, Y = 0.32 },
			Off = 2.5,            -- studs from the wall's foot to the rim of the mouth
			Rise = 0.35,          -- seconds until it lies open
			Coins = 3,            -- on the tongue
			Toss = 0.32,          -- seconds a coin flies
			Lies = 7,             -- seconds it lies there at most
			Patience = 5,         -- waiting for them to come is playing too: so many seconds after the last coin (Data.Piloting.Idle later it fights by itself)
			Lure = { R = 15, Of = 60, Every = 0.25 }, -- studs a coin draws them from; how far round the mouth it looks; how often (seconds)
			Pull = 8,             -- the ring pulled so near to the middle of the mouth, and somebody in it: a press shuts it before the coins are out
			Chew = 0.9,           -- seconds from one bite until the mouth is open again
			Spit = 8,             -- studs past its teeth it spits them out
			Turn = 25, After = 0.35, -- it lies where you point: so many degrees past it for so many seconds, while no coin is out (or with the first coin)
			Most = 4,             -- seconds of DPS it can save up for a bite
			Good = 24, Share = 0.5, -- a mouthful: that share of everybody round it, and never more than Good
			Strict = 1.2,         -- how good a bite is: how full it is, to that power
			Bored = 2.8, Off2 = 2.2, -- who has stood in it for so many seconds climbs out again, and stays away for so many
			Ripe = 2.1, Soon = 0.15, -- the best moment: when the first one has stood in it for so long; a bite at once is worth so much of that
			Score = 0.6,
			Glide = { 30, 44 },
			-- (in its mouth: Back and Up in studs from the middle of it, looking at a point Far out; it turns so many degrees at most to the Sides,
			-- the ring never goes further from the middle of the picture than Ring degrees, nor nearer than Near studs from the middle of the mouth;
			-- Away = so much further back and up while it chews)
			Camera = { Back = 5.5, Up = 12.5, Far = 30, Low = -89, High = 89, Fov = 64, Turn = 1.2, Loose = 22, Sides = 30, Ring = 40, Near = 6.5, Away = { 7, 10 },
				Side = -8, See = 0.8 },
		},
	},
}
