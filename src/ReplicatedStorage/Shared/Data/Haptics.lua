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
}

return Haptics
