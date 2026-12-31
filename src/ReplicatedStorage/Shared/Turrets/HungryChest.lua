-- The Hungry Chest: looks like a treasure chest. It spits gold onto the lane; monsters near it can't resist. Then jaws as wide as the
-- lane come up out of the ground round them and snap shut, and the chest on your wall munches. The dead leave bones and some gold, the
-- others are spat out chewed.
-- Act: Services.Acts.HungryChest.
return {
	Id = "HungryChest", Name = "Hungry Chest", Category = "Turret", Chance = 80e6, World = nil,
	Description = "Free gold! No questions asked. No answers given. Slight smell of goblin.",
	Color = Color3.fromRGB(255, 200, 61),
	Mounts = { "Ground", "Roof", "Wall" },
	Act = {
		Label = "Free gold", Blurb = "Lures monsters with gold, then swallows them; those that die leave extra Coins",
		Every = 2.4, Range = 54, Full = 22, Bank = 8, Lob = true,
		Tags = {
			{ Key = "Lure", Label = "CAN'T RESIST", Color = "Gold", Detail = "Its gold draws every monster within 17 studs; not flyers, ghosts and bosses" },
			{ Key = "Eat", Label = "CHOMPS", Color = "Orange", Detail = "Bites everything within 9 studs of the gold and swallows up to 7. What lives through it is spat out again" },
			{ Key = "Coins", Label = "EXTRA COINS", Color = "Yellow", Detail = "Monsters that die in it leave extra gold: at most a tenth of a wave's Coins" },
		},
		-- its own numbers
		Toss = 0.5,           -- seconds the gold flies
		Wait = 0.8,           -- seconds it lies there before the jaws come
		Lure = 17,            -- studs round it that monsters come from
		Bite = 9,             -- studs round it the jaws hit
		Swallow = 7,          -- monsters at once
		Gulp = 2.6,           -- the biggest that fits (its radius); others only get bitten
		Chew = 1.3,           -- seconds from the snap until they are back on the lane
		Snap = 0.45,          -- share of its damage in the snap; the rest is chewing
		Gold = 1,             -- extra Coins for each that dies in it (1 = what it was worth anyway)
	},
}
