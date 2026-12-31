-- Spring Glove: a giant boxing glove on a spring. It bobs in its little ring, picks somebody and punches them off their feet,
-- into whoever stands behind. Bosses and tanks take the punch where they stand. Act: Services.Acts.SpringGlove.
return {
	Id = "SpringGlove", Name = "Spring Glove", Category = "Turret", Chance = 4, World = nil,
	Description = "Punches one monster into the ones behind it.",
	Color = Color3.fromRGB(217, 59, 47),
	Mounts = { "Ground", "Roof", "Wall" },
	Act = {
		Label = "Punch", Blurb = "One big punch: it sends a monster flying into the others",
		Every = 1.4, Range = 34, Full = 3,
		Tags = {
			{ Key = "Punch", Label = "PUNCH", Color = "Orange", Detail = "One monster takes the punch, those it is thrown into take the rest" },
			{ Key = "Move", Label = "KNOCKS BACK", Color = "Blue", Detail = "The monster it hits is thrown back" },
		},
		-- its own numbers
		Windup = 0.28,  -- seconds the glove pulls back first
		Speed = 110,    -- studs a second it shoots out
		Fist = 0.6,     -- the share of a punch the monster it hits takes; the rest goes to those it lands among
		Wide = 1.6,     -- the glove, studs from its middle
		Grab = 5,       -- manned: it takes whoever is this near to where the gunner points
		Throw = 11,     -- studs the monster flies back (paid from its Grit)
		Arc = 2.6,      -- how high
		Air = 0.4,      -- seconds in the air
		Crash = 4,      -- studs round where it lands
	},
}
