-- Giant Toaster: pops two slices of burning toast at a time. They fly in an arc, land on their edge and roll through the crowd
-- like wheels, setting everybody on fire. Soaked monsters only get the knock. Act: Services.Acts.GiantToaster.
return {
	Id = "GiantToaster", Name = "Giant Toaster", Category = "Turret", Chance = 6, World = nil,
	Description = "Pops burning toast that rolls through the crowd and sets it on fire.",
	Color = Color3.fromRGB(207, 216, 230),
	Mounts = { "Ground", "Roof", "Wall" },
	Act = {
		Label = "Burning Toast", Blurb = "Two slices at a time roll through the crowd and set it on fire",
		Every = 2.2, Range = 42, Full = 4, Lob = true,
		Tags = {
			{ Key = "Burn", Label = "BURNS", Color = "Orange", Detail = "Everything its toast rolls into burns for a while" },
		},
		-- its own numbers
		Push = 0.35,        -- seconds the lever is down before they pop
		FlySpeed = 34, FlyMin = 0.55, -- studs a second in the air, and the shortest flight
		Roll = 13,          -- studs a slice rolls on
		RollSpeed = 20,     -- studs a second
		Radius = 1.5,       -- a slice
		Apart = 5,          -- studs between the two slices' ways
		Knock = 0.25,       -- the share of a monster's part that hits at once; the rest burns
		Burn = 2,           -- seconds it burns
	},
}
