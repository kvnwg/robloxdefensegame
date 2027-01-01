-- Pocket Black Hole: it lives in the pocket of a pair of jeans and it is always hungry. It hops out over the crowd, space itself bends
-- up to it, and it slurps monsters up like spaghetti; then it is very quiet for a moment, and then it burps: out they fly, and
-- after them a star. It gets heavier with every meal, until the pocket hangs down to the ground, and after the third one the star is a big one.
-- Act: Services.Acts.PocketBlackHole.
return {
	Id = "PocketBlackHole", Name = "Pocket Black Hole", Category = "Turret", Chance = 1e22, World = nil,
	Description = "Please don't put your hands in there.",
	Color = Color3.fromRGB(142, 84, 255),
	Mounts = { "Ground", "Roof", "Wall" },
	Act = {
		Label = "Pocket Black Hole", Blurb = "Hops out over the crowd, slurps monsters up like spaghetti, gets heavier and burps out a star",
		Every = 4, Range = 115, Full = 36, Bank = 16, Lob = true,
		Tags = {
			{ Key = "Squeeze", Label = "SPAGHETTI", Color = "Purple", Detail = "Squeezes everybody round it, and slurps up to 12 of them up" },
			{ Key = "Move", Label = "BURP", Color = "Green", Detail = "Who still lives is thrown out again, back down the lane" },
			{ Key = "Star", Label = "STARS", Color = "Gold", Detail = "Every burp brings up a star that falls on the next crowd. It gets heavier: every third one is a big one" },
		},
		Go = 0.55,                      -- seconds from the pocket till it is over them
		-- by how much it has eaten: 1, 2, 3 meals
		Radius = { 19, 22, 26 },        -- studs round it that are squeezed
		Files = { 8, 10, 12 },          -- so many are slurped up at most
		Size = { 4.4, 5.3, 6.4 },        -- studs of radius it has itself
		Big = 3.2,                      -- studs of radius it can swallow
		Squeezes = 4, Squeeze = 0.35,   -- how often it squeezes while it eats, and how much of its damage that is
		Eat = 1.0, Quiet = 0.36,        -- seconds it eats, and is quiet then
		Out = 0.4,                      -- seconds through the air till they lie on the ground
		Throw = 17,                     -- studs they fly
		Burp = 0.25,                    -- of its damage: the burp, on those that come out and those round it
		Star = { 11, 13, 20 },          -- studs round the star that feel it
		Fall = 0.7,                     -- seconds the star flies
		-- piloted: a star lies in an elastic beside it. Pull back and let go: everything pulls it, so round the hole it goes, through the crowd, and in (Util.StarOrbit)
		Pilot = {
			Pointer = "Point", Keys = { Move = "AIM", Button = "PULL BACK", Hold = true },
			Crowd = 1.3,           -- it is paid for hitting many at most so much (Data.Piloting; bench -pAll)
			Ghost = 0.75, Seat = { X = 4.4, Y = 0, Z = 1.6 }, Word = { X = 0.5, Y = 0.3 },
			Free = 17,             -- studs the hole stays away from anything that is built
			Rest = 26,             -- studs from the hole the star lies, beside it
			Round = 72,            -- studs a second a star goes round it (as quick near it as far away)
			Pull = 16, Least = 2.5, -- studs the elastic gives; less than that is no shot
			Shot = { 25, 150 },    -- studs a second it leaves it with: hardly pulled, all the way
			Moon = 40, MoonOut = { 27, 34 }, -- the moon pulls as well: how much (as Round), and how far from the hole it hangs
			Drag = { 0.25, 0.22 }, -- it gets slower by so much a second, and more and more: about two rounds and it falls in
			Mouth = 3.5, Off = 60, Most = 3.4, -- studs from the hole: it is eaten; it is gone for good; and seconds it flies at most
			Wide = 3.5,            -- studs beside its way that feel it
			Section = 6,           -- points of its way (Util.StarOrbit) that hit together: about 0.2 s
			Fly = 0.6, Gulp = 0.5, -- of what it has: on its way; and of the rest: as it goes in (what is left is the burp)
			Tries = 26, Good = 0.95, -- ways to pull the best one is looked for with; and so much of that is as good as it gets
			Gold = 0.8, Row = 3,   -- so good is good: the third of those is too much for it. The Big Bang
			Lead = 1.6,            -- seconds ahead it looks where the crowd will be
			Move = 9,              -- studs the crowd must have gone before it hops after them
			First = 0.6, Next = 0.35, -- seconds of its first hop, and of one from there to the next place
			Hold = 7,              -- seconds the elastic holds; then it goes off by itself
			Size = { 3.9, 4.6, 5.3 }, High = 6.6, -- studs of radius it has, by how many good ones it ate; and how high it hangs
			Swallow = 20,          -- studs round it: those nearest are slurped up with the star (Files of them, as Grit allows)
			Eat = 0.6, Quiet = 0.25, -- seconds it eats, and is quiet then, before it burps
			Burst = 24,            -- studs round it that feel the gulp and the burp
			Swell = 0.6, Bang = 36, -- seconds until the Big Bang, and how far that goes
			Meteor = 0.8,          -- seconds until a star that flew off comes down on them after all
			Keep = 7,              -- seconds of its DPS in one star at most
			Score = 0.75,          -- how much a star counts
			Tell = 0.12,           -- seconds between two messages how it is pulled, for everybody else
			Glide = { 13, 17 },    -- studs the star goes for a radian of your hand: across, and towards you
			-- (Back and Up = studs from the hole; Short = it looks so far this side of it; Turn = how quickly it comes along)
			Camera = { Back = 43, Up = 43, Short = 0, Turn = 3.5, Low = -89, High = 89, Fov = 62, Small = { Up = 44 } },
		},
	},
}
