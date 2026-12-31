-- Spring Glove: a giant boxing glove on a spring. It bobs in its little ring, picks somebody and punches them off their feet,
-- into whoever stands behind. Bosses and tanks take the punch where they stand. Act: Services.Acts.SpringGlove.
return {
	Id = "SpringGlove", Name = "Spring Glove", Category = "Turret", Chance = 4, World = nil,
	Description = "Punches one monster into the ones behind it.",
	Color = Color3.fromRGB(217, 59, 47),
	Mounts = { "Ground", "Roof", "Wall" },
	Act = {
		Label = "Punch", Blurb = "One big punch: it sends a monster flying into the others",
		Every = 1.4, Range = 34, Full = 3,
		Tags = {
			{ Key = "Punch", Label = "PUNCH", Color = "Orange", Detail = "One monster takes the punch, those it is thrown into take the rest" },
			{ Key = "Move", Label = "KNOCKS BACK", Color = "Blue", Detail = "The monster it hits is thrown back" },
		},
		-- its own numbers
		Windup = 0.28,  -- seconds the glove pulls back first
		Speed = 110,    -- studs a second it shoots out
		Watch = 0.3,    -- seconds it looks how fast they get on before it punches ahead of them
		Fist = 0.6,     -- the share of a punch the monster it hits takes; the rest goes to those it lands among
		Wide = 1.6,     -- the glove, studs from its middle
		Grab = 5,       -- manned: it takes whoever is this near to where the gunner points
		Throw = 11,     -- studs the monster flies back (paid from its Grit)
		Arc = 2.6,      -- how high
		Air = 0.4,      -- seconds in the air
		Crash = 4,      -- studs round where it lands
		-- piloted (Data.Piloting): pool. The first monster on your line takes the punch and flies off like a ball, to the side you don't hit it on
		Pilot = {
			Pointer = "Yaw", Keys = { Move = "AIM", Button = "PUNCH" },
			Crowd = 1.18,         -- it is paid for hitting many at most so much (Data.Piloting; bench -pAll)
			Seat = { X = 4.4, Y = 0.7, Z = -0.4 },
			Word = { X = 0.31, Y = 0.6 },
			Windup = 0.06,        -- seconds it pulls back
			Next = 0.45,          -- seconds between punches (a press before that is kept)
			Slack = 0.5,          -- studs beside a monster the line may pass and still get it
			Side = 62,            -- degrees it flies off when you only just touch it
			Heavy = 4,            -- monsters this big (their radius, studs) don't fly: the blow goes to those round it
			Fist = 0.45,          -- the share the one you hit takes: the rest is for those it is knocked into
			Throw = 9, Crash = 4.4, -- as Throw and Crash: a shorter shot, which you can place
			Full = 9,             -- monsters it has to knock over to be as good as it gets
			Score = { Hit = 0.28, Miss = 0.15, Heavy = 0.75 }, -- (Heavy: how good it is to hit a big one, at least)
			Camera = { Back = 9.5, Up = 13, Side = -4.2, Ahead = 19, Low = -45, High = 0, Fov = 66 },
		},
	},
}
