-- Paint Popper: a chameleon on a branch over three pots of paint. It turns red and spits red until three red splats sit close
-- together: they pop, it turns blue, then yellow.
-- Act: Services.Acts.PaintPopper.
return {
	Id = "PaintPopper", Name = "Paint Popper", Category = "Turret", Chance = 3000, World = nil,
	Description = "Paints monsters red, blue or yellow. Three splats of one colour close together: POP.",
	Color = Color3.fromRGB(255, 92, 86),
	Mounts = { "Ground", "Roof", "Wall" },
	Act = {
		Label = "Match 3", Blurb = "Three splats of one colour close together pop",
		Every = 0.5, Range = 46, Full = 6, Bank = 5,
		Tags = {
			{ Key = "Match", Label = "MATCH 3", Color = "Blue", Detail = "Three monsters of one colour close together pop, and everybody round them is hit" },
		},
		-- its own numbers
		Colours = 3,          -- red, blue, yellow (the show's list)
		FlySpeed = 75, FlyMin = 0.16, -- studs a second, and seconds at least
		Splat = 1.6,          -- studs round a splat that is hit (only the monster in the middle is painted)
		Part = 0.5,           -- of its damage goes into the splats, the rest waits for the pop
		Match = 3,            -- splats of a colour that pop together
		Near = 8,             -- studs from one of them to the next, at most
		Dry = 9,              -- seconds paint stays on a monster
		Pop = 3.6,            -- studs round each of them that the pop reaches
		-- piloted (Data.Piloting): the monsters come with dabs of paint on. Point at one, hold until the chameleon has the right colour, let go: three
		-- of one colour side by side pop, and what flies about can make the next three
		Pilot = {
			Pointer = "Point", Keys = { Move = "AIM", Button = "PICK A COLOUR", Hold = true },
			Crowd = 1.21,         -- it is paid for hitting many at most so much (Data.Piloting; bench -pAll)
			Seat = { X = 3.3, Y = 0, Z = 1.2 },
			Word = { X = 0.74, Y = 0.4 }, -- where the words come up
			Turn = 0.26,          -- seconds the button is held for the next colour (a tap: the one it has)
			FlySpeed = 130, FlyMin = 0.1, -- studs a second a blob flies, and seconds at least
			Dabs = 18,            -- so many monsters have paint on them by themselves, those nearest to your pointer
			Dab = 4, DabEvery = 0.4, -- so many get theirs at once, so often
			Save = 0.6,           -- so much of what a blob earns waits for the pop...
			Most = 3,             -- ...at most so many seconds of it: then the splats have it
			Fling = 1,            -- a pop paints so many neighbours in the next colour...
			Chain = 0.32,         -- ...which can pop in turn, so many seconds later...
			Chains = 4,           -- ...so many times in a row
			Rest = 0.3,           -- so much of what is saved is kept for that
			Good = 5,             -- so many pop at once: as good as it gets
			Fair = 0.4,           -- how good three are...
			Best = 0.3,           -- ...and so much better when there was no more to be had within Look studs of the pointer
			Look = 12,
			Pair = 0.3,           -- how good it is to put a second one beside the first
			Score = { Pop = 0.3, Chain = 0.05, Splat = 0.12 }, -- how much each counts
			Glide = { 26, 40 },   -- studs the pointer goes for a radian of your hand: across, and away from you
			Camera = { Back = 8.5, Up = 13.5, Side = -6.4, Low = -89, High = 89, Fov = 53, Turn = 1.4, Loose = 12, See = 0.9,
				Small = { Back = 10.5, Side = -5.6 } },
		},
	},
}
