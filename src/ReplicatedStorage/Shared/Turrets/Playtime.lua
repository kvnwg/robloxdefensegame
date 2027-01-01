-- Playtime: a small play table with a toy castle, three toy monsters, and a small hand coming out of a small cloud. What the small hand does on
-- the table, a giant child does out there: its face comes up over the horizon, and a hand as big as a house reaches down out of the clouds
-- and plays with whoever is on the lane. It drives a car through them, lets a dinosaur jump on them, makes some of them fly, and
-- builds a tower on them and flicks it over. Act: Services.Acts.Playtime.
return {
	Id = "Playtime", Name = "Playtime", Category = "Turret", Chance = 5e22, World = nil,
	Description = "Somebody very big has found your castle. A giant child's hand comes out of the sky and plays with the monsters.",
	Color = Color3.fromRGB(255, 138, 76),
	Mounts = { "Ground", "Roof", "Wall" },
	Act = {
		Label = "Playtime", Blurb = "A giant hand plays: toy car, dinosaur, aeroplane, and a tower of blocks that it knocks over",
		Every = 0.6, Range = 112, Full = 45, Bank = 12, Lob = true,
		Tags = {
			{ Key = "Move", Label = "CAR AND AEROPLANE", Color = "Red", Detail = "A toy car goes through them there and back and bumps them aside, and up to 6 at once get to fly. Bosses are only poked" },
			{ Key = "Blast", Label = "DINOSAUR", Color = "Green", Detail = "Five jumps from crowd to crowd, 11 studs round each. RAWR" },
			{ Key = "Area", Label = "TOWER", Color = "Yellow", Detail = "Three blocks on top of each other, on top of them. Then it flicks the tower over, thumps the ground for joy, and everybody in reach feels it" },
		},
		-- its own numbers
		Peek = 1,              -- seconds until its face is up and it begins
		Lead = 0.4,            -- seconds the hand needs to bring a toy
		CarLong = 46, CarWide = 12, CarPass = 0.75, -- studs it drives, studs wide; seconds there, and as many back
		Bumps = 6, Bump = 6,   -- how many it bumps aside at a time, how many studs
		Jumps = 5, Jump = 0.5, JumpRadius = 11, JumpFar = 28, -- the dinosaur: jumps, seconds each, studs round it, studs from one to the next at most
		Fly = 6, FlyRadius = 9, FlySize = 4.5, FlyTime = 1.85, -- the aeroplane: how many, picked up from how far round, how big they may be, seconds
		FlyShare = 0.3, FlyBlast = 8, -- (this much of it while they fly, the rest where they come down)
		Pokes = 3, Poke = 0.5, PokeRadius = 9, -- when nobody can be lifted
		Block = 0.5, BlockRadius = 13, Off = 13, -- the tower: seconds a block, studs round it, studs it stands off the castle
		Flick = 0.5, Topple = 0.45, Falls = { 9, 20, 31 }, -- seconds until the flick, seconds they fall, how far out each block lands
		Boom = 0.55,           -- seconds later it thumps the ground
		TowerShare = 0.35, FallShare = 0.4, -- of what the tower spends; the rest is the thump
		Stay = 3,              -- seconds without anybody until it goes
		-- you play its hand: it is past bedtime, so play while nobody looks. Hold: the toy goes where you point, through all of them. Footsteps: let go
		-- before the door opens, as late as you dare. When they have gone again the whole toy box is tipped out where your hand lies
		Pilot = {
			Pointer = "Point", Keys = { Move = "STEER", Button = "PLAY", Hold = true }, Let = "LET GO!", Hush = "SHHH...",
			Crowd = 1.07, Ghost = 0.85, Seat = { X = 3.4, Y = 0, Z = 1.6 }, Word = { X = 0.5, Y = 0.4 },
			Toys = { "Car", "Dino", "Plane" }, -- one after the other
			Speed = 74, Soft = 6, Near = 17, -- studs a second the toy goes after your hand; studs it stays away from its own castle
			Beat = 0.3, Again = 0.8,     -- seconds between two times it looks whom it ran over; until the same one counts again
			Wide = { Car = 12, Dino = 15, Plane = 17 }, -- studs wide it goes through them
			Hop = 3, Hops = { 3, 0.35 }, -- of those so many a beat hop aside (from their Grit): studs, seconds
			Play = { 3.2, 4.8 },         -- seconds (from your first press) until the door opens
			Steps = 3, Step = 0.45,      -- footsteps before it does, seconds from one to the next
			Late = 0.45, Grace = 0.12,   -- let go so many seconds before it: just in time; seconds your line may take
			Look = 1, Tip = 0.7, Rain = 0.08, -- seconds they look; until the first toy lands; from one to the next
			Rains = { 3, 4, 6 },         -- how many fall: caught the time before, let go early, just in time
			BoxRadius = 17,
			Save = 0.35, Most = 5,       -- so much of all you play is put aside for the box, at most so many seconds
			Full = 9, Good = 0.8,        -- so many at once are as good as anybody could ask for; so much of the best place is as good as all of it
			Score = { Beat = 0.09, Time = 0.34, Early = 0.2, Caught = 0.14, Box = 0.24 },
			Days = 3,                    -- so many times just in time in a row: the best day ever
			Glide = { 70, 84 },
			-- Look = how far down it looks (degrees): its face, the door and the lane are all in the picture
			-- the camera: so many studs over the ground, looking so many degrees down; the nearest your toy comes lies Under degrees below the middle of the picture
			Camera = { Up = 46, Look = 27, Under = 17, Loose = 24, Turn = 1.8, Low = -89, High = 89, Fov = 68, Small = { Look = 30, Under = 5.5, Fov = 76 } },
		},
	},
}
