-- Human Cannonball: a stunt cannon with a dummy in it. Climb in (E) and you are the shot: you fly to where you aim, land with a slam and
-- have the gold there at your feet. Nobody in it: it fires its dummy, who has done this before.
-- Act: Services.Acts.HumanCannonball; the flight and the safe landing: t:Ride (Services.HumanShot, Data.Manning Ride).
return {
	Id = "HumanCannonball", Name = "Human Cannonball", Category = "Turret", Chance = 700e3, World = nil,
	Description = "Climb in and be the shot. Too scared? The dummy goes. The dummy always goes.",
	Color = Color3.fromRGB(58, 104, 214),
	Mounts = { "Ground", "Roof", "Wall" },
	Act = {
		Label = "You are the shot", Blurb = "Press E: you fly, land with a slam and pick up the gold. Empty, it fires a dummy",
		Every = 2.4, Range = 66, Full = 10, Bank = 6, Lob = true,
		Tags = {
			{ Key = "Ride", Label = "YOU'RE THE SHOT", Color = "Gold", Detail = "Climb in with E and fire yourself. You land on your feet, nobody can hurt you on the way, and the gold there is yours" },
			{ Key = "Blast", Label = "SLAM", Color = "Orange", Detail = "Whoever lands hits everybody round them. The dummy bounces on and hits once more" },
		},
		-- its own numbers
		Fly = 1.1,            -- seconds in the air
		High = 15,            -- studs over the straight line at the top
		Slam = 9,             -- studs hit where the dummy comes down...
		You = 12,             -- ...and where you do
		First = 0.7,          -- of the dummy's damage; the rest where it bounces to
		Bounce = 11, Hop = 0.5, Bump = 7, -- studs further on, seconds later, studs hit there
		-- for the one who climbs in (Services.ManningService, Controllers.ManningController): the middle of the body, studs from the foot at
		-- size 1, how many degrees it leans forward with the barrel, the size of the landing ring, the words on the screen
		Rider = { Y = 4.75, Z = -2.15, Tilt = 50, Ring = 12, Title = "HUMAN CANNONBALL", Prompt = "Climb in" },
	},
}
