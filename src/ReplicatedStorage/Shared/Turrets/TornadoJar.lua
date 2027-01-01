-- Tornado Jar: a tornado in a preserving jar. The lid flies open, it slips out over the edge, grows as tall as a tower and wanders
-- through the crowd; every few seconds it swells, lifts some of them off their feet, whirls them round and throws them out.
-- Whatever it meets becomes part of it: a burning monster makes it a tower of fire, a snowball a blizzard, logs fly round in it.
-- When nobody is left it goes home. Act: Services.Acts.TornadoJar.
return {
	Id = "TornadoJar", Name = "Tornado Jar", Category = "Turret", Chance = 7e14, World = nil,
	Description = "Lets a tornado out of its jar. It wanders the lane, throws monsters about, and takes in what it meets: fire, snow, water, logs.",
	Color = Color3.fromRGB(130, 190, 214),
	Mounts = { "Ground", "Roof", "Wall" },
	Act = {
		Label = "Tornado", Blurb = "A tornado wanders through them and throws them about. Fire, snow, water and logs that get into it become part of it",
		Every = 1, Range = 86, Full = 26, Bank = 10, Lob = true,
		Tags = {
			{ Key = "Area", Label = "WANDERS THE LANE", Color = "Cyan", Detail = "It is out there as long as there are monsters, and goes where they are thickest" },
			{ Key = "Move", Label = "WHIRLS THEM OFF", Color = "Purple", Detail = "Every few seconds it lifts up to 6 and throws them back up the lane. Not bosses" },
			{ Key = "Mix", Label = "TAKES IT ALL IN", Color = "Orange", Detail = "Burning monsters make it burn, soaked ones make it a waterspout, snowballs a blizzard, and logs whirl along in it" },
		},
		-- its own numbers
		Out = 0.9,             -- seconds from the jar down to the lane
		Speed = 19,            -- studs a second
		Climbs = 4,            -- studs from its own building at most to climb over it...
		ClimbFor = 2,          -- ...to a crowd so many times the one it is in
		Radius = 8.5,          -- studs from its middle
		Ticks = 3,             -- hits a second
		Stay = 3,              -- seconds without anybody until it goes home
		GustEvery = 6.5,       -- seconds from one gust to the next (it wants GustFrom monsters near)
		GustFrom = 3, GustRadius = 11,
		Lift = 6, LiftSize = 3, -- it lifts this many, none wider than this (studs from its middle)
		Whirl = 1.6,           -- seconds they are gone (the Grit of each may give less)
		Throw = { 11, 19 }, Arc = 14, -- studs it throws them; how high over things in the way
		LandRadius = 4,        -- studs round one where it comes down
		GustShare = 0.4,       -- of its DPS since the last gust is for the ones it throws
		-- what it took in
		MixFor = 6,            -- seconds it stays in it
		Burns = 3,             -- fire: seconds they burn; half of what it does goes into it
		Slows = 0.65,          -- snow: they walk this fast, for a second
		Soaks = 3,             -- water: seconds they stay wet
		LogsWider = 2.5,       -- logs: it reaches this much farther
		-- piloted: you swing the storm about, heavy as it is, through whatever lies on the far side of the crowd: a campfire, a heap of snow, logs, a cow.
		-- Each whirls along in it. With three in it, it is twice the storm: the next time it goes through the thick of them everything flies out
		Pilot = {
			Pointer = "Point", Keys = { Move = "SWING IT" },
			Crowd = 1.2,            -- it is paid for hitting many at most so much (Data.Piloting; bench -pAll)
			Seat = { X = 2.9, Y = 0, Z = 1.6 },
			Speed = 30, Gain = 0.42, Soft = 9, -- studs a second; seconds until it has that (and until it has turned round); slower over the last studs
			Leash = 24,            -- your hand is never farther ahead of it than so many studs
			Ticks = 3,             -- hits a second
			Things = { "F", "S", "L", "C" }, -- what lies about: a campfire, a heap of snow, a stack of logs, a cow
			Beyond = 9,            -- studs from the storm's rim, on the far side of the thick of them, to the next one
			Pick = 7.5,            -- it is in when it is so near (studs from its middle)
			Lost = 9,              -- seconds until one nobody comes for is gone and another lies elsewhere
			Next = 0.25,           -- seconds from one to the next
			Holds = 3,             -- so many different ones: full
			Thick = 0.6,           -- full, it lets go where so much of the thickest there is stands in it...
			Late = 4,              -- ...or after so many seconds wherever anybody does
			Save = 0.34, SaveMost = 7, -- so much of what it earns waits for that; seconds of its DPS at most
			Burst = 15,            -- studs: as far as what flies out of it hits
			Grace = 2,             -- seconds the gust waits, so that it comes with that
			Share = 0.55, Most = 14, -- as good as it gets: so much of everybody in reach caught on the way to a thing, or so many (twice as many when all flies out)...
			Quick = 1.4, Slow = 3.6, -- ...and there within so many seconds; so many: too late to count
			Score = { Pick = 0.15, Burst = 0.3 }, -- how much each counts
			Glide = { 44, 60 },    -- studs your hand moves it for a radian, across and away from you
			Word = { X = 0.74, Y = 0.24 },
			-- (By = studs further round to the side when they stand at the wall, or the jar is in the way; Off = the middle of the picture is so far to their left)
			Camera = { Back = 42, Up = 36, Side = 14, By = 20, Near = 4, Down = 0.5, Off = 4, Turn = 1.2, Along = 2.2, Crowd = 0.7, Fov = 48, Low = -89, High = 89, Small = { Back = 39, Up = 34, Near = 14, Down = 0.5, Off = 7, Fov = 54 } },
		},
	},
}
