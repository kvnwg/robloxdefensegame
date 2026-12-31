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
	},
}
