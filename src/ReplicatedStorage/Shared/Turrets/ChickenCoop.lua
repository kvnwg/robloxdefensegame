-- Chicken Coop: angry chickens hop out, run at the monsters and peck. Trodden down, a chicken leaves an egg, and the egg goes off.
-- Act: Services.Acts.ChickenCoop; the chickens are helpers (Services.TurretHelpers).
return {
	Id = "ChickenCoop", Name = "Chicken Coop", Category = "Turret", Chance = 85, World = nil,
	Description = "Angry chickens run out and peck. One that gets trodden on leaves an egg. The egg is angry too.",
	Color = Color3.fromRGB(217, 72, 59),
	Mounts = { "Ground", "Roof", "Wall" },
	Act = {
		Label = "Angry chickens", Blurb = "Chickens run at monsters and peck; one that falls leaves an egg that explodes",
		Every = 2, Range = 46, Full = 4,
		Tags = {
			{ Key = "Helpers", Label = "CHICKENS", Color = "Gold", Detail = "Up to 4 chickens at once run out to the monsters and peck them" },
			{ Key = "Blast", Label = "EGG BOMBS", Color = "Orange", Detail = "A chicken that is trampled, or can't reach a flyer, leaves an egg that explodes" },
		},
		-- its own numbers
		Hens = 4,             -- chickens out at once
		Speed = 17,           -- studs a second
		Out = 0.55,           -- seconds from the hatch to the ground (more from a wall: Fall studs a second)
		Fall = 26,
		Flutter = 24,         -- studs a second she flutters over to one that flies
		Life = 9,             -- seconds a chicken stays out
		Hearts = 2.2,         -- it falls after monsters trod on it for so long (every monster counts)
		Reach = 0.7,          -- studs from a monster it pecks from
		PeckEvery = 0.4,
		Pecks = 0.6,          -- this share of what it has is for pecks...
		PeckTimes = 9,        -- ...so many of them; the egg gets all that is left
		Fuse = 0.8,           -- seconds till the egg goes off
		Blast = 4.5,          -- studs
		-- piloted (Data.Piloting): a pen. Hold and draw a line of corn over the lane; let go and four hens rush out along it, eating the corn and leaving an egg
		-- wherever a grain was. The next press sets the eggs off, one after another, and already draws the next line. Left alone they go off by themselves
		Pilot = {
			Pointer = "Point", Keys = { Move = "AIM", Button = "DRAW", Hold = true }, Boom = "BOOM!",
			Crowd = 1.13,         -- it is paid for hitting many at most so much (Data.Piloting; bench -pAll)
			Seat = { X = 4.4, Y = 0.7, Z = 0.4 },
			Gap = 3.6, Most = 10, -- studs from egg to egg, and how many
			Hens = 4, Big = 1.35, Apart = 0.09, -- that run it one behind the other, seconds apart
			Out = 0.35, Run = 46, -- seconds from the hatch to where the line starts, studs a second along it
			Wait = 1.9,           -- seconds the eggs lie there before they go off by themselves
			Chain = 0.05,         -- seconds from one bang to the next
			Radius = 4.4,         -- studs round an egg
			Toss = 2.6, High = 3.4, -- studs it throws them off the line, and how high (paid from their Grit)
			Full = 22, Good = 6,  -- monsters in one line to be as good as it gets, and from how many it is worth a word
			Score = { Hit = 0.4, Miss = 0.25 },
			Glide = { 26, 36 },   -- studs the pointer goes for a radian of your hand: across, and away from you
			Camera = { Back = 9, Up = 16, Side = -7, Low = -89, High = 89, Fov = 52, Turn = 1.3, Loose = 11, See = 0.85 },
		},
	},
}
