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
		-- piloted (Data.Piloting): you are the handle. Round and round plays the tune; POP lets him out, and so does the end of it
		Pilot = {
			Pointer = "Point", Keys = { Move = "ROUND AND ROUND", Button = "POP" },
			Crowd = 0.95,         -- it is paid for hitting many at most so much (Data.Piloting; bench -pAll)
			Seat = { X = -3.3, Y = 0, Z = 0.8 }, -- on the other side of the box: the handle is yours
			Word = { X = 0.7, Y = 0.6 },  -- where the words come up (the box is on the left, the crowd in the middle)
			Studs = 5,            -- a turn is so far on the line to the server (Util.PilotMoves Round)
			Eighths = 6,          -- eighths of the tune in a turn: a whole tune is 6 turns
			Fast = 2.8,           -- turns a second at most, however fast the hand is
			Good = 2.5,           -- turns a second that are as good as it gets
			Fly = 0.22,           -- seconds a note flies
			Slip = 0.7,           -- the handle stands still for so long: the spring lets go, he pops with what he has
			Out = 0.95,           -- seconds from the pop until the next tune can begin...
			Yell = 0.4, Home = 0.3, -- ...he yells so long, and is back so soon
			Radius = { 3.5, 10.5 }, Run = { 3, 13 }, -- after one note and after the whole tune: studs the pop reaches, studs they run
			Many = 6,             -- a pop on so many: as good as it gets
			Look = 0.5,           -- how often he looks where the crowd is thickest
			Hand = { Slow = 4, Least = 0.05 }, -- the middle of your circles drifts along so quickly (a second); a smaller circle (radians) turns nothing
			Score = { Pop = 0.45, Note = 0.012 }, -- how much each counts
			Handle = 1.6,         -- you see it so much bigger
			-- See: it looks at a place so much of the way out to them, Aside: beside it by so much of Side. Small: on a phone, where the box stands
			-- between the menu tiles, POP and the gauge.
			Camera = { Back = 10, Up = 8, Side = 8, See = 0.6, Aside = 0.5, Low = -89, High = 89, Fov = 66, Turn = 2.2, Small = { Back = 12.5, Up = 9.5, Side = 10.5, Aside = 0.55 } },
		},
	},
}
