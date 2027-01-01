-- Moon Winch: a rabbit in a treadwheel winds the moon down out of the sky. It comes over the horizon on its chain, nearer with every
-- pull, and loses stones and dust on the way. When it hangs over the lane the rabbit can't hold it any longer: down it comes, on everybody.
-- Then it floats home and the winding starts again. By night the moon is bigger. Act: Services.Acts.MoonWinch.
return {
	Id = "MoonWinch", Name = "Moon Winch", Category = "Turret", Chance = 2e18, World = nil,
	Description = "Winds the moon down on a chain. It rains stones on the way, and then it lands. Bigger at night.",
	Color = Color3.fromRGB(242, 226, 178),
	Mounts = { "Ground", "Roof", "Wall" },
	Act = {
		Label = "Moon Down", Blurb = "Winds the moon down on a chain: stones fall off it on the way, and then it lands on them",
		Every = 1, Range = 100, Full = 40, Bank = 15, Lob = true,
		Tags = {
			{ Key = "Blast", Label = "THE MOON LANDS", Color = "Yellow", Detail = "Every 14 seconds or so the moon comes down on the thickest crowd. By night it is a quarter wider" },
			{ Key = "Area", Label = "MOON STONES", Color = "Cyan", Detail = "With every pull at the chain stones come off it and fall on them" },
		},
		-- its own numbers
		Pulls = 12,           -- pulls at the chain, one every Act.Every seconds, until it hangs over the lane
		Radius = 17,          -- studs of the moon, and of what it hits
		Night = 1.25,         -- by night it is this much bigger
		Hang = 0.7,           -- seconds it hangs there and knows what is coming
		Fall = 0.55,          -- seconds it falls
		Lie = 0.75,           -- seconds it lies there, before it goes home (short: it hides who is behind it)
		LandShare = 0.54,     -- of its DPS since the last time is for the landing; the stones have the rest
		StoneShare = 0.64,    -- what one pull's stones spend (the purse sees to the sum)
		Stones = 4, StoneRadius = 5, StoneFly = 0.95, -- stones a pull; studs round each; seconds one falls
		After = 7,            -- so many stones, thrown up when it lands, come down round it
		-- played its own way: you dribble it (docs/design-review/piloting/PLAN.md)
		Pilot = {
			Pointer = "Point", Keys = { Move = "MOVE", Button = "SLAM" },
			Crowd = 0.97,          -- it is paid for hitting many at most so much (Data.Piloting; bench -pAll)
			Seat = { X = 4.6, Y = 0, Z = 1.4 },
			Word = { X = 0.7, Y = 0.36 },
			Size = 8.5,           -- studs of the moon while it is dribbled (it is the whole moon for the big one), and of what it hits
			Radius = 11,
			Tops = { 15, 21, 26, 30 }, -- studs under it at the top of its 1st, 2nd, 3rd bounce and of the big one...
			Ups = { 0.62, 0.7, 0.78, 1.05 }, -- ...and seconds until it is there
			Gold = 0.085, Off = 0.34, -- so many seconds round the top are the right moment; so far off it is quite wrong
			Slam = 0.14, SlamBig = 0.3, -- seconds down
			Lie = 0.07, LieBig = 0.55, -- seconds on the ground
			Come = 0.6,           -- seconds until it is there when you begin
			Speed = 52, Soft = 7, Near = 15, -- it goes after your point: studs a second, softly so many studs before it, never nearer to the wall...
			NearBig = 1.15,       -- ...and the whole moon no nearer than so many times its own radius
			Save = 0.45, Most = 5, -- of what it has is put aside for the big one, at most so many seconds of it
			Full = 14, FullBig = 24, -- so many under it can't be done better
			Score = 0.34, ScoreBig = 0.5, Fell = 0.1, -- how much a slam counts, the big one, and one you didn't touch
			Tell = 0.2,           -- seconds between two messages where it is, for everybody else
			Glide = { 44, 52 },   -- studs the ring goes for a radian of your hand: across, and away from you
			-- it goes along with the moon, seen from the castle but so many degrees from the side (the chain and the turret would be in front of it):
			-- studs behind and over the place where it lands, and how high over that you look; the higher this bounce, the further back and up
			Camera = { Aside = 42, Back = 30, Up = 27, Look = 3, Rise = 0.33, Away = 1.1, Follow = 5, Low = -89, High = 89, Fov = 58, Turn = 1.2,
				Small = { Look = -2, Rise = 0.4, Away = 1.6, Fov = 62 } },
		},
	},
}
