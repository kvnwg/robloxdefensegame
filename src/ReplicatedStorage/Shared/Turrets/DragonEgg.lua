-- The Dragon Egg: a red hot egg on a heap of gold. For five waves it spits sparks; then something looks out, and from there on
-- it only gets bigger: every ten waves, until at fifty it takes off and circles your castle. It stays what it is wherever you put it.
-- Act: Services.Acts.DragonEgg.
return {
	Id = "DragonEgg", Name = "Dragon Egg", Category = "Turret", Chance = 2e15, World = nil,
	Description = "Keep it warm. Keep it safe. In five waves it hatches, in fifty it circles your castle. If it breaks, it's gone.",
	Color = Color3.fromRGB(226, 60, 44),
	Mounts = { "Ground", "Roof", "Wall" },
	Act = {
		Label = "Dragon Egg", Blurb = "Spits sparks, hatches after 5 waves and grows every 10. At 50 it flies",
		Every = 2.5, Range = 78, Full = 34, Bank = 14, Grow = true, Keep = true, Lob = true,
		Tags = {
			{ Key = "Grow", Label = "GROWS UP", Color = "Gold", Detail = "Hatches after 5 waves, grows every 10 and takes off at 50: from 0.8x its damage to 1.25x. Moved, picked up or saved, it stays as big as it is" },
			{ Key = "Breath", Label = "DRAGON FIRE", Color = "Orange", Detail = "Sweeps its fire over the crowd, and the ground burns on for a moment. The bigger it is, the wider the fire" },
			{ Key = "Egg", Label = "ONLY ONE EGG", Color = "Purple", Detail = "If it breaks, it's gone, and so is your dragon" },
		},
		-- its own numbers
		-- what it is after so many waves: Size (of the drawn dragon, 1 = as built), Long and Wide = studs its fire sweeps over
		Forms = {
			{ At = 5, Size = 0.62, Long = 30, Wide = 10 },
			{ At = 15, Size = 0.8, Long = 36, Wide = 12 },
			{ At = 25, Size = 1, Long = 42, Wide = 14 },
			{ At = 35, Size = 1.2, Long = 46, Wide = 16 },
			{ At = 45, Size = 1.4, Long = 50, Wide = 18 },
			{ At = 50, Size = 1.75, Long = 60, Wide = 20, Flies = true },
		},
		Grown = 50,            -- waves till it is as strong as it gets
		Sparks = 11,           -- the egg: so many a spit
		Spit = 1.5,            -- ...over so many seconds
		Fly = 0.95,            -- seconds a spark is in the air
		Around = 20,           -- studs round the thickest crowd they come down in
		Splash = 7,            -- studs hit where one lands
		Lead = 0.55,           -- it takes a breath
		Sweep = 1.15,          -- seconds the fire sweeps
		Bites = 8,             -- so many hits along the way
		Burn = 0.25,           -- share of its damage in the burning ground
		Burns = 3, BurnEvery = 0.45, -- it burns so many times, so often
	},
}
