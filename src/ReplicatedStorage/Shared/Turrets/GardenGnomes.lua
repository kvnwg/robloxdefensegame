-- Garden Gnomes: they only move while nobody looks. Look away and they are down among the monsters, whacking; look back and they
-- stand there as if nothing had happened, while flowerpots come flying out of nowhere. Act: Services.Acts.GardenGnomes.
return {
	Id = "GardenGnomes", Name = "Garden Gnomes", Category = "Turret", Chance = 40e3, World = 1,
	Description = "They only move when nobody is looking. Did you blink? They didn't.",
	Color = Color3.fromRGB(217, 72, 59),
	Mounts = { "Ground", "Roof", "Wall" },
	Act = {
		Label = "Nobody's looking", Blurb = "Gnomes that only move when nobody looks. Look away and they are among the monsters",
		Every = 1.2, Range = 58, Full = 12, Lob = true, Shy = true,
		Tags = {
			{ Key = "Helpers", Label = "SNEAKY", Color = "Gold", Detail = "5 gnomes move only while nobody has them in view, then whack the monsters round them" },
			{ Key = "Blast", Label = "FLOWERPOTS", Color = "Orange", Detail = "A gnome that is looked at stands still and throws flowerpots that burst" },
		},
		-- its own numbers
		Gnomes = 4,
		Speed = 34,           -- studs a second, unseen
		Wide = 1.6,           -- studs round a gnome that count as the gnome when somebody looks
		Glance = 0.2,         -- seconds between two looks at who is looking
		Reach = 2,            -- studs from the edge of its monster to where it stands, each on its own side
		Whack = 4.5,          -- studs round it a whack hits
		Pot = 5,              -- studs round where a pot bursts
		Fly = 0.75,           -- seconds a pot is in the air
		Apart = 0.13,         -- seconds between two gnomes
		Pack = 14,            -- studs round the pack's middle in which each looks for its monster
		Bored = 2.5,          -- seconds without monsters until they go home
		-- piloted (Data.Piloting): statues. Point, hold your hands over your eyes and they're off, all over the monsters there; when somebody
		-- there turns round ("!"), look again at once and nobody has done anything
		Pilot = {
			Pointer = "Point", Keys = { Move = "WHERE TO", Button = "DON'T LOOK", Hold = true },
			Crowd = 1.13,         -- it is paid for hitting many at most so much (Data.Piloting; bench -pAll)
			Seat = { X = 3.3, Y = 0, Z = 1.2 },
			Word = { X = 0.74, Y = 0.4 }, -- where the words come up
			Run = 90, Come = 0.45, -- studs a second they run to where you pointed, and how long that takes at most
			Reach = 10,           -- studs round it in which they whack everybody...
			Wider = 1,            -- ...so much farther for every time in a row...
			Rows = 3,             -- ...up to so many
			Every = 0.3,          -- seconds from whack to whack
			Turn = { 0.95, 2.1 }, -- seconds after you shut your eyes until somebody there turns round: you never know when
			Quick = 0.45,         -- eyes open within so many seconds of that: as good as it gets
			Grace = 0.8,          -- after so many they are caught, and your hands come down by themselves
			Stand = 5.5,          -- studs round the place where they stand when you look again (Util.PilotMoves Scatter)
			Save = 0.3,           -- so much of what they earn goes into the last whack, all together, just before you look
			Pots = 6, PotSeconds = 2.6, -- so many of the monsters wear a flowerpot then, and for how long
			Peek = 1, Again = 0.9, -- eyes open longer than this: whoever is out there throws flowerpots where you point, so often
			Most = 12,            -- so many hit: as good as it gets
			Fair = 0.8,           -- how good it is within Grace, but not quick
			Early = 0.6,          -- how good it is to look too early, at the most
			Score = { Good = 0.4, Early = 0.22, Caught = 0.25 }, -- how much each counts
			Glide = { 26, 40 },   -- studs the pointer goes for a radian of your hand: across, and away from you
			Camera = { Back = 9, Up = 14, Side = -6, Low = -89, High = 89, Fov = 57, Turn = 1.4, Loose = 12, See = 0.88 },
		},
	},
}
