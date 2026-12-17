-- Haptics: vibration on phones and gamepads (HapticEffect), played by Controllers.HapticController.
-- Off when the LocalPlayer attribute "VibrationOn" is false (Settings > Vibration, saved on the server).
--   Effects[name] = {
--     Type = a HapticEffectType name ("UIClick", "UIHover", "UINotification", "GameplayCollision",
--            "GameplayExplosion") or "Custom" with Keys = { { ms, 0..1 }, ... } (linear waveform),
--     Gap  = min seconds between two plays (default 0.03),
--   }
local Haptics = {}

Haptics.Enabled = true

Haptics.Effects = {
	UIClick = { Type = "UIClick", Gap = 0.05 },
	Notify = { Type = "UINotification", Gap = 0.3 },
	-- placing a turret / structure (PlaceAssemblyController)
	PlaceTick = { Type = "Custom", Keys = { { 0, 0.35 }, { 22, 0.12 }, { 40, 0 } }, Gap = 0.06 },
	RollTick = { Type = "Custom", Keys = { { 0, 0.22 }, { 18, 0.06 }, { 30, 0 } }, Gap = 0.035 }, -- each item the roll ticker flicks past
	PlaceLock = { Type = "Custom", Keys = { { 0, 1 }, { 45, 0.85 }, { 110, 0.35 }, { 200, 0 } }, Gap = 0.1 },
	PlaceLockSmall = { Type = "Custom", Keys = { { 0, 0.6 }, { 40, 0.4 }, { 120, 0 } }, Gap = 0.08 },
	BigPull = { Type = "GameplayExplosion", Gap = 0.5 },
	Hit = { Type = "GameplayCollision", Gap = 0.25 },
	-- feel pass F5: one effect per kind of moment
	Light = { Type = "Custom", Keys = { { 0, 0.3 }, { 25, 0 } }, Gap = 0.05 }, -- small confirmations (sell, pick up, countdown tick)
	Error = { Type = "Custom", Keys = { { 0, 0.55 }, { 40, 0.08 }, { 70, 0.55 }, { 110, 0 } }, Gap = 0.3 }, -- two short buzzes: refused
	Reward = { Type = "Custom", Keys = { { 0, 0.2 }, { 90, 0.7 }, { 160, 0.35 }, { 240, 0 } }, Gap = 0.25 }, -- a swell: bought, claimed, won
	Lucky = { Type = "Custom", Keys = { { 0, 0.45 }, { 30, 0.08 }, { 60, 0.5 }, { 95, 0 } }, Gap = 0.1 }, -- a Luck multiplier lands
	Burst = { Type = "Custom", Keys = { { 0, 0.9 }, { 60, 0.5 }, { 180, 0 } }, Gap = 0.3 }, -- a rare pull bursts open
	Heartbeat = { Type = "Custom", Keys = { { 0, 0.8 }, { 35, 0.25 }, { 80, 0 } }, Gap = 0.1 }, -- each heartbeat of a rare-pull build-up
	Wave = { Type = "Custom", Keys = { { 0, 0.35 }, { 160, 0.6 }, { 320, 0 } }, Gap = 1 }, -- wave start horn
	BossWave = { Type = "Custom", Keys = { { 0, 0.7 }, { 220, 0.95 }, { 480, 0 } }, Gap = 1 }, -- boss wave horn
	Hurt = { Type = "GameplayCollision", Gap = 0.5 }, -- you take damage (at most twice a second in a horde)
	-- rare-pull cutscenes (Controllers.PullCutscene)
	Jam = { Type = "Custom", Keys = { { 0, 1 }, { 30, 0.7 }, { 140, 0 } }, Gap = 0.3 },    -- the ticker jams: one heavy thump
	Knock = { Type = "Custom", Keys = { { 0, 1 }, { 25, 0 } }, Gap = 0.08 },                -- the orb cracks: two sharp knocks
	BeatStrong = { Type = "Custom", Keys = { { 0, 1 }, { 45, 0.5 }, { 120, 0 } }, Gap = 0.1 }, -- late ritual heartbeats
	Wind = { Type = "Custom", Keys = { { 0, 0.12 }, { 300, 0.35 }, { 900, 0 } }, Gap = 2 }, -- a wind gust pushes you
	Run = { Type = "Custom", Keys = { { 0, 0.3 }, { 20, 0.05 }, { 45, 0.3 }, { 65, 0 } }, Gap = 0.6 }, -- phones: the stick at its edge starts a run (SprintController)
}

-- Sounds that vibrate: AudioController.Play(name) also plays Effects[BySound[name]], even with SFX muted.
-- (Placing, the roll ticker and the PLAY menu's refusals call HapticController themselves.)
Haptics.BySound = {
	UIClick = "UIClick", PhotoShutter = "UIClick", -- every button press
	Error = "Error",
	Sell = "Light", Pickup = "Light", CountTick = "Light", SpinTick = "RollTick",
	PowerUp = "Reward", SpinWin = "Reward", Upgrade = "Reward", BuyDie = "Reward", LevelUp = "Reward",
	AugmentPick = "Reward", Revive = "Reward", LuckJackpot = "Reward",
	Checkpoint = "Notify", AugmentOffer = "Notify",
	LuckLand = "Lucky",
	RevealBurst = "Burst", RevealBurstBig = "BigPull", Heartbeat = "Heartbeat",
	Rebirth = "BigPull", Cleared = "BigPull", GameOver = "BigPull", BossStinger = "BigPull",
	PlayerHurt = "Hurt", Break = "Hit",
	WaveHorn = "Wave", BossWaveHorn = "BossWave",
	Gust = "Wind",
	-- (the rare-pull cutscenes play their haptics themselves, from RollPresentation.Surge / Cataclysm)
}

return Haptics
