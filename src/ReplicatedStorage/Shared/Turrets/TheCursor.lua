-- The Cursor: somebody up there plays this game with a mouse, and the mouse is a mouse. It shoves its puck about in front of an old
-- computer, and out over the lane a pointer as big as a house does what it is told: drags a box round the crowd, picks them all up,
-- drops them in the bin. The lid slams; who still lives climbs out. Every third time the computer hangs.
-- Act: Services.Acts.TheCursor.
return {
	Id = "TheCursor", Name = "The Cursor", Category = "Turret", Chance = 2e21, World = nil,
	Description = "Click. Drag. Drop. The bin is over there.",
	Color = Color3.fromRGB(88, 170, 255),
	Mounts = { "Ground", "Roof", "Wall" },
	Act = {
		Label = "The Cursor", Blurb = "Drags a box round the crowd and drops it in the bin. Now and then it hangs, and error windows fall on everybody",
		Every = 3.2, Range = 120, Full = 30, Bank = 16, Lob = true,
		Tags = {
			{ Key = "Drag", Label = "DRAG AND DROP", Color = "Blue", Detail = "Everybody in the box is hit; up to 12 of them go in the bin, and the lid slams" },
			{ Key = "Move", Label = "CLIMB OUT", Color = "Purple", Detail = "The bin stands far down the lane. Who still lives has to walk it again" },
			{ Key = "Crash", Label = "NOT RESPONDING", Color = "Orange", Detail = "Every third time it hangs: a row of error windows pops up and falls over on them" },
		},
		-- the box
		Wide = 44, Deep = 30,      -- studs it is pulled open to: across the lane, along it
		Go = 0.4, Drag = 0.5,      -- seconds till the pointer is at its corner, and till the box is open
		Pick = 0.3,                -- of its damage: who is in the box when the button is let go
		Files = 12,                -- so many of them go in the bin at most
		Big = 3.4,                 -- studs of radius it can lift
		-- the bin
		Behind = 13,               -- studs behind the box, seen from the turret
		Stay = 1.75, Slam = 1,     -- seconds till they are out again, and till the lid slams
		Crush = 0.6,               -- of what is left: those in the bin; the rest goes round it
		Round = 15,                -- studs round the bin that feel the slam
		Out = 9,                   -- studs from the bin they come out
		Heavy = 1.6,               -- studs of radius from which one that can't be lifted (a boss, a Tank) is clicked instead...
		Clicks = 5, Clicked = 0.4, -- ...so often, all through Stay, for this much of what is left when others are in the bin
		-- it hangs
		Crash = 3,                 -- every so manieth act
		Windows = 6, Pop = 0.13,   -- how many pop up, and the seconds between two
		Step = 6.5, Slip = 4.6,     -- studs from one to the next: along the lane, and sideways
		High = 10, Broad = 16,     -- studs of a window
		Hang = 0.45,               -- seconds it all stands there after the last one
		EveryHang = 2.9,           -- (seconds that act takes)
		Fall = 0.34, Next = 0.09,  -- seconds one takes to fall over, and until the next follows
	},
}
