-- Hot Potato: a baked potato in a foil jacket, with oven mitts, throws a ticking red-hot little one at the monsters. Whoever has it wants
-- to be rid of it and throws it to the next one, and with every throw the bang gets bigger. Act: Services.Acts.HotPotato.
return {
	Id = "HotPotato", Name = "Hot Potato", Category = "Turret", Chance = 90e3, World = nil,
	Description = "Nobody wants to be holding it when the ticking stops. Every throw makes it worse.",
	Color = Color3.fromRGB(240, 110, 48),
	Mounts = { "Ground", "Roof", "Wall" },
	Act = {
		Label = "Ticking potato", Blurb = "Monsters throw it to each other; every throw makes the bang bigger",
		Every = 1.8, Range = 54, Full = 9, Bank = 7, Lob = true,
		Tags = {
			{ Key = "Pass", Label = "PASSED ON", Color = "Yellow", Detail = "The monsters throw it on to each other, 5 times, and everybody who catches it burns his fingers" },
			{ Key = "Blast", Label = "GROWING BANG", Color = "Orange", Detail = "Every throw makes the bang stronger and wider. A lone monster has to juggle it by itself" },
		},
		-- its own numbers
		Windup = 0.16,        -- seconds of swinging the mitt
		Fly = 0.55,           -- seconds in the air from the turret
		Keep = 0.2,           -- seconds a monster has it in its hands
		Hand = 0.38,          -- seconds from one to the next
		Throws = 5,
		Reach = 15,           -- studs they throw it at most; first to one that hasn't had it
		Burn = 0.05,          -- of its damage to everybody who catches it
		Bang = 5,             -- studs the bang reaches without a throw...
		Wider = 1.3,          -- ...and with every one so many more
		Weak = 0.4,           -- of its damage without a throw; with all of them, all of it
		-- piloted (Data.Piloting): you say who gets it next, one after the other, before it goes off in somebody's hands
		Pilot = {
			Pointer = "Point", Keys = { Move = "PICK ONE", Button = "THROW" },
			Crowd = 1.17,         -- it is paid for hitting many at most so much (Data.Piloting; bench -pAll)
			Seat = { X = 3.1, Y = 0, Z = 1.3 },
			Word = { X = 0.72, Y = 0.4 }, -- where the words come up
			Windup = 0.08, Fly = 0.42, -- seconds from your press until it leaves the mitt, and to the first of them
			Hand = 0.3,           -- seconds from one to the next
			Hop = 0.07,           -- seconds somebody has it at least
			Fuse = { 1.3, 0.6 },  -- seconds until it goes off in their hands: after the first throw, and before the last
			UhOh = 0.3,           -- ...and in the hands of the last one
			Slack = 0.14,         -- your press may be so much later on its way to the server
			Throws = 8,           -- so many from monster to monster, then it is the last one's
			Reach = 20,           -- studs from one to the next at most
			Again = 9,            -- one who had it already counts as so many studs further away
			Splash = 4.5, Burn = 0.35, -- studs round whoever catches it that are burnt too, and how much of what it earned since the last throw
			Bang = { 4.5, 11 },   -- studs the bang reaches: without a throw and with all of them
			Next = 0.25,          -- seconds until there is a new one
			Early = 0.6,          -- a press counts so long before it can be thrown on
			Good = 11,            -- so many hit by a big bang: as good as it gets
			Score = { Pass = 0.12, Slow = 0.35, Bang = 0.4 }, -- how much a throw and a bang count; Slow = how good the last possible moment is
			Glide = { 26, 40 },   -- studs the pointer goes for a radian of your hand: across, and away from you
			Camera = { Back = 6, Up = 14, Side = -5.5, Low = -89, High = 89, Fov = 55, Turn = 1.4, Loose = 12, See = 0.88 },
		},
	},
}
