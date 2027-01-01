-- The Copycat: a cat in a beret on a flying palette, with a brush as long as itself. Put it beside another turret of yours and it paints
-- that one, in its own mad colours, until the picture gets up and fights: what the neighbour does, with the Copycat's DPS.
-- Move it and it paints whoever it stands beside then. With nobody beside it, it paints the lane, monsters included.
-- Act: Services.Acts.Copycat (the copying itself: t:Copy in Services.TurretActs; TurretFx.Copies draws it).
return {
	Id = "Copycat", Name = "Copycat", Category = "Turret", Chance = 5e19, World = nil,
	Description = "Stand it beside a turret. It will do you another one, only better.",
	Color = Color3.fromRGB(255, 86, 166),
	Mounts = { "Ground", "Roof", "Wall" },
	Act = {
		Label = "Copycat", Blurb = "Becomes the turret beside it, with its own DPS. Alone it paints the lane",
		Every = 2.2, Range = 85, Full = 50, Bank = 14, Lob = true,
		Tags = {
			{ Key = "Copy", Label = "BECOMES ITS NEIGHBOUR", Color = "Pink", Detail = "Does what the turret of yours nearest to it does, with the Copycat's own DPS. Move it to copy another one" },
			{ Key = "Paint", Label = "PAINTS THE LANE", Color = "Cyan", Detail = "With no turret beside it, it flies out and paints the ground with everybody on it" },
		},
		-- becoming somebody
		Beside = 20,           -- studs from its foot to the other turret's, at most
		Peek = 0.5,            -- seconds between looking who stands there
		Paint = 1.15,          -- seconds till the picture's first act
		Never = { Copycat = true, InstantReplay = true }, -- (a mirror in a mirror)
		Copies = {             -- how the picture looks (Controllers.TurretFx.Copies)
			Stand = 0.72, Fit = 0.92, -- it stands so high on the foot (studs of a Common), at this much of the Copycat's size
			After = 0.55, Pop = 0.5,  -- seconds the cat paints before it pops up, and how long that takes
			-- its colours, by how bright a part of the real one is (0 to 1, from dark to light)
			Paint = {
				{ 0.24, Color3.fromHex("4a2a9c") }, { 0.42, Color3.fromHex("ef3e8c") }, { 0.6, Color3.fromHex("18a9dc") },
				{ 0.78, Color3.fromHex("ffc02e") }, { 1, Color3.fromHex("fff3dc") },
			},
		},
		-- alone: strokes across the lane, then a bucket over the thickest crowd
		Strokes = { 40, -40, 82 }, -- one after the other: degrees between the stroke and the way to the crowd
		Lead = 0.4, Sweep = 0.75,  -- seconds till the brush is down, and how long it takes over a stroke
		Long = 46, Wide = 17,      -- studs
		Off = 1,                   -- studs the ends of a stroke stay away from what it stands on
		Bites = 5, Wet = 0.45,     -- so many stretches of a stroke hit whoever stands there; this share is left for when it dries, on everybody in it
		Dry = 0.3,                 -- ...seconds after the brush has passed
		Fall = 0.85, Splash = 21,  -- the bucket: seconds till it is empty on their heads, studs round it
		-- piloted (docs/design-review/piloting/PLAN.md): point at any turret of yours; it paints that one, and you play the picture that one's own
		-- way, with the Copycat's DPS. E: choose again. It stays what you chose when you get off. Nobody there to paint: you pull its strokes yourself.
		Pilot = {
			Pointer = "Point", Keys = { Move = "POINT", Button = "PAINT", Hold = true, Back = "REPAINT" },
			Seat = { X = 1.9, Y = 0.72, Z = 2.1 },
			Crowd = 1.2,           -- its own strokes are paid for hitting many at most so much (a picture: as much as the turret it is)
			Reach = 85, Look = 0.25, -- studs to the farthest turret it can paint, seconds between looks who there is
			-- its own strokes: hold where one begins, let go where it ends; every fourth is the bucket
			Every = 1.35,          -- seconds from one to the next
			Short = 15, Long = 46, -- studs
			Good = { 0.68, 1 }, Full = 16,   -- of those the best stroke would hit: nothing and all of it; so many count as a lot
			Weight = 0.34,         -- what one counts for how good you are
			Glide = { 62, 78 },    -- studs the hand moves over the ground for a radian, across and away
			Camera = { Back = 12, Up = 17, Side = -5, Low = -89, High = 89, Fov = 60, Loose = 16, Turn = 1.5, See = 0.9,
				Small = { Back = 9, Up = 13, Side = -5, Low = -89, High = 89, Fov = 54, Loose = 16, Turn = 1.5, See = 0.9 } },
			Round = 14,            -- studs round your hand that are always in the picture
			-- choosing: the picture of your own castle. Back and Up of Far = studs for each stud it is wide, and at least and at most so many
			Castle = { Far = { 0.8, 33, 64 }, Steep = 40, Fov = 58, Follow = 5, Half = 0.55, Low = 0.04, Pull = 7,
				Small = { Far = { 0.9, 36, 68 }, Steep = 40, Fov = 60, Follow = 5, Half = 0.75, Low = 0.06, Pull = 7 } },
			Easel = { Back = 14, Up = 14, Side = 0, Look = 2, Fov = 60, Over = 0.45 }, -- while it paints: the camera at its foot, and seconds to get there
		},
	},
}
