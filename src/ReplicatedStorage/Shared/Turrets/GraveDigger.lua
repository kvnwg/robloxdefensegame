-- Grave Digger: swings his giant shovel at whoever comes near his graveyard and flings earth and gravestones at the others. Every
-- tenth monster that dies near him gets up again as bones and fights for you until the wave ends. Act: Services.Acts.GraveDigger.
return {
	Id = "GraveDigger", Name = "Grave Digger", Category = "Turret", Chance = 7e11, World = nil,
	Description = "Swings his shovel at what comes near. Every tenth monster killed near him gets up again and fights for you.",
	Color = Color3.fromRGB(126, 214, 150),
	Mounts = { "Ground", "Roof", "Wall" },
	Act = {
		Label = "Digs Them Up", Blurb = "Shovel and gravestones. Every tenth monster killed near him gets up and fights for you",
		Every = 1.3, Range = 54, Full = 15, Bank = 5, Lob = true,
		Tags = {
			{ Key = "Helpers", Label = "RAISES 1 IN 10", Color = "Green", Detail = "Every tenth monster killed near him gets up again and fights for you until the wave ends (at most 8)" },
			{ Key = "Blast", Label = "SHOVEL", Color = "Orange", Detail = "A swing through everyone near him, or a gravestone on the heads of those further off" },
		},
		-- its own numbers
		Swing = 19, SwingHigh = 13, -- studs his shovel sweeps, and how far down from where he stands
		Arc = 80,             -- degrees to each side
		Windup = 0.4,         -- seconds before the shovel is there
		FlySpeed = 58, FlyMin = 0.5, -- a gravestone through the air
		Blast = 6.5,          -- studs round where it lands
		Pack = 8,
		-- the dead
		Every10 = 10,         -- every so-many-th
		Near = 50,            -- studs from him, whoever killed it
		Dead = { Most = 8, Rise = 1.2, Speed = 15, Reach = 1.4, Hit = 0.5, Share = 0.075, Life = 200 }, -- (Rise: seconds it climbs out; Share: of his DPS, each)
		-- piloted: he leaves his graveyard and walks about among them (docs/design-review/piloting/PLAN.md)
		Pilot = {
			Pointer = "Point", Keys = { Move = "WALK", Button = "SHOVEL" }, Dig = "DIG UP",
			Crowd = 1.25,         -- it is paid for hitting many at most so much (Data.Piloting; bench -pAll)
			Seat = { X = 4.2, Y = 0, Z = 0.8 },
			Leap = 0.55,          -- seconds from his graveyard down into the lane, and back
			Speed = 27, Quick = 9, Soft = 5, -- studs a second, how soon he has that speed, studs before the point where he slows down
			Body = 1.8,           -- studs he keeps off walls
			Lead = 20,            -- studs your point is ahead of him at most
			Radius = 11.5,        -- studs the shovel reaches all round him
			Wind = 0.12, Spin = 0.34, Next = 0.55, -- seconds until it is there, once round, and from one to the next
			Knock = 5, Toss = 2.2, Fly = 0.32, -- studs it throws them outwards, how high, seconds (paid from their Grit)
			-- the graves: somebody goes under for every good hit, and every tenth that dies near by
			Bury = 5,             -- so many in one blow and one of them goes under
			Most = 5, Apart = 7, Ripe = 1.2, DigIn = 9, Dug = 2, -- so many at once, studs between two, seconds until they can be dug up, studs from him, so many in one blow
			Full = 30, Worth = 4, Sharp = 1.5, -- in one blow to be as good as it gets (or as many as the best place has); a grave counts as so many; half as good is worth this power of it
			Score = { Hit = 0.3, Miss = 0.15 },
			Word = { X = 0.77, Y = 0.34 }, -- where its words come up, shares of the screen (beside him, he is tall)
			Tell = 0.12,          -- seconds between two words to the others where he is
			Glide = { 30, 38 },   -- studs the point goes for a radian of your hand: across, and away from you
			Camera = { Back = 23, Up = 26, CloseBack = 14, CloseUp = 34, Ahead = -2, Grave = 16, Follow = 7, Turn = 1.1, Low = -89, High = 89, Fov = 54,
				Small = { Ahead = -4, Fov = 57 } },
		},
	},
}
