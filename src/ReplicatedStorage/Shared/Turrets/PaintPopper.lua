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
	},
}
