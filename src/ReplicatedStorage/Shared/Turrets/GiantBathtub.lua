-- Giant Bathtub: runs over with soap bubbles that pop on monsters, and every few seconds it tips over: a wave of water as wide as
-- the lane rolls out with a giant rubber duck on it, washes them back and leaves them soaked. Act: Services.Acts.GiantBathtub.
return {
	Id = "GiantBathtub", Name = "Giant Bathtub", Category = "Turret", Chance = 5e10, World = nil,
	Description = "Tips over and floods the lane, giant rubber duck and all. Monsters are washed back, clean and soaked.",
	Color = Color3.fromRGB(120, 200, 235),
	Mounts = { "Ground", "Roof", "Wall" },
	Act = {
		Label = "Flood", Blurb = "Tips a wave of water down the lane: it washes monsters back and soaks them. The duck comes along",
		Every = 1, Range = 54, Full = 24, Bank = 14, Lob = true,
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
		-- piloted (Data.Piloting): tip it over and ride the wave yourself, as the duck. Slide along the crest, hop onto their heads, and at the end a
		-- cannonball
		Pilot = {
			Pointer = "Yaw", Keys = { Move = "STEER", Button = "FLOOD" }, Hop = "HOP", -- (Hop: what the button does on the wave)
			Crowd = 0.96,            -- it is paid for hitting many at most so much (Data.Piloting; bench -pAll)
			Seat = { X = -5.2, Y = 0, Z = 1.6 },
			Word = { X = 0.7, Y = 0.5 },
			Tip = 0.5,            -- seconds until the water is over the rim (and down: Drop)
			Steer = 26, Slide = 3.4, -- degrees you look to the side to be at the end of the crest; how quickly the duck slides (half crests a second)
			Air = 0.44, Ahead = 5, Radius = 6.5, -- a hop: seconds, studs in front of the wave it lands, studs it squashes
			Plop = 0.45,          -- seconds the duck lies in the water when it came down on nobody
			Hops = 4, HopShare = 0.5, -- of a wave is for the hops, so many of them
			Dive = { Seconds = 0.62, High = 11, Reach = 13, Far = 34, Radius = 9 }, -- the cannonball where the wave ends: onto the thickest spot in reach (nobody
				-- there: as far as Far), with what is left
			Home = 0.4,           -- seconds until it is back in the tub
			Fits = 0.85, Poor = 0.35, -- of those the best place on the crest would have squashed: as good as the best; the worst there is
			Score = { Hop = 0.22, Ride = 0.3 },
			Camera = { Back = 9, Up = 9.5, Side = 3, Ahead = 26, Fov = 66,
				-- on the wave: studs behind and over the duck, studs past it it looks; how much of a hop it goes along with
				Ride = { Back = 18, Up = 20, Look = 5.5, Rise = 0.5, Fov = 66, Follow = 9 } },
		},
	},
}
