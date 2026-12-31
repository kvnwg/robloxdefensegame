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
		Ask = 0.2,            -- seconds between two looks at who is looking
		Reach = 2,            -- studs from the edge of its monster to where it stands, each on its own side
		Whack = 4.5,          -- studs round it a whack hits
		Pot = 5,              -- studs round where a pot bursts
		Fly = 0.75,           -- seconds a pot is in the air
		Apart = 0.13,         -- seconds between two gnomes
		Pack = 14,            -- studs round the pack's middle in which each looks for its monster
		Bored = 2.5,          -- seconds without monsters until they go home
	},
}
