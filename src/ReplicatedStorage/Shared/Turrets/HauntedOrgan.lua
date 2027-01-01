-- Haunted Organ: a pipe organ with keys for teeth, played by a pair of gloves with nobody in them. Every note comes out of its pipe
-- as a ghost in the shape of a note, flies down the lane and glides on through the crowd. The closer they come, the faster it plays.
-- At the end of a tune comes the chorus: a stave unrolls down the lane and seven of them ride it. Act: Services.Acts.HauntedOrgan.
return {
	Id = "HauntedOrgan", Name = "Haunted Organ", Category = "Turret", Chance = 2e14, World = nil,
	Description = "Plays by itself. Every note is a ghost, and it plays faster the closer they come. The chorus runs down the whole lane.",
	Color = Color3.fromRGB(166, 92, 224),
	Mounts = { "Ground", "Roof", "Wall" },
	Act = {
		Label = "Haunted Organ", Blurb = "Every note is a ghost that flies through them. It plays faster the closer they come, and ends on a chorus down the lane",
		Every = 0.5, Range = 82, Full = 30, Bank = 11, Lob = true,
		Tags = {
			{ Key = "Tempo", Label = "FASTER WHEN CLOSE", Color = "Orange", Detail = "The nearer the nearest monster, the faster it plays: many small notes instead of a few big ones" },
			{ Key = "Pierce", Label = "THROUGH THEM", Color = "Purple", Detail = "A note glides on through everyone behind the one it was meant for. Ghosts fly over walls" },
			{ Key = "Chorus", Label = "CHORUS", Color = "Cyan", Detail = "Every tune ends with seven notes down a stave as long as the lane" },
		},
		-- its own numbers
		Beat = { 0.32, 0.92 }, -- seconds a beat lasts with somebody at the gate, and far away
		Close = { 14, 62 },    -- (at the gate: this near or nearer; far away: this far or farther)
		-- the tunes: { which of the seven pipes, beats }. Both are more than 300 years old (Bach, Toccata and Fugue in D minor)
		Tunes = {
			{ { 6, 0.5 }, { 5, 0.5 }, { 6, 1.5 }, { 5, 0.5 }, { 4, 0.5 }, { 3, 0.5 }, { 2, 0.5 }, { 1, 1 }, { 2, 1.5 } },
			{ { 6, 0.5 }, { 5, 0.5 }, { 6, 0.5 }, { 4, 0.5 }, { 6, 0.5 }, { 3, 0.5 }, { 6, 0.5 }, { 2, 0.5 }, { 6, 0.5 }, { 1, 0.5 }, { 6, 0.5 }, { 2, 0.5 },
				{ 6, 0.5 }, { 3, 0.5 }, { 7, 1 } },
		},
		Speed = 52, FlyMin = 0.55, FlyMost = 1.5, -- a note: studs a second; seconds until it is down at least and at most
		Glide = 15,            -- studs it goes on along the ground, a third of them before the one it was meant for
		Wide = 7,              -- studs
		NoteShare = 0.62,      -- of its DPS is for the notes
		ChorusShare = 0.6,     -- ...and for the chorus (the purse sees to the sum)
		ChorusWait = 0.8,      -- seconds from the last note until it starts down the stave
		ChorusLong = 92, ChorusWide = 15, ChorusSpeed = 44,
		Sway = 9, Wave = 80,   -- the stave winds this many studs to each side, once every so many studs
		Rest = 2.7,            -- seconds until the next tune
		-- piloted: the lane is its keyboard. Seven keys lie one behind the other in front of it, the highest at the gate, the lowest far out, and your hands
		-- run over them: big slow ghosts far away, small quick ones close by. No button, no beat
		Pilot = {
			Pointer = "Point", Keys = { Move = "PLAY" },
			Crowd = 0.97,          -- it is paid for hitting many at most so much (Data.Piloting; bench -pAll)
			Seat = { X = 3.4, Y = 0, Z = 1.4 },
			Word = { X = 0.27, Y = 0.56 }, -- where the words come up
			Edges = { 4, 13, 21, 30, 41, 53, 67, 82 }, -- studs from its foot: where each key begins, the nearest first, and where the last one ends (at its own Range)
			Half = { 10, 16 },      -- a key is so many studs wide to each side: the nearest, the farthest
			Again = { 0.36, 0.8 }, -- a key you stay on plays again after so many seconds: the nearest, the farthest
			Rise = { 0.05, 0.2 },  -- ...and its ghost is out of it after so many
			Fresh = 1.2,           -- only a key that rested so long can be a good note
			Pipes = 7,             -- so many good notes, each lights a pipe, and it has air for the chorus: sweep over the keyboard in one go
			Enough = 3,            -- a good note: so many on its key (or half of the most there are on any)
			Long = 6, Sweep = 1.1, -- in one go: so many keys one after the other within so many seconds
			Wait = 0.35,           -- seconds until the chorus starts down the stave then
			Save = 0.34,           -- so much of what it earns goes into the chorus
			Most = 9,              -- so many on a key: as good as it gets
			Score = { Key = 0.08, Sour = 0.07, Chorus = 0.3 }, -- how much each counts
			Glide = { 40, 90 },    -- (for a hand on the ground: studs for a radian, across and away from you)
			Stroke = 8.5,          -- keys your hand goes over for a radian up or down
			Camera = { Back = 9, Up = 16, Side = 6.4, Ahead = 21, Low = -89, High = 89, Fov = 57, Small = { Ahead = 20, Fov = 60 } },
		},
	},
}
