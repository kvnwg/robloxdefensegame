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
	},
}
