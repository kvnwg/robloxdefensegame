-- Giant Yo-Yo: a big gloved hand drops its yo-yo down the wall and out over the ground. It spins at the end of its string for a
-- moment and runs back up. The taller the building, the longer the string. Act: Services.Acts.GiantYoYo.
return {
	Id = "GiantYoYo", Name = "Giant Yo-Yo", Category = "Turret", Chance = 60, World = nil,
	Description = "A yo-yo runs down the wall and back up; the taller the wall, the longer its string. Hits both ways.",
	Color = Color3.fromRGB(63, 160, 230),
	Mounts = { "Ground", "Roof", "Wall" },
	Act = {
		Label = "Walk the Dog", Blurb = "Rolls out through the crowd and back, hitting both ways. High up its string is longer",
		Every = 2, Bank = 5, Range = 46, Full = 4,
		Tags = {
			{ Key = "Both", Label = "HITS TWICE", Color = "Cyan", Detail = "It rolls over everybody on its way out and again on its way back" },
		},
		-- its own numbers. The first is on the ground, the second from HighAt studs up; in between it grows evenly
		HighAt = 24,
		String = { 22, 42 },   -- studs it rolls out from the wall
		Out = 0.62, Back = 0.5, -- seconds to the end of its string and back to the wall: the longer the string, the faster
		Wall = 55,             -- studs a second down and up the wall
		Sleep = 0.35,          -- seconds it spins at the end
		Radius = 1.7,          -- the yo-yo
		Throw = 4.5,           -- studs round it that it hits while it spins there
		Part = 0.4, Spin = 0.2, -- the shares of its damage on the way out and at the end; the rest on the way back
	},
}
