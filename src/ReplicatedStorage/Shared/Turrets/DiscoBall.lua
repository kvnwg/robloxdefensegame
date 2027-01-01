-- Disco Ball: hangs over the thickest of the crowd. Its beams turn and burn what they sweep over, on the beat; when the beat
-- drops, everyone in the light has to dance. Act: Services.Acts.DiscoBall.
return {
	Id = "DiscoBall", Name = "Disco Ball", Category = "Turret", Chance = 2e6, World = nil,
	Description = "Hangs over the crowd. Its beams burn, and when the beat drops everyone has to dance.",
	Color = Color3.fromRGB(236, 120, 214),
	Mounts = { "Ground", "Roof", "Wall" },
	Act = {
		Label = "Disco", Blurb = "Its beams burn the crowd to the beat; on the drop everyone dances",
		Every = 0.5, Range = 58, Full = 14, Bank = 4, Lob = true,
		Tags = {
			{ Key = "Sweep", Label = "BEAMS", Color = "Pink", Detail = "Turning beams burn every monster they sweep over" },
			{ Key = "Hold", Label = "DANCE", Color = "Purple", Detail = "Every 8 seconds the beat drops and monsters in the light dance for a moment. Bosses don't stay long" },
		},
		-- its own numbers
		Light = 20,           -- studs around the point under the ball that are in the light
		Hang = 16,            -- studs the ball hangs over the ground
		Fly = 9,              -- studs a second it moves over the lane, after the crowd
		Beams = 4,
		Spin = 100,           -- degrees a second they turn (angle = Spin x server time: clients draw the same)
		DropEvery = 8,        -- seconds from one drop of the beat to the next
		DropWarn = 1,         -- seconds the music builds up before it (clients see it coming)
		DropShare = 1.5,      -- seconds of its DPS the drop itself spends over everyone in the light
		Dance = 1.4,          -- seconds they dance
		-- piloted (Data.Piloting): you're the DJ. The ball goes where you point; tap on the beat, eight in a row and the beat drops
		Pilot = {
			Pointer = "Point", Keys = { Move = "LIGHTS", Button = "ON THE BEAT" },
			Crowd = 1.25,         -- it is paid for hitting many at most so much (Data.Piloting; bench -pAll)
			Seat = { X = 3.3, Y = 0, Z = 1.2 },
			Word = { X = 0.74, Y = 0.4 }, -- where the words come up
			Fly = 30, Soft = 5,   -- studs a second the ball follows your pointer; softly over the last studs
			Flash = 13,           -- studs round the point under the ball that a tap on the beat hits; the eight lamps stand round it
			Good = 0.12,          -- a tap may be so many seconds beside the beat (Data.TurretShow Held.BeatsPerSecond)...
			Sharp = 0.05,         -- ...and this near it is spot on
			Late = 0.15,          -- on the server, which gets it a little later: how much later (Lag) it learns from your taps
			Lag = { 0.06, 0.2 },  -- seconds: at first, and at most
			Lamps = 8,            -- so many in a row
			Scratch = 2, Miss = 1, -- lamps that go out for a tap beside the beat, and for a beat without one
			Save = 0.3,           -- so much of what it earns goes into the drop
			Party = 5,            -- beats after the drop when every tap is right (fewer, and the next drop has them dancing too soon)
			Most = 12,            -- so many hit: as good as it gets
			Score = { Tap = 0.12, Scratch = 0.08, Miss = 0.06, Drop = 0.25 }, -- how much each counts
			Fair = 0.75,          -- how good a tap is that is on the beat, but not sharp
			Glide = { 26, 40 },   -- studs the pointer goes for a radian of your hand: across, and away from you
			Camera = { Back = 9, Up = 15, Side = -6, Low = -89, High = 89, Fov = 58, Turn = 1.4, Loose = 12, See = 0.9,
				Small = { Back = 13, Up = 22 } },
		},
	},
}
