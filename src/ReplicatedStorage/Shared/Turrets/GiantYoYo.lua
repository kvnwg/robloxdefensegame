-- Giant Yo-Yo: a big gloved hand drops its yo-yo down the wall and out over the ground. It spins at the end of its string for a
-- moment and runs back up. The taller the building, the longer the string. Act: Services.Acts.GiantYoYo.
return {
	Id = "GiantYoYo", Name = "Giant Yo-Yo", Category = "Turret", Chance = 60, World = nil,
	Description = "A yo-yo runs down the wall and back up; the taller the wall, the longer its string. Hits both ways.",
	Color = Color3.fromRGB(63, 160, 230),
	Mounts = { "Ground", "Roof", "Wall" },
	Act = {
		Label = "Walk the Dog", Blurb = "Rolls out through the crowd and back, hitting both ways. High up its string is longer",
		Every = 2, Bank = 5, Range = 46, Full = 4,
		Tags = {
			{ Key = "Both", Label = "HITS TWICE", Color = "Cyan", Detail = "It rolls over everybody on its way out and again on its way back" },
		},
		-- its own numbers. The first is on the ground, the second from HighAt studs up; in between it grows evenly
		HighAt = 24,
		String = { 22, 42 },   -- studs it rolls out from the wall
		Out = 0.62, Back = 0.5, -- seconds to the end of its string and back to the wall: the longer the string, the faster
		Wall = 85,             -- studs a second down and up the wall
		Sleep = 0.35,          -- seconds it spins at the end
		Radius = 1.7,          -- the yo-yo
		Throw = 4.5,           -- studs round it that it hits while it spins there
		Part = 0.4, Spin = 0.2, -- the shares of its damage on the way out and at the end; the rest on the way back
		-- piloted (Data.Piloting): a flail. Press and it goes out to your ring; while you hold, it hangs on the ring by its string, so moving the ring round and
		-- round (or to and fro) swings it, faster and faster. Let go and it is pulled home through whoever is in between. It spins only so long
		Pilot = {
			Pointer = "Point", Keys = { Move = "SWING", Button = "THROW", Hold = true },
			Crowd = 1.13,          -- it is paid for hitting many at most so much (Data.Piloting; bench -pAll)
			Seat = { X = 3.9, Y = 0.7, Z = 0.6 },
			Flick = 0.2,           -- seconds the hand takes to let it go
			Swing = { Pull = 34, Drag = 2.6, Max = 60 }, -- how it hangs on the ring (Util.PilotMath.Whirl), studs a second at most
			Fast = 27,             -- studs a second from which it is worth it (its trail turns gold)
			Radius = 2.6, Reach = 1, -- the yo-yo, and how far beside it it still hits
			Again = 0.45,          -- seconds until it hits the same monster again
			Share = 0.2,           -- of what it has saved up that goes into one hit
			Knock = 3,             -- studs a fast one knocks them on (paid from their Grit)
			Last = 5, Warn = 1.4,  -- seconds it spins, and how long before the end you see it
			Pull = 75, Drags = 17, Bring = 1.8, -- studs a second home: pulled, and when it has run down (at most so many seconds)
			Next = 0.12,           -- seconds in the hand
			Look = 0.5, Score = 0.15, Full = 10, -- every so often it counts whom it hit and how fast; so many are as good as it gets,
			Enough = 0.6,          -- or this share of those about, when there are only a few
			Whirl = 1.1,           -- seconds fast in one go: worth a word
			Tell = 0.16,           -- seconds between two messages where it is, for everybody else
			Glide = { 24, 34 },    -- studs the ring goes for a radian of your hand: across, and away from you
			Camera = { Back = 9, Up = 17, Side = -4.6, Low = -89, High = 89, Fov = 56, Turn = 1.4, Loose = 9, See = 0.85 },
		},
	},
}
