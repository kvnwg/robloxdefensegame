-- The Dragon Egg: a red hot egg on a heap of gold. For five waves it spits sparks; then something looks out, and from there on
-- it only gets bigger: every ten waves, until at fifty it takes off and circles your castle. It stays what it is wherever you put it.
-- Act: Services.Acts.DragonEgg.
return {
	Id = "DragonEgg", Name = "Dragon Egg", Category = "Turret", Chance = 2e15, World = nil,
	Description = "Keep it warm. Keep it safe. In five waves it hatches, in fifty it circles your castle. If it breaks, it's gone.",
	Color = Color3.fromRGB(226, 60, 44),
	Mounts = { "Ground", "Roof", "Wall" },
	Act = {
		Label = "Dragon Egg", Blurb = "Spits sparks, hatches after 5 waves and grows every 10. At 50 it flies",
		Every = 2.5, Range = 78, Full = 34, Bank = 14, Grow = true, Keep = true, Lob = true,
		Tags = {
			{ Key = "Grow", Label = "GROWS UP", Color = "Gold", Detail = "Hatches after 5 waves, grows every 10 and takes off at 50: from 0.8x its damage to 1.25x. Moved, picked up or saved, it stays as big as it is" },
			{ Key = "Breath", Label = "DRAGON FIRE", Color = "Orange", Detail = "Sweeps its fire over the crowd, and the ground burns on for a moment. The bigger it is, the wider the fire" },
			{ Key = "Egg", Label = "ONLY ONE EGG", Color = "Purple", Detail = "If it breaks, it's gone, and so is your dragon" },
		},
		-- its own numbers
		-- what it is after so many waves: Size (of the drawn dragon, 1 = as built), Long and Wide = studs its fire sweeps over
		Forms = {
			{ At = 5, Size = 0.62, Long = 30, Wide = 10 },
			{ At = 15, Size = 0.8, Long = 36, Wide = 12 },
			{ At = 25, Size = 1, Long = 42, Wide = 14 },
			{ At = 35, Size = 1.2, Long = 46, Wide = 16 },
			{ At = 45, Size = 1.4, Long = 50, Wide = 18 },
			{ At = 50, Size = 1.75, Long = 60, Wide = 20, Flies = true },
		},
		Grown = 50,            -- waves till it is as strong as it gets
		Sparks = 11,           -- the egg: so many a spit
		Spit = 1.5,            -- ...over so many seconds
		Fly = 0.95,            -- seconds a spark is in the air
		Around = 20,           -- studs round the thickest crowd they come down in
		Splash = 7,            -- studs hit where one lands
		Lead = 0.55,           -- it takes a breath
		Sweep = 1.15,          -- seconds the fire sweeps
		Bites = 8,             -- so many hits along the way
		Burn = 0.25,           -- share of its damage in the burning ground
		Burns = 3, BurnEvery = 0.45, -- it burns so many times, so often
		-- piloted: as long as it is an egg, you sit on it. It tips whichever way it likes and you lean against that; what is kept warm hatches sooner. Hatched,
		-- you ride it, whatever its size: it flies on and on, your hand turns it, and as long as you hold it is down low and breathes fire along its way
		Pilot = {
			Pointer = "Point", Keys = { Move = "LEAN / FLY", Button = "FIRE", Hold = true },
			Crowd = 1.2,           -- it is paid for hitting many at most so much (Data.Piloting; bench -pAll, and -g15, -g50); by what it is: Egg.Of, Ride.Of
			Seat = { X = 2.9, Y = 0, Z = 1.4 },
			Halt = 3,              -- seconds without your hand until nobody steers (flying straight on needs none), and it goes home and fights by itself
			-- the egg
			Egg = {
				Studs = 30,        -- its lean as a pointer: studs for a radian
				Fall = 3, Drag = 0.6, Hand = 1.7, -- how quickly it falls, how thickly, and what a radian of your hand does against it
				Kick = { 0.25, 0.5 }, Kicks = { 0.9, 1.8 }, -- somebody in there kicks: so hard (radians a second), so many seconds apart
				Good = 0.2, Over = 0.75, -- radians: nice and warm; it tips over
				Up = 1.15,         -- seconds until you sit on it again
				Least = 0.6, Late = 2.4, -- seconds of sitting before it spits when you say so; and by itself
				Sparks = { 4, 11 }, Gap = 0.06, -- so many, by how long that was; seconds between two
				Back = 0.4,        -- a spit kicks it, too
				Warm = 18,         -- so many good seconds in a wave: that wave counts twice for the egg
				Of = 14,           -- a spit is paid as one that hits so many
				Score = 0.2,       -- how much a spit counts (after Late seconds; less after less)
				Halt = 1.2,        -- seconds without your hand until it stands still
			},
			-- the dragon
			Ride = {
				Speed = 36, Swoop = 30, -- studs a second; and while it breathes
				Turn = 3.4, Sharp = 4, Soft = 8, Edge = 26, Hand = 1.6, -- it comes round (Util.PilotMoves.Fly); your hand at most so far ahead (radians)
				High = { 9, 5 }, Low = { 4, 3.6 }, -- studs over the ground, and so many more for each size (Forms)
				Ahead = { 22, 17 }, Near = { 14, 13 }, Dive = 5, -- its fire comes down so far ahead, and so much more for each size; low down so near (that quickly)
				Air = 34, Refill = 0.9, Least = 0.3, -- a breath lasts Forms.Long / Air seconds; it gets back so much of a second in a second; not with less than
				Beat = 0.1,        -- seconds from one hit to the next along the way
				Pour = 0.8,        -- what it has saved is out within so many seconds of fire
				Most = 5,          -- seconds of its DPS it saves up at most
				Share = 0.13, Full = 7, -- as good as it gets: so much of everybody in reach under its fire all the time, or so many...
				Fair = 0.55,       -- ...for so much of a full breath (less: it counts less)
				Of = { 5.4, 13.3 }, -- a breath is paid as one that hits so many, and so many more for each size (by itself a big one's hits that many more, too)
				Score = { 0.28, 0.15 }, -- how much a breath counts, and so much more for each size (a big one's are long and few)
			},
			Glide = { 24, 24 },
			Word = { X = 0.72, Y = 0.3 },
			Camera = { Low = -89, High = 89,
				Egg = { Back = 8, Up = 14, Side = 6, Ahead = 9, Turn = 0.8, Fov = 56 },
				Ride = { Back = { 12, 10 }, Up = { 9, 19 }, Ahead = { 17, 15 }, Fov = 60, Follow = 5 },
				Small = { Ride = { Back = { 12, 10 }, Up = { 9, 19 }, Ahead = { 13, 11 }, Fov = 60, Follow = 5 } } }, -- (a phone: it flies above the gauge)
		},
	},
}
