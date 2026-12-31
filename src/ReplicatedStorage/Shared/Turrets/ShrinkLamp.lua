-- Shrink Lamp: a desk lamp for a giant. Its cone of light follows the crowd, burns, and shrinks whoever it catches for a few
-- seconds. Tiny ones have tiny legs, and every hit on them counts half as much again, whoever it comes from. Run over them: they
-- squeak and take a hit. Act: Services.Acts.ShrinkLamp.
return {
	Id = "ShrinkLamp", Name = "Shrink Lamp", Category = "Turret", Chance = 2e11, World = nil,
	Description = "Its light makes monsters tiny for a moment, and tiny ones take more from everything. Then you run over them.",
	Color = Color3.fromRGB(120, 230, 130),
	Mounts = { "Ground", "Roof", "Wall" },
	Act = {
		Label = "Shrinks", Blurb = "Its light burns and shrinks. Tiny monsters take more from everything, and you can run them over",
		Every = 0.4, Range = 58, Full = 15, Bank = 5,
		Tags = {
			{ Key = "Tiny", Label = "SHRINKS", Color = "Green", Detail = "Tiny monsters are slow, and hits from anybody count 1.5x. Bosses only shrink a little" },
			{ Key = "Squish", Label = "RUN THEM OVER", Color = "Pink", Detail = "Run over tiny monsters: they squeak and take a hit" },
			{ Key = "Burn", Label = "BURNS", Color = "Orange", Detail = "Its light burns everyone in it" },
		},
		-- its own numbers
		Light = 9.5,          -- studs round the middle of its light on the ground
		Fly = 26,             -- studs a second the light runs after the crowd
		Share = 0.85,         -- of its DPS burns; the rest is for what tiny ones take more
		Tiny = 3.2,           -- seconds a monster stays tiny...
		Again = 3,            -- ...and can't be shrunk again after that
		To = 0.36,            -- of its size; a boss only to BossTo
		BossTo = 0.72,
		Grit = 0.5,           -- seconds of its hold allowance that costs a monster (Data.Grit): with too little left it stays big
		Most = 24,            -- tiny at once, for one lamp
		Slow = 0.6,           -- tiny legs
		More = 0.5,           -- what others do to a tiny one counts this much more
		Squish = 1.1,         -- seconds of its DPS for one that is run over...
		SquishReach = 3.4,    -- ...by a player within so many studs, once each time it is tiny
	},
}
