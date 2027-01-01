-- Land Whale: a whale in a tub that is much too small for it. The ground is water to it: when monsters come it dives through the
-- floor of the tub and swims under the lane, blowing as it goes; its tail stays in the tub and wags. Then it jumps out of the ground under the
-- biggest crowd, right across the lane, and falls on them flat. Act: Services.Acts.LandWhale.
return {
	Id = "LandWhale", Name = "Land Whale", Category = "Turret", Chance = 1e19, World = nil,
	Description = "The ground is water to it. It swims under the lane, jumps out under the biggest crowd and falls on them.",
	Color = Color3.fromRGB(74, 128, 200),
	Mounts = { "Ground", "Roof", "Wall" },
	Act = {
		Label = "Belly Flop", Blurb = "Swims under the lane and blows, then jumps out under the biggest crowd and falls flat on it",
		Every = 1.2, Range = 96, Full = 40, Bank = 13, Lob = true,
		Tags = {
			{ Key = "Blast", Label = "BELLY FLOP", Color = "Blue", Detail = "Every 8 seconds it jumps out of the ground and lands across the lane, on everybody under all 46 studs of it" },
			{ Key = "Area", Label = "SWIMS UNDER THEM", Color = "Cyan", Detail = "In between it swims to and fro through the crowd and blows water up under them" },
			{ Key = "Soak", Label = "SOAKS", Color = "Cyan", Detail = "Who it splashes is wet for a while: fires go out, and lightning hits twice as hard" },
		},
		-- its own numbers
		Out = 1.1,             -- seconds from the tub to the lane
		Speed = 30,            -- studs a second it swims
		Wake = 11,             -- studs wide, what its back runs into
		BlowRadius = 6.5,      -- studs round it when it blows, once every leg
		SwimShare = 0.85,       -- what a leg spends: BlowPart of it for the blow, the rest for the back
		BlowPart = 0.6,
		JumpEvery = 8,         -- seconds
		Under = 0.55,          -- seconds the ground shakes before it comes out
		Air = 1.35,            -- seconds it is in the air
		Lie = 0.9,             -- seconds until it is under again
		Long = 46, Wide = 16,  -- studs it falls on
		Enough = 24,           -- monsters under it are enough: more don't make it pick another way to fall
		JumpShare = 0.7,      -- of its DPS since the last jump
		SplashPart = 0.22, SplashRadius = 27, -- this much of it for the wave that runs out round it
		Soaks = 3,             -- seconds they stay wet
		Stay = 3,              -- seconds without anybody until it goes home
		-- Piloted (Services.Acts.LandWhale Pilot): you swim under the lane and see them from below, their feet on the water. Line them up and tap: it leaps
		-- out of the ground. Its shadow glides over them; tap again and it drops flat on whoever is in it. Forget to, and it falls at the end of its jump;
		-- stay under too long, and it has to come up for air.
		Pilot = {
			Pointer = "Yaw", Keys = { Move = "SWIM", Button = "LEAP" }, Crowd = 0.9,
			Seat = { X = 0.6, Y = 0, Z = 3.1 }, Word = { X = 0.5, Y = 0.3 },
			Speed = 33, Turn = 2.9,        -- studs and radians a second under the lane
			Whip = 2.6, WhipFor = 0.8,     -- so many times faster still it turns when it has just gone under, for so many seconds (less and less)
			Rim = 13,                      -- studs from the end of its range where it turns along it
			Breath = 5.5,                  -- seconds it stays under at most
			Ready = 0.45, Early = 0.4,     -- seconds under until it can leap again; a tap so much too early still counts
			Under = 0.32, Run = 6,         -- seconds and studs from the tap to the hole it comes out of
			First = 3, Fly = 31,           -- its shadow comes out so many studs past the hole, and glides on so fast
			Peak = 27, Air = 1.75,         -- studs up; seconds until it lies there, if you don't tap
			Soonest = 0.3, Drop = 0.27,    -- seconds in the air before it can drop, and that takes
			Lie = 0.55, Past = 14,         -- seconds it lies there until it is under again, so many studs on
			Bump = 0.4, BumpShare = 0.22,  -- its back runs into those over it so often; this much of its DPS
			Full = 30, Good = 0.8,         -- falling on this much of the most it could have fallen on (Full monsters at most) is as good as it gets
			Most = 7,                      -- seconds of its DPS it puts into one jump at most
			Spend = 0.8,                   -- at least so much of what it has saved up goes into the next one (what fell on nobody comes back)
			-- who stands where it comes out ends in its mouth and leaves it again through the hole in its back (paid from their Grit; never towards the castle)
			Gulp = { Radius = 7, Most = 5, Size = 3.2, Seconds = 1.25, Far = 34, Arc = 24 },
			-- under the lane it is so many studs down, and the camera right behind it, looking up so many degrees: the whale below, their feet above it.
			-- in the air the camera looks from the side, down on its shadow
			Deep = 33,
			Camera = { Back = 55, Down = 5, Tip = 14, Fov = 66, Behind = 30, Above = 40, Side = 35, Small = { Back = 50, Behind = 28, Above = 38, Side = 33 } },
		},
	},
}
