-- Pinball Cannon: one steel ball that never stops. It goes from monster to monster, off your walls and off bumpers that pop up out of
-- the ground, and every bounce makes it faster and its bang wider. The lane is the table. Act: Services.Acts.PinballCannon.
return {
	Id = "PinballCannon", Name = "Pinball Cannon", Category = "Turret", Chance = 250e6, World = nil,
	Description = "One ball. No rules. Your castle is the table and the monsters are the points.",
	Color = Color3.fromRGB(226, 58, 58),
	Mounts = { "Ground", "Roof", "Wall" },
	Act = {
		Label = "Multi-bounce", Blurb = "One ball that never stops: off monsters, walls and bumpers, faster with every bounce",
		Every = 1, Range = 56, Full = 14, Bank = 5,
		Tags = {
			{ Key = "Bounce", Label = "NEVER STOPS", Color = "Cyan", Detail = "The ball bounces from monster to monster, off walls and off bumpers that pop out of the ground" },
			{ Key = "Faster", Label = "FASTER", Color = "Orange", Detail = "Every bounce makes it 5% faster, up to twice as fast, and its bang wider" },
		},
		-- its own numbers
		Lead = 0.25,          -- seconds from the plunger's pull to the shot; also how far ahead the next bounces are worked out
		Speed = 50,           -- studs a second it leaves the cannon with
		Faster = 1.05,        -- times that with every bounce
		SpeedMax = 100,       -- never faster than this
		Shot = 95,            -- studs a second from the cannon down to the first monster
		Least = 0.07,         -- seconds a bounce takes at least
		Bounces = 11,         -- most bounces worked out at once
		Radius = 1.8,         -- the ball
		Ring = { 4, 7 },      -- studs round a bounce that its bang reaches: at first, and at full speed
		Reach = 26,           -- studs to the next monster at most; farther ones it gets to off a bumper
		Table = 4,            -- every so many bounces it goes for a wall or a bumper
		Wall = 15,            -- studs to a wall it can bounce off
		Bumper = { 9, 13 },   -- studs from the ball that a bumper pops up
		Direct = 0.55,        -- share of a bounce's damage for the monster it hits; the rest is the bang round it
		Dull = 0.3,           -- what a bounce off a wall or a bumper is worth next to one off a monster
	},
}
