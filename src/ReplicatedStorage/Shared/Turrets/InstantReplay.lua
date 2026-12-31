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
	},
}
