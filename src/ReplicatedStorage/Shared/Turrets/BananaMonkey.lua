-- Banana Monkey: throws bananas from its crate; every third one it eats first and throws the peel. Both splat where they land, and
-- the peel stays there: the first monster to step on it slips, slides into the next one and knocks into everybody there. Slipping
-- and sliding pay from a monster's Grit (Data.Grit). Act: Services.Acts.BananaMonkey.
return {
	Id = "BananaMonkey", Name = "Banana Monkey", Category = "Turret", Chance = 45, World = nil,
	Description = "Throws bananas and eats some; every one hurts. Monsters slip on the peels and slide into each other.",
	Color = Color3.fromRGB(255, 214, 64),
	Mounts = { "Ground", "Roof", "Wall" },
	Act = {
		Label = "Bananas", Blurb = "Bananas splat; monsters slip on the peels and slide into each other",
		Every = 1.2, Bank = 6, Range = 44, Full = 3, Lob = true, -- (Bank: what waits in peels nobody steps on comes back)
		Tags = {
			{ Key = "Hold", Label = "SLIPPERY", Color = "Yellow", Detail = "The first monster to step on a peel slips and slides into the next one" },
		},
		-- its own numbers
		FlySpeed = 55, FlyMin = 0.45, -- studs a second in the air, and the shortest flight
		Splat = 2.6,          -- studs round where it lands
		Grab = 6,             -- studs round where a gunner points: a monster in there gets it
		Part = 0.6,           -- the share of a banana that hits at once; the rest waits in the peel
		EatEvery = 3, EatPart = 0.35, -- every third it eats first: the peel alone splats less and slips more
		Munch = 0.45,         -- seconds it chews
		Peels = 5,            -- on the ground at most: the oldest goes
		Lie = 5,              -- seconds a peel lies there
		Step = 1.3,           -- how near a monster's edge has to come
		Slip = 1.1,           -- seconds it is down (paid from its Grit)
		Slide = 6, SlideSpeed = 15, -- studs it slides at most, and how fast
		Bump = 2.4,           -- studs round where it ends that it knocks into
		-- piloted (Data.Piloting): it surfs. A press throws a banana to the ring; the monkey jumps onto the first one and slides on to every next one, through
		-- everybody on the way, as long as there is always another. So the pilot joins up dots through the crowd, quicker than he slides
		Pilot = {
			Pointer = "Point", Keys = { Move = "AIM", Button = "BANANA" },
			Crowd = 0.97,          -- it is paid for hitting many at most so much (Data.Piloting; bench -pAll)
			Seat = { X = 4.2, Y = 0.7, Z = -0.4 },
			Next = 0.2,            -- seconds between two bananas
			Ahead = 2,             -- bananas waiting for him at most: one more takes the place of the last
			Leap = 0.55,           -- seconds from his palm to the first one
			Splat = 3.4,           -- studs round where he comes down
			Speed = 30,            -- studs a second he slides to the next one
			Coast = 10, Out = 1.1, -- studs he goes on without a banana, and the seconds until he stands still
			Wide = 5.5,            -- the way he makes through them
			FlyEvery = 0.3,        -- seconds between two that he sends flying (all he runs into are hit, but he mustn't hold up a whole horde)
			Aside = 5, High = 3.5, Fly = 0.45, -- studs they fly out of his way and up, and the seconds it takes (paid from their Grit)
			Dizzy = 0.35, Home = 0.5, -- seconds he sits there when he has run out, and the jump back
			Combo = 5,             -- so many bananas in one go: worth a word
			Full = 10,             -- monsters on one stretch to be as good as it gets
			Score = 0.26,
			Camera = { Back = 10, Up = 18, Side = -4.2, Low = -62, High = -22, Fov = 66, Closer = 19, Edge = 6,
				Behind = 5 }, -- so many studs behind the foot of the turret he is still kept over the gauge
		},
	},
}
