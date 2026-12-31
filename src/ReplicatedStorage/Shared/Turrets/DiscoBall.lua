-- Disco Ball: hangs over the thickest of the crowd. Its beams turn and burn what they sweep over, on the beat; when the beat
-- drops, everyone in the light has to dance. Act: Services.Acts.DiscoBall.
return {
	Id = "DiscoBall", Name = "Disco Ball", Category = "Turret", Chance = 2e6, World = nil,
	Description = "Hangs over the crowd. Its beams burn, and when the beat drops everyone has to dance.",
	Color = Color3.fromRGB(236, 120, 214),
	Mounts = { "Ground", "Roof", "Wall" },
	Act = {
		Label = "Disco", Blurb = "Its beams burn the crowd to the beat; on the drop everyone dances",
		Every = 0.5, Range = 58, Full = 14, Bank = 4, Lob = true,
		Tags = {
			{ Key = "Sweep", Label = "BEAMS", Color = "Pink", Detail = "Turning beams burn every monster they sweep over" },
			{ Key = "Hold", Label = "DANCE", Color = "Purple", Detail = "Every 8 seconds the beat drops and monsters in the light dance for a moment. Bosses don't stay long" },
		},
		-- its own numbers
		Light = 20,           -- studs around the point under the ball that are in the light
		Hang = 16,            -- studs the ball hangs over the ground
		Fly = 9,              -- studs a second it moves over the lane, after the crowd
		Beams = 4,
		Spin = 100,           -- degrees a second they turn (angle = Spin x server time: clients draw the same)
		DropEvery = 8,        -- seconds from one drop of the beat to the next
		DropWarn = 1,         -- seconds the music builds up before it (clients see it coming)
		DropShare = 1.5,      -- seconds of its DPS the drop itself spends over everyone in the light
		Dance = 1.4,          -- seconds they dance
	},
}
