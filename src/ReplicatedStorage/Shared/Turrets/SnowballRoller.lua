-- Snowball Roller: rolls snowballs out along the ground. A ball picks up what it meets, takes it along a little, grows with
-- every monster and bursts at the end (at a wall, on a boss, or with nobody left ahead). Snow puts fires out. Act: Services.Acts.SnowballRoller.
return {
	Id = "SnowballRoller", Name = "Snowball Roller", Category = "Turret", Chance = 150, World = nil,
	Description = "Rolls snowballs that pick up monsters, grow, and burst at the end.",
	Color = Color3.fromRGB(214, 236, 250),
	Mounts = { "Ground", "Roof", "Wall" },
	Act = {
		Label = "Snowballs", Blurb = "Its snowballs pick monsters up, grow and burst",
		Every = 1.8, Range = 54, Full = 7, Lob = true,
		Tags = {
			{ Key = "Burst", Label = "GROWS & BURSTS", Color = "Cyan", Detail = "Every monster a snowball meets makes it bigger; it bursts at the end of its way" },
			{ Key = "Move", Label = "TAKES ALONG", Color = "Blue", Detail = "Monsters it picks up are carried a little way back" },
		},
		-- its own numbers
		Balls = 2,            -- rolling at once: the next one waits until one has burst
		Speed = 24,           -- studs a second
		Length = 44,          -- studs it rolls at most
		Radius = 1.4, RadiusMax = 4, Wider = 0.35, -- the ball, and how much wider each monster makes it
		Ahead = 12,           -- with nobody new within this many studs ahead it has done its work and bursts
		Pick = 0.08,          -- what a monster it picks up takes: this share of the ball
		Carry = 7,            -- studs it takes a monster along (paid from the monster's Grit)
		CarryMost = 6,        -- monsters it carries at most
		Burst = 6, BurstGrow = 0.5, -- studs around the end, and more for every monster picked up
	},
}
