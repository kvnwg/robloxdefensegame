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
	},
}
