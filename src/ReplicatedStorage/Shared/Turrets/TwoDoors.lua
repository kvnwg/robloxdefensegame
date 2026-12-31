-- Two Doors: two hungry front doors that share one stomach. The red one stands where you put the turret, the blue one wherever you
-- like in the lane (Act.Ask: placed right after it, moved from its card). A red carpet shoots out of one of them, rolls up again with
-- everybody who stood on it, and the other door spits them out, together with whatever else was in there. Act: Services.Acts.TwoDoors.
return {
	Id = "TwoDoors", Name = "Two Doors", Category = "Turret", Chance = 5e13, World = nil,
	Description = "Two hungry doors with one stomach. You place both. In one door, out of the other, and both of them bite.",
	Color = Color3.fromRGB(232, 72, 72),
	Mounts = { "Ground", "Roof", "Wall" },
	Act = {
		Label = "Two Doors", Blurb = "A carpet pulls monsters in at one door; the other spits them out. You place the second door in the lane",
		Every = 2.7, Range = 80, Full = 27, Bank = 13, Lob = true,
		-- the second door: what the player is asked (TurretActs:Ask; BuildController, SelectController)
		Ask = { Kind = "Spot", Text = "MOVE 2ND DOOR", Name = "Second Door", Piece = "Door", Size = Vector3.new(8, 14, 5), Ring = 34, Reach = 60, Place = true,
			Tip = "Pick a new spot for the blue door", Far = "Too far from the red door", In = "Not inside a building" },
		Tags = {
			{ Key = "Doors", Label = "YOU PLACE BOTH", Color = "Blue", Detail = "The second door goes anywhere up to 60 studs from the first. Move it from the turret's card" },
			{ Key = "Bite", Label = "RED CARPET", Color = "Orange", Detail = "Everyone on the carpet is bitten; the small ones are pulled in and chewed" },
			{ Key = "Move", Label = "SPAT OUT", Color = "Purple", Detail = "They fly out of the other door, back down the lane, onto their friends" },
		},
		-- its own numbers
		Apart = 24,            -- studs in front of the red door the blue one stands until you say where
		Tongue = 34,           -- studs of carpet from the blue door (the red one: as far as it sees)
		Wide = 7,              -- studs of the lane it takes
		Out = 0.42,            -- seconds the carpet shoots out
		Eats = 5,              -- at most, of those on it
		Gulp = 2.4,            -- studs of radius it can swallow
		Stay = 1.5,            -- seconds from the bite until they land
		Bites = 0.45,          -- of its damage at the carpet, the rest where they land
		Splash = 9,            -- studs round where they land
		Back = 22,             -- studs back down the lane they go, when there is no crowd farther out
		-- piloted (Data.Piloting): the blue door hangs in the sky over your pointer, and a press opens the red one as a trapdoor in the grass there. In at the
		-- bottom, out at the top: as long as one is over the other they fall round and round, faster and faster. Then pull the blue one away over the others
		Pilot = {
			Pointer = "Point", Keys = { Move = "2ND DOOR", Button = "TRAPDOOR" },
			Crowd = 1.15,         -- it is paid for hitting many at most so much (Data.Piloting; bench -pAll)
			Seat = { X = 4.2, Y = 0, Z = 1 },
			High = 19,            -- studs over the grass the blue door hangs
			Fly = 140, Soft = 5,  -- studs a second it follows your pointer; softly over the last studs
			Wide = 6.5,           -- studs round the middle of the trapdoor that fall in
			Eats = 9,             -- at most so many of them (as their Grit allows)
			Drop = 0.18,          -- seconds until they are through
			Laps = { 0.5, 0.4, 0.32, 0.27, 0.24 }, -- seconds each fall takes; the last one always goes to the ground
			Over = 5.5,           -- the blue door may be so many studs beside the trapdoor
			Pull = 28,            -- studs from the trapdoor the blue door can be pulled away while somebody falls (about as far as their Grit goes)
			Good = 3,             -- so many times round is as good as it gets
			Loop = 0.4,           -- the share of its time that goes into the falls; the rest is for the end of it
			Next = 0.4,           -- seconds until the next trapdoor (a press before that is kept)
			Full = 14,            -- monsters they land on that are as many as anybody could ask for
			Score = { Rain = 0.3, Miss = 0.1 },
			Tell = 0.16,          -- seconds between two places of the blue door for everybody else
			Glide = { 44, 60 },   -- studs for a radian of your hand
			Word = { X = 0.5, Y = 0.3 },
			Near = 17,            -- studs from its foot the doors stay away from their own castle
			-- (High0 = studs over the grass it looks at)
			Camera = { Back = 42, Up = 25, High0 = 4, Follow = 6, Turn = 1.6, Low = -89, High = 89, Fov = 64,
				Past = 20, -- (so many studs beside its own castle, when that would be in the way)
				Small = { Back = 47, Up = 28, High0 = 2 } },
		},
	},
}
