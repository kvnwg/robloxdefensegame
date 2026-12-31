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
		-- piloted (Data.Piloting): hold the lever down, let go while the bread is golden
		Pilot = {
			Pointer = "Point", Keys = { Move = "AIM", Button = "TOAST", Hold = true },
			Crowd = 1,              -- it is paid for hitting many at most so much (Data.Piloting; bench -pAll)
			Seat = { X = 3.3, Y = 0.7, Z = 0.2 }, -- by the lever
			Timing = { Early = 0.5, From = 0.92, To = 1.34, Late = 1.75 }, -- seconds: white, golden from, to, black
			Burnt = 2.1,          -- seconds until it pops by itself
			Quick = 0.1, QuickMost = 5, -- every golden one in a row toasts so much quicker, for at most so many
			Snap = 9,             -- it goes for the thick of the crowd this near the ring
			Roll = 16,            -- studs a golden slice rolls
			Flop = 5,             -- a white one flops on
			Smoke = 5.5,          -- studs round where a black one goes up in smoke
			Score = { Golden = 0.25, Off = 0.5 },
			Camera = { Back = 8.5, Up = 8, Side = -5.6, Low = -62, High = 8 },
		},
	},
}
