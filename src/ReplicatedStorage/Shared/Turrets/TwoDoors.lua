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
	},
}
