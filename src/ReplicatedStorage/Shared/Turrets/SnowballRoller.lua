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
			{ Key = "Move", Label = "TAKES ALONG", Color = "Blue", Detail = "Small monsters roll along inside the ball and fall out where it bursts" },
		},
		-- its own numbers
		Balls = 2,            -- rolling at once: the next one waits until one has burst
		Speed = 24,           -- studs a second
		Length = 44,          -- studs it rolls at most
		Radius = 1.4, RadiusMax = 4, Wider = 0.35, -- the ball, and how much wider each monster makes it
		Ahead = 12,           -- with nobody new within this many studs ahead it has done its work and bursts
		Pick = 0.08,          -- what a monster it picks up takes: this share of the ball
		CarrySize = 1.8,      -- monsters up to this radius roll along inside it, at most CarryMost...
		CarryMost = 6,        -- ...(it takes them as far as their Grit pays for)
		Carry = 7,            -- studs it shoves a bigger one
		Burst = 6, BurstGrow = 0.5, -- studs around the end, and more for every monster picked up
		-- piloted (Data.Piloting): you steer the ball from behind it and burst it
		Pilot = {
			Pointer = "Yaw", Keys = { Move = "STEER", Button = "BURST" },
			Crowd = 1.2,            -- it is paid for hitting many at most so much (Data.Piloting; bench -pAll)
			Seat = { X = 2.9, Y = 0.7, Z = 1.4 }, -- beside the snowman
			Speed = 23, Turn = 3.2, -- studs and radians a second
			Last = 7,             -- seconds it rolls at most; at the end of the turret's range it bursts too
			Most = 5,             -- seconds of its DPS that go into one ball at most
			Swell = 0.24, RadiusMax = 4, -- studs it grows a second it rolls (monsters: Wider), and how big it gets
			CarryMost = 10, Carry = 3, -- small monsters in it at once, and seconds they stay
			Next = 0.55,          -- seconds from a burst to the next ball
			Full = 12,            -- monsters a burst has to catch to be as good as it gets
			Score = 0.45,         -- how much one burst counts
			Tell = 0.12,          -- seconds between two tracks for everybody else
			Camera = { Back = 10.5, BackGrow = 1.8, Up = 8.6, UpGrow = 3.4, Ahead = 4, Fov = 72, FovGrow = 2.2, Follow = 5.5 },
		},
	},
}
