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
		-- piloted (Data.Piloting): press in the middle of them, pull a ring of light round them, let go: ZAP, all of them tiny
		Pilot = {
			Pointer = "Point", Keys = { Move = "AIM", Button = "PULL A RING", Hold = true },
			Crowd = 1.22,            -- it is paid for hitting many at most so much (Data.Piloting; bench -pAll)
			Seat = { X = 4.2, Y = 0, Z = 0.6 },
			Least = 3, Wide = 14, -- studs from the middle of the ring to its edge
			Dim = 2.2,            -- the light while nothing is pulled
			Each = 17, Full = 22, -- square studs of light a monster fills; so many in one ring are as good as it gets (Util.PilotMoves.Hoop)
			Fits = 0.94, Poor = 0.55, -- of the best ring there is just then: a perfect fit; the worst there is
			Flat = 4,             -- who is tiny already gets squashed: so many squeak at once
			Score = { Zap = 0.36, Miss = 0.2 },
			Glide = { 26, 36 },   -- studs the pointer goes for a radian of your hand: across, and away from you
			Camera = { Back = 9, Up = 15, Side = -7, Low = -89, High = 89, Fov = 52, Turn = 1.8, Loose = 4, See = 0.85 },
		},
	},
}
