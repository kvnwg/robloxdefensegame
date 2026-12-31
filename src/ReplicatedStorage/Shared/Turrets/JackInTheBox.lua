-- Jack-in-the-Box: winds itself up. Every note of the tune stings somebody, and at "Pop!" Jack shoots out over the crowd and
-- yells; the more of the tune was played, the wider the scream and the further they run. With monsters at its feet it can't wait
-- for the end. Manned: hold the trigger to wind, let go to pop.
-- Act: Services.Acts.JackInTheBox.
return {
	Id = "JackInTheBox", Name = "Jack-in-the-Box", Category = "Turret", Chance = 1200, World = nil,
	Description = "Every note of its tune stings. The longer it plays, the bigger the pop and the further they run.",
	Color = Color3.fromRGB(154, 84, 214),
	Mounts = { "Ground", "Roof", "Wall" },
	Act = {
		Label = "Wind-up", Blurb = "Every note stings; the longer the tune, the bigger the pop and the further they run",
		Every = 0.4, Range = 44, Full = 7, Lob = true, Bank = 12,
		Tags = {
			{ Key = "Move", Label = "SCARES", Color = "Purple", Detail = "The pop makes monsters run away, further the longer the tune played" },
		},
		-- its own numbers
		-- the tune: { half tones above its C, length in eighths }; the pop is note PopAt
		Tune = {
			{ 0, 2 }, { 0, 1 }, { 2, 2 }, { 2, 1 }, { 4, 1 }, { 7, 1 }, { 4, 1 }, { 0, 3 },
			{ 0, 2 }, { 0, 1 }, { 2, 2 }, { 2, 1 }, { 4, 3 }, { 0, 3 },
			{ 0, 2 }, { 0, 1 }, { 2, 2 }, { 2, 1 }, { 4, 1 }, { 7, 1 }, { 4, 1 }, { 0, 3 },
			{ 9, 4 }, { 2, 2 }, { 5, 1 }, { 4, 3 }, { 0, 5 },
		},
		PopAt = 23,
		Eighth = { 0.24, 0.16 }, -- seconds an eighth takes at the start of the tune and just before the pop
		NotePart = 0.42,      -- of its damage goes into the notes, the rest waits for the pop
		Sting = 2.6,          -- studs round a note that it stings
		Fly = 0.28,           -- seconds a note flies
		Close = 13, MinNotes = 9, -- a monster this near its foot makes it pop early, once it has played this many notes
		Jump = 0.3,           -- seconds until Jack is out over the crowd
		Radius = { 5.5, 10 }, -- studs round the middle of the crowd that the pop reaches: after MinNotes, after the whole tune
		Run = { 5, 13 },      -- studs they run
		RunSpeed = 22,
	},
}
