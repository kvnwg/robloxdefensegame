-- Hornet Hive: a swarm darts out, stings and comes home, again and again. Every monster it kills adds a hornet, until the wave ends.
-- Act: Services.Acts.HornetHive.
return {
	Id = "HornetHive", Name = "Hornet Hive", Category = "Turret", Chance = 8e3, World = nil,
	Description = "Somebody kicked it. Hornets sting and come home, and every kill adds one until the wave ends.",
	Color = Color3.fromRGB(240, 178, 48),
	Mounts = { "Ground", "Roof", "Wall" },
	Act = {
		Label = "Growing swarm", Blurb = "Hornets sting and come home; every kill adds one until the wave ends",
		Every = 1.4, Range = 52, Full = 6, Grow = true, Lob = true,
		Tags = {
			{ Key = "Grow", Label = "GROWS", Color = "Gold", Detail = "Every kill adds a hornet, up to 12: 1.5x as strong. A new wave starts small again" },
			{ Key = "Swarm", Label = "SWARM", Color = "Orange", Detail = "Hornets fly over walls and each stings another monster, fliers too" },
		},
		-- its own numbers
		Hornets = 4,          -- at the start of a wave
		Most = 12,
		Speed = 46,           -- studs a second
		Quick = 0.35,         -- seconds a flight takes at least...
		Slow = 0.85,          -- ...and at most
		Apart = 0.05,         -- seconds between two stings
		Pack = 13,            -- studs round the first monster the others look for theirs
		-- piloted (Data.Piloting): the swarm is where your pointer is; whoever it brushes is stung, and then not again for a moment
		Pilot = {
			Pointer = "Point", Keys = { Move = "SWEEP" },
			Crowd = 1,            -- it is paid for hitting many at most so much (Data.Piloting; bench -pAll)
			Hatch = { 10, 2 },    -- so many kills for the next hornet while somebody is on it: hands off, and sweeping...
			Stings = 150,         -- ...or so many stings of yours
			Seat = { X = 3.4, Y = 0, Z = 0.4 },
			Word = { X = 0.3, Y = 0.6 },  -- where the words come up (left of the nest)
			Fly = 85, Soft = 3,   -- studs a second the swarm goes after your pointer; softly over the last few
			Touch = 2.1, Wider = 0.14, -- studs round it that it stings; so many more with every hornet
			Again = 1.1, AgainBoss = 0.4, -- seconds until the same monster can be stung again; a boss sooner
			Most = 3,             -- seconds of damage they save up at most while they sting nobody
			Beat = 0.2,           -- the stings of so many seconds share what there is
			Sweep = 1,            -- so many seconds of them count together for hitting many
			Good = 2.5,           -- so many new ones in a beat: as good as it gets
			Share = 0.5,          -- (or with only a few of them about: this much of those that can be stung)
			Score = 0.045,        -- how much a beat counts
			String = 0.045,       -- seconds one hornet flies behind the one before it
			Up = 2.6,             -- studs over the ground
			Glide = { 26, 40 },   -- studs the pointer goes for a radian of your hand: across, and away from you
			Big = 1.6,            -- the hornets are drawn so much bigger
			Camera = { Back = 8.5, Up = 12.5, Side = -5, Low = -89, High = 89, Fov = 56, Turn = 1.6, Loose = 10, See = 0.9 },
		},
	},
}
