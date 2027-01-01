-- Ghost Train: a tunnel with a station clock over it. The horn, rails of light down the whole lane, then a ghost train runs out
-- through everyone on them. Which way it goes is up to you: straight ahead of the tunnel, as you placed and turned it. Between
-- two trains its passengers fly out by themselves. Act: Services.Acts.GhostTrain.
return {
	Id = "GhostTrain", Name = "Ghost Train", Category = "Turret", Chance = 1e13, World = nil,
	Description = "A horn, and a ghost train runs down the whole lane. It leaves the way you turn the tunnel. Its passengers haunt the rest.",
	Color = Color3.fromRGB(96, 214, 200),
	Mounts = { "Ground", "Roof", "Wall" },
	Act = {
		Label = "Ghost Train", Blurb = "A train runs straight out of its tunnel, down the whole lane. Turn the tunnel to choose the way",
		Every = 1.2, Range = 84, Full = 28, Bank = 13, Lob = true,
		Tags = {
			{ Key = "Track", Label = "YOU AIM IT", Color = "Cyan", Detail = "The train leaves straight ahead: turn the tunnel down the lane before you place it" },
			{ Key = "Pierce", Label = "RUNS THEM ALL OVER", Color = "Orange", Detail = "It goes through everyone on the rails, 110 studs far. Walls stop it" },
			{ Key = "Ghosts", Label = "PASSENGERS", Color = "Purple", Detail = "Between two trains ghosts fly out at the monsters, over walls" },
		},
		-- its own numbers
		TrainEvery = 10.5,     -- seconds from one train to the next
		Horn = 1.7,            -- seconds the horn and the rails come before it
		Wait = 4,              -- seconds it waits for more than a straggler on the rails
		Crowd = 4,             -- (that many)
		Long = 110,            -- studs of rails on the ground
		Slope = 0.7,           -- from high up the rails come down this many studs out for each stud of height (at most SlopeMost)
		SlopeMost = 26,
		Speed = 58,            -- studs a second
		Wide = 9,              -- studs of the lane it takes
		TrainShare = 0.6,      -- of its DPS is for the trains
		GhostShare = 0.55,     -- ...and what the passengers spend (the purse sees to the sum)
		Ghosts = 3,            -- at once
		GhostSpeed = 42, GhostMin = 0.55, GhostMost = 1.7, -- studs a second; seconds at least and at most
		GhostRadius = 5.5,     -- studs round one as it goes off
		-- piloted (Data.Piloting): drive it. It lays its track as it goes, on and on; draw loops round them with it. Nothing stops it then, it is a
		-- ghost train
		Pilot = {
			Pointer = "Point", Keys = { Move = "DRIVE ROUND THEM", Button = "FULL STEAM", Hold = true }, -- (the pointer: where the train is)
			Crowd = 1,            -- it is paid for hitting many at most so much (Data.Piloting; bench -pAll)
			Seat = { X = 4.2, Y = 0, Z = 0.8 },
			Speed = 30, Fast = 46, -- studs a second; and with full steam (it turns wider)
			Steam = 60, Brake = 45, -- studs a second it gains and loses in a second
			Tight = 6,            -- studs from the middle of the tightest bend to the track, at Speed
			Bend = 14,            -- studs before the end of its reach it begins to come round
			Lay = 2, Track = 96,  -- studs from point to point of its track, and how much of it stays
			Skip = 22, Close = 2.4, Small = 125, -- a loop: not with the last studs of track; how near it must come to the track; square studs at least
			Wide = 8, Again = 1.4, -- studs it takes along the track, and seconds until it runs over the same one again
			Run = 0.05, Loop = 0.8, -- of what it has saved up: for each it runs over; for all inside a loop together
			Most = 7,             -- seconds it saves up at most
			Dizzy = 3.5,          -- seconds until somebody in a loop counts again for how good it was
			Full = 14, Fits = 0.85, Poor = 0.1, -- so many new ones in one loop are as good as it gets; of the most there are to have in one: as good as it gets; worst
			Wagons = { 3, 8 }, PerWagon = 7, -- so many at first and at most; run over so many for one more
			Size = 0.72,          -- of the train that comes by itself
			Halt = 1.6,           -- seconds after your hand stops it brakes
			Rein = 9,             -- studs you can pull your hand ahead of it
			Score = { Loop = 0.4, Empty = 0.15 },
			Glide = { 24, 30 },   -- studs your hand goes for a radian: across, and away from you
			Camera = { Back = 21, Up = 44, Ahead = -3, Fov = 58, Follow = 6, Low = -89, High = 89 },
		},
	},
}
