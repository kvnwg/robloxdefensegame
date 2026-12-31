-- Rock Goat: butts boulders off the wall. They land in the crowd, bounce and roll on; the higher the goat stands, the harder
-- they hit and the further they roll. Act: Services.Acts.RockGoat.
return {
	Id = "RockGoat", Name = "Rock Goat", Category = "Turret", Chance = 3, World = nil,
	Description = "A goat on a rock. It headbutts boulders at monsters, and it hits harder from high up.",
	Color = Color3.fromRGB(214, 206, 190),
	Mounts = { "Ground", "Roof", "Wall" },
	Act = {
		Label = "Boulders", Blurb = "Butts boulders into the crowd: they bounce and roll on. Higher = harder",
		Every = 1.6, Range = 46, Full = 3, Lob = true, Height = true,
		Tags = {
			{ Key = "Roll", Label = "ROLLS ON", Color = "Orange", Detail = "Its boulders land, bounce and roll through a few more monsters" },
			{ Key = "Height", Label = "HIGH = HARD", Color = "Blue", Detail = "Up to 1.5x as strong from 24 studs up as from the ground" },
		},
		-- its own numbers
		Windup = 0.35,        -- seconds it lowers its head before a boulder flies
		FlySpeed = 55,        -- studs a second through the air (at least FlyMin seconds)
		FlyMin = 0.35,
		Radius = 1.4,         -- the boulder
		Blast = 3.5,          -- studs around where it lands
		Roll = 14, RollHigh = 14, -- studs it rolls on, and more from 24 studs up
		RollSpeed = 26,       -- studs a second as it starts to roll; it slows down to a stop
		Bounces = 2,          -- off walls
		Keep = 0.5,           -- every monster it hits takes this share of what the boulder still has
	},
}
