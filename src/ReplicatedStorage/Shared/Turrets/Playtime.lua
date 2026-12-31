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
	},
}
