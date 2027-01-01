-- Instant Replay: an old film projector with two reels for eyes that films everything your castle does. Clap! And it happens again: every
-- paw, every boulder and every star of the last seconds, all at once, in light, on the same spots. In between it shows the monsters
-- themselves from a moment ago, and they run into their own backs.
-- Act: Services.Acts.InstantReplay (Services.TurretFilm keeps where the others hit; TurretFx.Replay films it on the client).
return {
	Id = "InstantReplay", Name = "Instant Replay", Category = "Turret", Chance = 2e23, World = nil,
	Description = "That was great. Let's see it again.",
	Color = Color3.fromRGB(255, 214, 128),
	Mounts = { "Ground", "Roof", "Wall" },
	Act = {
		Label = "Instant Replay", Blurb = "Films your castle and plays the last seconds again as light, with its own DPS. In between monsters are run over by themselves",
		Every = 2.5, Range = 125, Full = 30, Bank = 14, Lob = true,
		Films = true,                 -- (nothing it does is ever filmed)
		Tags = {
			{ Key = "Replay", Label = "INSTANT REPLAY", Color = "Gold", Detail = "Everything your other turrets did in the last seconds happens again as light, on the same spots, with its own DPS. More turrets, more to see" },
			{ Key = "Echo", Label = "OLD FOOTAGE", Color = "Blue", Detail = "Shows up to 10 monsters as they were a moment ago. They run after themselves and crash" },
		},
		-- the replay: every Cycle-th act, when there is something on the film
		Cycle = 3, Least = 0.6,       -- (seconds of DPS that must be on it)
		Window = 2.4, Clap = 0.5, Plays = 1.8, -- it goes so many seconds back; till the clapperboard shuts; it plays that long
		EveryReplay = 3.4,            -- seconds that act takes
		Pieces = 12, Spot = 8,        -- the film is cut in so many pieces; studs round a spot where something hit
		Round = 24,                   -- studs round the middle of it that feel the flash at the end
		Near = 24,                    -- (a gunner: it is only played when it was within so many studs of where they aim)
		-- the old footage
		Crowd = 17, Echoes = 10,      -- studs round the middle of a crowd, and how many of them it shows
		Few = 4,                      -- at least so many run (into a boss that is alone, too)
		Lead = 0.75, Next = 0.09,     -- seconds till the first one crashes, and until the next
		Crash = 8,                    -- studs round it that feel it
		-- Piloting (docs/design-review/piloting/PLAN.md): you are behind the camera. Hold: it films; whoever stays in the picture for a moment is on film. Let go: cut,
		-- and they are run over by themselves. Three good takes and it is a wrap: THE END falls out of the sky, letter by letter
		Pilot = {
			Pointer = "Point", Keys = { Move = "PAN", Button = "FILM", Hold = true }, Cut = "CUT!",
			Crowd = 1.23, Ghost = 0.8, Seat = { X = 3.2, Y = 0, Z = 2.4 }, Word = { X = 0.5, Y = 0.25 },
			Frame = 12, Speed = 110, Soft = 7, Near = 8, -- studs: the picture, its middle out; how fast it pans, over how many studs it slows down; no nearer to its foot
			Roll = 2.4, Least = 0.4, Clap = 0.15,        -- seconds of film on a reel; a take is never shorter; seconds to the next reel
			Still = 0.3,  Tick = 0.05,                   -- seconds somebody has to be in the picture to be on film; how often it looks
			Good = 0.62, Best = 0.95, Full = 30, Spots = 3, -- a good take, and as good as it gets: so much of what Spots pictures would show; who counts at most
			Lead = 0.55, Next = 0.045, Echoes = 10, Rest = 0.3, -- seconds till the first one runs into itself, and the next; how many of them; the share everybody on film gets
			Takes = 3, Save = 0.4, Most = 6,             -- good takes to a wrap; the share of a take that is kept for it (seconds of its DPS at most)
			-- THE END: seconds after the last cut, seconds the letters fall, from one to the next; studs from one to the next, studs round each of END that feel it;
			-- seconds later THE lands on top, and how far that is felt
			The = { Wait = 0.75, Fall = 0.5, Next = 0.08, Wide = 11, Radius = 9, Top = 0.42, Round = 21, Share = 0.55 },
			Score = { Take = 0.3, Poor = 0.18 },
			Glide = { 78, 90 },
			-- (a camera crane: behind and over the middle of the picture, which lies so many degrees over the middle of the screen; Zoom: closer while it films)
			Camera = { Back = 31, Up = 35, Raise = 4, Loose = 10, Turn = 1.6, Low = -89, High = 89, Fov = 58, Zoom = 6, Small = { Raise = 9, Fov = 62 },
				The = { Back = 46, Up = 50, Look = 17 } }, -- (for THE END it goes back and up, over the turret's head; the middle of the picture is so many studs over the ground then)

		},
	},
}
