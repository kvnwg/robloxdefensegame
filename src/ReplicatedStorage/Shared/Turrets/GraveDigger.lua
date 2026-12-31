-- Grave Digger: swings his giant shovel at whoever comes near his graveyard and flings earth and gravestones at the others. Every
-- tenth monster that dies near him gets up again as bones and fights for you until the wave ends. Act: Services.Acts.GraveDigger.
return {
	Id = "GraveDigger", Name = "Grave Digger", Category = "Turret", Chance = 7e11, World = nil,
	Description = "Swings his shovel at what comes near. Every tenth monster killed near him gets up again and fights for you.",
	Color = Color3.fromRGB(126, 214, 150),
	Mounts = { "Ground", "Roof", "Wall" },
	Act = {
		Label = "Digs Them Up", Blurb = "Shovel and gravestones. Every tenth monster killed near him gets up and fights for you",
		Every = 1.3, Range = 54, Full = 15, Bank = 5, Lob = true,
		Tags = {
			{ Key = "Helpers", Label = "RAISES 1 IN 10", Color = "Green", Detail = "Every tenth monster killed near him gets up again and fights for you until the wave ends (at most 8)" },
			{ Key = "Blast", Label = "SHOVEL", Color = "Orange", Detail = "A swing through everyone near him, or a gravestone on the heads of those further off" },
		},
		-- its own numbers
		Swing = 19, SwingHigh = 13, -- studs his shovel sweeps, and how far down from where he stands
		Arc = 80,             -- degrees to each side
		Windup = 0.4,         -- seconds before the shovel is there
		FlySpeed = 58, FlyMin = 0.5, -- a gravestone through the air
		Blast = 6.5,          -- studs round where it lands
		Pack = 8,
		-- the dead
		Every10 = 10,         -- every so-many-th
		Near = 50,            -- studs from him, whoever killed it
		Dead = { Most = 8, Rise = 1.2, Speed = 15, Reach = 1.4, Hit = 0.5, Share = 0.075, Life = 200 }, -- (Rise: seconds it climbs out; Share: of his DPS, each)
	},
}
