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
	},
}
