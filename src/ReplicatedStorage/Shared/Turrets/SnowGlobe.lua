-- Snow Globe (Snow): a giant globe with a little castle in it. It snows on the crowd, and every few seconds the globe is shaken upside
-- down, and so is a round piece of the lane: the monsters fall up, and then they fall down. Act: Services.Acts.SnowGlobe.
return {
	Id = "SnowGlobe", Name = "Snow Globe", Category = "Turret", Chance = 2.5e13, World = 3,
	Description = "Shakes a round piece of the lane upside down. Monsters fall up. Then they fall down.",
	Color = Color3.fromRGB(170, 220, 245),
	Mounts = { "Ground", "Roof", "Wall" },
	Act = {
		Label = "Upside Down", Blurb = "Turns a round piece of the lane upside down: monsters fall up, then down again",
		Every = 1.1, Range = 66, Full = 28, Bank = 11, Lob = true,
		Tags = {
			{ Key = "Hold", Label = "UPSIDE DOWN", Color = "Cyan", Detail = "Monsters fall up into the sky and land on their heads. Bosses and heavy ones stay down and get the snow" },
			{ Key = "Blast", Label = "BLIZZARD", Color = "Blue", Detail = "Between two shakes it snows hard on the crowd; snow puts fires out" },
		},
		-- its own numbers
		ShakeEvery = 7,       -- seconds
		Warn = 0.8,           -- seconds the globe tips and the dome of glass comes down over the lane
		Radius = 15,          -- studs of the lane
		Up = 1.7,             -- seconds from falling up to being down again (as their Grit allows); how high: TurretShow Held.Upside
		ShakeShare = 0.66,    -- of its DPS is for the shakes...
		TopShare = 0.22,      -- ...and this much of a shake for the bump at the top
		SnowShare = 0.5,      -- what the snow between them spends (the purse sees to the sum)
		SnowRadius = 7.5,
		SnowFly = 0.6,        -- seconds a snow cloud is on its way
		-- piloted (Data.Piloting): you hold it. Put the globe over them, shake it as hard as you can, and bang it down again
		Pilot = {
			Pointer = "Point", Keys = { Move = "AIM", Button = "GRAB", Hold = true }, Shake = "SHAKE!",
			Crowd = 1.05,         -- it is paid for hitting many at most so much (Data.Piloting; bench -pAll)
			Seat = { X = 4.6, Y = 0, Z = 1 },
			Up = 1.5,             -- seconds they are up in it at most (as their Grit allows); then it goes down by itself
			Lift = 0.3, LiftLeast = 3, -- the share of those under it that falls up (those in the middle; so many at least): the others get the same hits from the snow
			Least = 0.32,         -- seconds it takes to come down over them and turn over: nobody can bang it down before that
			Fall = 0.26,          -- seconds the bang takes
			Next = 0.4,           -- seconds until it can be put over somebody again (a press before that is kept)
			Stroke = 2.6, Gap = 0.09, -- studs your hand has to go to and fro for a shake; seconds between two at least
			Shakes = 5,           -- so many and it is a real snowstorm in there
			Sway = 5,             -- studs the globe goes along with your hand at most
			Rattle = 0.45,        -- the share of its time that goes into the shaking; the rest is for the bang
			Sharp = 2.5,          -- it counts how many of the thickest place's are under it: half of them is this power of a half
			Score = { Slam = 0.3, Miss = 0.12 },
			Tell = 0.1,           -- seconds between two pointers for everybody else
			Glide = { 44, 60 },   -- studs for a radian of your hand
			Word = { X = 0.5, Y = 0.2 },
			Near = 20,            -- studs from its foot it stays away from its own castle
			-- (Close: while you hold it; High0, High = studs over the ground it looks at)
			Camera = { Back = 30, Up = 30, High0 = 2, Close = { Back = 41, Up = 15, High = 12 }, Follow = 7, Turn = 1.6, Low = -89, High = 89, Fov = 58,
				Small = { High0 = -2, Close = { Back = 43, Up = 17, High = 8 } } },
		},
	},
}
