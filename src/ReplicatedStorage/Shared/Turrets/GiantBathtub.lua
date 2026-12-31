-- Giant Bathtub: runs over with soap bubbles that pop on monsters, and every few seconds it tips over: a wave of water as wide as
-- the lane rolls out with a giant rubber duck on it, washes them back and leaves them soaked. Act: Services.Acts.GiantBathtub.
return {
	Id = "GiantBathtub", Name = "Giant Bathtub", Category = "Turret", Chance = 5e10, World = nil,
	Description = "Tips over and floods the lane, giant rubber duck and all. Monsters are washed back, clean and soaked.",
	Color = Color3.fromRGB(120, 200, 235),
	Mounts = { "Ground", "Roof", "Wall" },
	Act = {
		Label = "Flood", Blurb = "Tips a wave of water down the lane: it washes monsters back and soaks them. The duck comes along",
		Every = 1, Range = 54, Full = 24, Bank = 10, Lob = true,
		Tags = {
			{ Key = "Move", Label = "WASHES BACK", Color = "Blue", Detail = "Its wave carries monsters along (bosses and heavy ones stay standing)" },
			{ Key = "Soak", Label = "SOAKS", Color = "Cyan", Detail = "Soaked monsters can't burn, and lightning hits them twice as hard" },
		},
		-- its own numbers
		FloodEvery = 6.5,      -- seconds from one wave to the next
		Tip = 0.75,            -- seconds the tub tips before the water is down (more from high up: Drop studs a second)
		Drop = 45,
		FloodShare = 0.68,     -- of its DPS is for the wave, and the bubbles spend BubbleShare (the purse sees to the sum)
		BubbleShare = 0.55,
		Long = 52,             -- studs the wave rolls out
		Speed = 27,            -- studs a second as it starts; it slows down to half of that
		Wide = { 11, 25 },     -- studs from side to side, at the tub and at the end
		Deep = 5,              -- studs from its front to its back
		Push = 13,             -- studs it carries a monster along
		Soak = 8,              -- seconds they stay soaked
		Duck = { Hops = 2, Far = 7, Seconds = 0.55, Radius = 6, Share = 0.16 }, -- where the wave ends the duck hops on, and squashes (Share: of the wave, each hop)
		Bubbles = { Count = 3, Fly = 1, Radius = 3.6 }, -- each second; seconds they float; studs they pop
	},
}
