-- Human Cannonball: a stunt cannon with a dummy in it. Climb in (E) and you are the shot: you fly to where you aim, land with a slam and
-- have the gold there at your feet; a bungee pulls you back in. Nobody in it: it fires its dummy, who has done this before.
-- Act: Services.Acts.HumanCannonball; the flight and the safe landing: t:Trip (Services.HumanShot, Data.Manning Ride).
return {
	Id = "HumanCannonball", Name = "Human Cannonball", Category = "Turret", Chance = 700e3, World = nil,
	Description = "Climb in and be the shot. Too scared? The dummy goes. The dummy always goes.",
	Color = Color3.fromRGB(58, 104, 214),
	Mounts = { "Ground", "Roof", "Wall" },
	Act = {
		Label = "You are the shot", Blurb = "Press E: you fly, land with a slam and pick up the gold. Empty, it fires a dummy",
		Every = 2.4, Range = 66, Full = 10, Bank = 6, Lob = true,
		Tags = {
			{ Key = "Ride", Label = "YOU'RE THE SHOT", Color = "Gold", Detail = "Climb in with E and fire yourself: steer, turn over, slam. A bungee has you back in it, nobody can hurt you on the way, and the gold there is yours" },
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
		-- its pilot (docs/design-review/piloting/PLAN.md): you are the shot. Click: BOOM. You still steer in the air, and every click there is a
		-- somersault: the more the better, but one you don't finish ends on your belly. A bungee on your belt has you back in the barrel. It is
		-- your own body: how it stays safe is in docs/design-review/piloting/NOTE.md.
		Pilot = {
			Pointer = "Point", Keys = { Move = "AIM", Button = "FIRE ME" }, Seat = { X = 0, Y = 2, Z = -2.15 },
			Crowd = 1.21, Word = { X = 0.73, Y = 0.4 },
			Air = { 1.15, 1.6 },  -- seconds in the air: right in front of it, and at the end of its reach
			High = { 13, 19 },    -- studs over the straight line at the top
			Speed = 34,           -- studs a second you can steer the landing...
			Lock = 0.2,           -- ...but not in the last seconds
			Flip = 0.32,          -- seconds a somersault takes
			Stay = 0.3, Flat = 0.62, -- seconds on the ground: on your feet, and on your belly
			Back = 0.62, Hop = 7, -- seconds on the rope, and studs high
			Load = 0.12,          -- seconds in the barrel before it can fire again...
			Early = 0.3,          -- ...and a click so many seconds too soon is kept until then
			Toss = { 2, 1.5, 1.1, 0.45 }, -- a landing on your feet makes them jump: studs aside, studs high, so much higher for every somersault, seconds
			Score = { Weight = 0.5, Aim = 0.45, Belly = 0.3 }, -- how much a landing counts; how much of that is where; how much of that is left on your belly
			Glide = { 26, 40 },   -- studs the pointer goes for a radian of your hand: across, and away from you
			Camera = { Back = 10, Up = 12, Side = -6.5, Low = -89, High = 89, Fov = 58, Turn = 1.4, Loose = 12, See = 0.85,
				Away = 21, Over = 9, With = 0.9, See2 = 0.66, Small = { Away = 25, See2 = 0.5 } }, -- in the air: so far behind and over you, so much of the way out there with you, looking so far up from the ring to you (See2)
		},
	},
}
