-- Log Roller: a beaver gnaws logs off its pile and kicks them over the edge. They drop to the ground and roll out over the crowd.
-- The higher it stands, the longer and faster they roll and the harder they hit (Height: Data.TurretActRules). A wall breaks a
-- log. Act: Services.Acts.LogRoller.
return {
	Id = "LogRoller", Name = "Log Roller", Category = "Turret", Chance = 14, World = nil,
	Description = "Drops logs that roll out over the crowd: further, faster and harder the higher it stands. Walls stop them.",
	Color = Color3.fromRGB(160, 112, 63),
	Mounts = { "Ground", "Roof", "Wall" },
	Act = {
		Label = "Rolling Logs", Blurb = "Logs roll out over the crowd. The higher it stands, the further, faster and harder",
		Every = 1.6, Range = 46, Full = 5, Height = true,
		Tags = {
			{ Key = "Rolls", Label = "HIGH UP", Color = "Green", Detail = "Its logs roll further, faster and hit harder the higher it stands" },
		},
		-- its own numbers. The first is on the ground, the second from HighAt studs up; in between it grows evenly
		HighAt = 24,
		Length = { 24, 64 },   -- studs a log rolls
		Speed = { 20, 44 },    -- studs a second when it comes down; it slows down evenly to a stop
		Radius = 1.15,         -- a log
		Half = 2.9,            -- half its length
		Logs = 4,              -- rolling at once, at most
		Splinter = 3.2,        -- how far the firewood flies when it breaks
		-- piloted (Data.Piloting): a tower of logs. The next log swings on the crane, a press drops it on the pile. The fourth sets them all rolling, two
		-- abreast; so does one that is too far off, only then they go all over the place
		Pilot = {
			Pointer = "Yaw", Keys = { Move = "AIM", Button = "DROP" },
			Crowd = 1.19,          -- it is paid for hitting many at most so much (Data.Piloting; bench -pAll)
			Seat = { X = 5, Y = 0.7, Z = -0.6 },
			Logs = 4,              -- on the pile when it goes
			Next = 0.25,           -- seconds from a drop until the next one hangs there
			Swing = { 1.5, 1.2 },  -- seconds there and back: the first of a pile, the last
			Wide = 2.1,            -- studs it swings to each side
			Straight = 0.2,        -- so near to the middle (1 = as far as it swings): as good as it gets
			Slips = 0.75,          -- so far off it slides down, and the pile with it
			Lean = 1.2,            -- and so far when you add them all up
			Timber = 0.35,         -- seconds from the last one until they roll
			Row = 0.24,            -- seconds the second two come after the first two
			Wild = 34,             -- degrees they go astray when the pile came down by itself
			Slack = 0.5,           -- how far the client's clock may be from the server's (the message takes its time both ways)
			Full = 12,             -- monsters a whole pile has to roll over to be as good as it gets
			Score = { Drop = 0.17, Timber = 0.3 },
			Camera = { Back = 13, Up = 18, Side = -1.6, Ahead = 17, Low = -45, High = 0, Fov = 70 },
		},
	},
}
