-- Pinball Cannon: one steel ball that never stops. It goes from monster to monster, off your walls and off bumpers that pop up out of
-- the ground, and every bounce makes it faster and its bang wider. The lane is the table. Act: Services.Acts.PinballCannon.
return {
	Id = "PinballCannon", Name = "Pinball Cannon", Category = "Turret", Chance = 250e6, World = nil,
	Description = "One ball. No rules. Your castle is the table and the monsters are the points.",
	Color = Color3.fromRGB(226, 58, 58),
	Mounts = { "Ground", "Roof", "Wall" },
	Act = {
		Label = "Multi-bounce", Blurb = "One ball that never stops: off monsters, walls and bumpers, faster with every bounce",
		Every = 1, Range = 56, Full = 14, Bank = 9,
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
		Few = 6,              -- not even one of so many bounces would be off a monster (it got behind a wall): home, and out again
		Dull = 0.3,           -- what a bounce off a wall or a bumper is worth next to one off a monster
		-- piloted (Data.Piloting; Util.PinTable has the table itself): the lane is the table, the two flippers at the foot of the wall are yours. The
		-- ball rolls along a flipper to its tip; where it is when you flip says where it goes (a line shows it). Past both: TILT!, the next one.
		Pilot = {
			Pointer = "Yaw", Keys = { Left = "LEFT", Right = "RIGHT", Two = "FLIPPERS" },
			Crowd = 1.18,         -- it is paid for hitting many at most so much (Data.Piloting; bench -pAll)
			Seat = { X = 3.6, Y = 0, Z = 1.6 },
			Word = { X = 0.5, Y = 0.3 },
			Off = 1.5,            -- studs from the wall's foot to the table
			Narrow = 0.6,         -- never narrower than this share of its width, however little room there is
			Rise = 0.4,           -- seconds until it is up and the first ball comes
			Load = 0, Lead = 0.1, -- seconds from one ball lost to the next, and that its plunger is pulled
			Serve = 0.2, First = 3, -- a new ball: the share of what is saved up that it costs, and how often it bounces before it comes down
			Early = 0.14,         -- a flip so many seconds before the ball is there still gets it
			Bounces = 6,          -- up there, from one flip to the next
			Reach = 17,           -- studs from one monster to the next at most
			Near = 3,             -- studs beside its way that count for how good a flip was
			Multi = 5, More = 2,  -- so many flips in a row: so many more balls
			UpShare = 0.78, RollShare = 0.03, -- shares of what a flip pays: for the bounces up there; for each one it rolls over coming down
			Slap = 7, SlapShare = 0.2, -- studs round a flipper that it slaps, and its share
			High = 16,            -- it comes down from at least so many studs out
			Most = 4.5, Fill = 1.6, -- seconds of DPS it can save up for a flip, and how many a second
			Turn = 28, After = 0.35, -- it lies where you point: so many degrees past its side for so many seconds
			Patience = 3,         -- watching the ball come down is playing too (Data.Piloting.Idle and so many seconds after the last flip it fights by itself)
			Score = 0.47, Lost = 0.35, -- how much a flip, and a ball lost, counts for how good you are
			-- (from over the wall down onto the table, as you stand at a real one; it leans with the ball, and with you when you point past the side.
			-- High: from a wall so many studs up (as at To) it looks down in front of it. Out: until the table is there)
			Camera = { Back = 4.5, Up = 28, Far = 13.3, Fov = 73, Lean = 0.2, Turn = 0.3, Low = -60, High = 60,
				Tall = { From = 11, To = 18, Back = 1.5, Up = 36, Far = 11, Fov = 74 }, Out = { Back = 9, Up = 12, Side = 3 },
				Small = { Far = 11.6 } },
		},
	},
}
