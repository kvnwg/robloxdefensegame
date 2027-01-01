-- The Frog King: his tongue snaps up monsters (and anything that flies), he chews and spits out what still lives. Every bite makes him
-- fatter and stronger. Full, he leaps off his throne and belly-flops into the crowd. Act: Services.Acts.FrogKing.
return {
	Id = "FrogKing", Name = "The Frog King", Category = "Turret", Chance = 160e3, World = 4,
	Description = "Eats monsters, spits out the tough ones and gets fatter with every bite. Do not stand under him.",
	Color = Color3.fromRGB(99, 168, 60),
	Mounts = { "Ground", "Roof", "Wall" },
	Act = {
		Label = "Royal appetite", Blurb = "Eats monsters and gets fatter; full, he belly-flops the lane",
		Every = 0.95, Range = 50, Full = 13, Bank = 8, Grow = true, Lob = true,
		Tags = {
			{ Key = "Grow", Label = "GETS FAT", Color = "Gold", Detail = "Every monster he bites makes him stronger, up to 1.5x, until he is full and jumps" },
			{ Key = "Blast", Label = "BELLY FLOP", Color = "Orange", Detail = "Full, he leaps into the crowd and lands on everything within 10 studs" },
			{ Key = "Eat", Label = "EATS", Color = "Blue", Detail = "Up to 3 at once, fliers first. What lives through the chewing is spat out again" },
		},
		-- its own numbers
		Tongue = 0.13,        -- seconds the tongue takes to get there
		Sticky = 2.8,         -- studs round its tip: what sticks to it
		Mouthful = 3,         -- monsters at once
		Gulp = 2.1,           -- the biggest that fits (its radius); others only get licked, which hurts too
		Chew = 1.2,           -- seconds from the tongue to being back on the lane
		Bite = 0.65,          -- seconds of DPS a mouthful gets; the rest is saved up for the jump
		Again = 3.6,          -- seconds until he goes for the same one again
		Belly = 9,            -- monsters until he is full
		Leap = 34,            -- studs he jumps at most
		Crouch = 0.4, Air = 0.8, Lie = 0.55, Home = 0.85, -- seconds of the jump: gathers himself, in the air, lies there, back
		Flop = 10,            -- studs round where he lands
		-- piloted (Data.Piloting): a click is a tongue; full, a click is a jump to the ring, and a click as he lands is a bounce to where it is then
		Pilot = {
			Pointer = "Point", Keys = { Move = "LOOK", Button = "SNAP" },
			Jump = "JUMP", Bounce = "BOUNCE", -- the button when he is full, and while he can bounce on
			Crowd = 1.2,          -- it is paid for hitting many at most so much (Data.Piloting; bench -pAll)
			Seat = { X = 3.6, Y = 0, Z = 0.4 },
			Word = { X = 0.3, Y = 0.58 }, -- where the words come up
			Every = 0.4,          -- seconds from one tongue to the next (a click sooner waits for it)
			Tongue = 0.09,        -- seconds it takes to get there
			Reach = 2.4,          -- studs round the ring's middle: it goes for the nearest there (a flyer first)
			Sticky = 3.6,         -- studs round its tip: what sticks to it (at most Act.Mouthful); monsters walk about 4.5 apart
			Again = 3.2,          -- seconds until he goes for the same one again
			Belly = 10,           -- monsters until he is full
			Bite = 0.55,          -- so much of the damage there is goes into the bites, the rest is saved up for the jump
			Saved = 7,            -- at most so many seconds of it
			Crouch = 0.08, Air = 0.62, Lie = 0.5, Home = 0.5, -- seconds of the jump
			High = 0.62,          -- his jumps go so much less high (he stays in the picture)
			Bounces = 2,          -- so often he can bounce on
			Early = 0.32,         -- a click so many seconds before he lands counts already
			Sharp = 0.07, Late = 0.35, -- as good as it gets: so many seconds off at most; so many more, and the bounce counts for nothing much
			Far = 24,             -- studs one bounce goes at most
			Pays = { 0.5, 0.6, 1 }, -- what a landing gets of what is saved up: the first one, the second, the third
			Less = 0.45,          -- a tongue counts so much less for everybody who isn't on it (there is room for Act.Mouthful)
			Brisk = 0.08, Slow = 0.5, -- a tongue so soon after he could counts fully; so many seconds later only half
			Good = 14,            -- so many under him: as good as it gets
			First = 0.6,          -- a landing counts so much, and fully the second time he bounced on
			Score = { Snap = 0.09, Miss = 0.04, Flop = 0.16, Bounce = 0.16 }, -- how much each counts
			Camera = { Back = 11, Up = 11.5, Side = -5.6, Low = -60, High = -6, Fov = 58, Lift = 8,
				Small = { Back = 13, Up = 14.5 } },
		},
	},
}
