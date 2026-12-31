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
	},
}
