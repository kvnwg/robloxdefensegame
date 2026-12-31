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
		-- piloted (Data.Piloting): greed. Hold: it leaps there and lies open, the cheese on it. They stop and nibble. Let go: SNAP. The more there
		-- are on it, the sooner the cheese is gone, and then it snaps by itself on whoever is still there
		Pilot = {
			Pointer = "Point", Keys = { Move = "AIM", Button = "BAIT", Hold = true },
			Crowd = 1.04,         -- it is paid for hitting many at most so much (Data.Piloting; bench -pAll)
			Seat = { X = 4.2, Y = 0.7, Z = -0.4 },
			Word = { X = 0.31, Y = 0.55 },
			Fly = 0.3,            -- seconds it is in the air
			Next = 0.5,           -- seconds from a snap to the next leap (a press before that is kept)
			Radius = 5,           -- as Radius: the trap is that much bigger too
			Wait = 2.2,           -- seconds it lies open at most
			Eat = 0.28, EatEach = 0.06, -- the share of the cheese that goes in a second, and for everybody on it
			Nibble = 1.1,         -- seconds somebody who comes onto it stops for it (paid from its Grit)
			Full = 11,            -- monsters in one snap to be as good as it gets
			Score = { Hit = 0.36, Miss = 0.2 },
			Camera = { Back = 9, Up = 17, Side = -4.2, Low = -62, High = -22, Fov = 66 },
		},
	},
}
