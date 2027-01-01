-- Flying Saucer: a small alien with a big joystick, and a saucer that hovers over its head. When monsters come it flies out, grows as it
-- goes, and stops over the thickest crowd. It beams up as many as it can carry, does its tests on them (that hurts), flies on
-- with them and lets them drop on others. Sometimes a cow falls out as well; it wants that one back. Act: Services.Acts.FlyingSaucer.
return {
	Id = "FlyingSaucer", Name = "Flying Saucer", Category = "Turret", Chance = 2e20, World = nil,
	Description = "Beams monsters up, does its tests on them and drops them on the others. Sometimes it brings a cow back.",
	Color = Color3.fromRGB(150, 236, 216),
	Mounts = { "Ground", "Roof", "Wall" },
	Act = {
		Label = "Abduction", Blurb = "Beams up to 9 at once out of the crowd, tests on them and drops them on others",
		Every = 0.8, Range = 98, Full = 40, Bank = 12, Lob = true,
		Tags = {
			{ Key = "Move", Label = "BEAMS UP", Color = "Green", Detail = "Lifts up to 9 at once out of the crowd and drops them somewhere else. Bosses are too heavy: it tests on them where they stand" },
			{ Key = "Area", Label = "TESTS", Color = "Cyan", Detail = "A hammer, a shock, a photo: every test hurts all it has lifted, and everybody standing in the beam" },
			{ Key = "Blast", Label = "FALLS ON THEM", Color = "Orange", Detail = "Who it drops lands hard, and so do those underneath. Every third time a cow lands on them too" },
		},
		-- its own numbers
		Speed = 34,            -- studs a second it flies
		Out = 1.2,             -- seconds from the turret to its first crowd (at most), and home
		Radius = 11,           -- studs round the middle of the beam
		Lift = 9, LiftSize = 5, -- how many it carries, and how big they may be (studs from their middle to their side)
		Up = 0.4,              -- seconds until they hang under it
		Each = 0.6,            -- seconds for each test
		Fall = 0.4,            -- seconds they fall (Up + 2 tests + Fall: nobody may be away for longer than 2)
		Carry = { 9, 22 },     -- studs it carries them, to the next crowd in there, else away from the castle
		High = 30,             -- studs up, over any wall on the way
		DropRadius = 6,        -- studs round each one that lands
		TestShare = 0.5,       -- of what a trip spends: the tests, the rest is for the drop
		CowEvery = 3,          -- trips
		CowPart = 0.4,         -- of what the drop does, when there is a cow
		CowRadius = 10, CowLate = 0.45, -- studs round it; seconds after the others
		Stay = 3,              -- seconds without anybody until it goes home
		-- Played by whoever mans it (docs/design-review/piloting): you fly it. Hold: the beam, and up they go, and the cow too. Let go: they fly on as fast as
		-- you were going, come down, and the cow slides on through the crowd like a bowling ball. She comes along again and again. Util.SaucerFlight.
		Pilot = {
			Pointer = "Point", Keys = { Move = "FLY", Button = "BEAM", Hold = true }, Drop = "THROW",
			Crowd = 1.2,          -- it is paid for hitting many at most so much (Data.Piloting; bench -pAll)
			Seat = { X = 4.4, Y = 0, Z = 1.2 },
			Word = { X = 0.3, Y = 0.5 },
			Pull = 13, Drag = 3.7, Push = 190, Speed = 64, -- the spring it hangs on, what brakes it, studs a second a second, studs a second
			Radius = 11,          -- studs round the middle of the beam
			Open = 0.12,          -- seconds until the beam is down there
			Up = 0.35,            -- seconds somebody takes to go up
			Carry = 2,            -- seconds they can hang there at most (as their Grit allows); then they slip out
			Again = 1,            -- seconds until the beam tries somebody again who was too heavy
			Each = 0.6,           -- seconds from one test to the next, while the beam is on
			TestShare = 0.3,      -- of what it has to spend: the tests, the rest is for the drop
			Fall = 0.45,          -- seconds they fall; meanwhile they fly on
			Skid = 0.42,          -- seconds' worth of its speed they slide on, once down
			Slide = 0.5,          -- seconds that takes
			Rows = 4,             -- those on the way are hit in so many goes
			Wide = 4.2, WideEach = 0.2, WideCow = 2.2, -- studs to either side that are hit: in any case, for each one dropped, for the cow
			Aside = 2.5,          -- studs left and right of the way those it drops come down
			Counts = 1.5,         -- everybody she hits counts as so many: a row never has as many as a crowd
			Good = 0.8, Full = 26,  -- as good as it gets: so much of the longest row there is, or so many
			Load = 6, Cow = 4,    -- a load is a real one with so many; the cow counts as so many
			Most = 7,             -- seconds of its DPS in one drop
			-- the cow: she grazes where she came down for so long, then trots after the saucer (studs a second), as near as so many studs
			Graze = 1, Trot = 15, CowNear = 7, CowAt = 24,
			Score = 0.34,         -- how much a drop counts
			Glide = { 34, 46 },   -- studs the pointer goes for a radian of your hand: across, and away from you
			Near = 14,            -- studs from its foot the pointer stays away from its own castle
			-- Size = the saucer under your hand (it mustn't hide what is under it); High = studs its middle hangs over the lane
			Size = 0.6, High = 21,
			-- (Tip = degrees it looks down; Past = degrees it looks past the castle instead of straight away from it, so that the castle is beside the saucer
			-- and never in front of it; Ahead = it looks where the saucer is in so many seconds; Fast = studs farther off at full speed)
			-- (on a phone, when you come towards it, it looks ahead: Lead seconds, or Near of the way to the pointer; and backs off Toward as far as that)
			Camera = { Back = 50, Up = 40, Tip = 38, Past = 55, Ahead = 0.5, Fast = 9, Follow = 6, Loose = 22, Turn = 1.5, Low = -89, High = 89, Fov = 62, Small = { Back = 46, Up = 39, Tip = 39.5, Lead = 0.35, Near = 0.85, Toward = 0.8, Follow = 6.5, Ease = 5 } },
		},
	},
}
