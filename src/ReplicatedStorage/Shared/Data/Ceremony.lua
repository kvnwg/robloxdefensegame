-- Ceremony: world clear ceremony at wave 100 (ClearCeremonyController) and the lobby portal unlock
-- animation (LobbyPortals). Client-only visuals.
local Ceremony = {}

Ceremony.Clear = {
	Enabled = true,
	Seconds = 9,              -- whole ceremony; then the normal WORLD CLEARED screen shows
	OrbitRadius = 70,         -- camera orbit around the map centre (studs)
	OrbitHeight = 34,
	OrbitDegrees = 220,       -- how far the camera turns during the ceremony
	SlowScale = 0.35,         -- slow-motion feel: enemy/fx clock rate at the start (eases back to 1)
	SlowSeconds = 3,
	FireworkCount = 18,       -- rockets over the map centre
	FireworkSpread = 60,      -- studs around the map centre
	FireworkHeight = { 45, 85 },
	FireworkColors = {
		Color3.fromRGB(255, 80, 80), Color3.fromRGB(255, 214, 90), Color3.fromRGB(90, 255, 120),
		Color3.fromRGB(80, 200, 255), Color3.fromRGB(200, 110, 255), Color3.fromRGB(255, 140, 220),
	},
	CardDelay = 1.6,          -- title card slams in after this
	CashWait = 2.5,           -- wait this long for the server's Coins total before showing the card anyway
}

Ceremony.PortalUnlock = {
	Delay = 1.2,              -- after the lobby loads
	ShakeSeconds = 1.2,       -- seal trembles
	BreakSeconds = 0.8,       -- seal shards fly off and fade
	BurstColor = Color3.fromRGB(255, 230, 120),
	Stagger = 1.5,            -- between portals if several unlocked at once
}

return Ceremony
