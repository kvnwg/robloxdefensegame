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
	},
}
