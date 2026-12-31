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
	},
}
