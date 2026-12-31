-- Giant Mousetrap: a mouse sits by its cheese and works the lever of a mousetrap as big as a door. The trap leaps off the
-- building, lands open under the crowd and, as soon as somebody stands on it, slams shut on everything on it. Then it winds
-- itself up and leaps to the next. A hard hit, not a kill: who has health left walks on. Act: Services.Acts.Mousetrap.
return {
	Id = "Mousetrap", Name = "Giant Mousetrap", Category = "Turret", Chance = 9, World = nil,
	Description = "Smells of cheese. SNAP: the bar slams down on everything on it, then it winds itself back up.",
	Color = Color3.fromRGB(255, 210, 58),
	Mounts = { "Ground", "Roof", "Wall" },
	Act = {
		Label = "Snap", Blurb = "Leaps under the crowd and slams shut on everything standing on it",
		Every = 1.95, Range = 38, Full = 3, Lob = true,
		Tags = {
			{ Key = "Area", Label = "SNAPS", Color = "Yellow", Detail = "Its bar hits everything standing on it at once" },
		},
		-- its own numbers
		Fly = 0.5,          -- seconds it is in the air
		Wait = 0.55,        -- seconds it lies open at most
		Patience = 0.25,    -- seconds it waits for more once somebody stands on it
		Radius = 2.9,       -- how near its middle a monster's edge has to be to be on it
	},
}
