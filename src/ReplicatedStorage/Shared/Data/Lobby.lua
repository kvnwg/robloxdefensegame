-- Lobby: tunables for the premium lobby hub (Luxury pass 2).
-- Layout numbers are shared by the edit-time builder (ServerStorage.MapTools.LobbyBuilder) and the
-- client controllers (LobbyController, LobbyDiceShop, LobbyMuseum, LobbyPortals, LeaderboardController).
-- Angles are in degrees around the plaza centre: 0 = +Z (spawn side), 90 = +X (museum), 180 = -Z
-- (leaderboards), 270 = -X (dice shop).

return {
	Layout = {
		Center = Vector3.new(0, 60, 1700), -- top of the plaza (ground level) at the fountain
		IslandRadius = 180,
		PlazaRadius = 79,
		SpawnRadius = 92,
		PadRadius = 44,
		-- Pad1..Pad6 (PartyService keeps the names); cardinal lines stay clear for walking
		PadAngles = { 330, 30, 300, 60, 240, 120 },
		ShopAngle = 270, ShopRadius = 98,
		MuseumAngle = 90, MuseumRadius = 98,
		BoardRadius = 118,
		PortalRadius = 150,
		PortalAngles = { 30, 60, 120, 150, 210, 240, 300, 330 }, -- world order 1..8
	},

	Interact = {
		CheckInterval = 0.15, -- seconds between proximity checks
		DiceRange = 7,        -- studs from a pedestal
		PortalRange = 22,     -- studs from the portal front
		StandRange = 4.5,     -- studs from a museum stand
	},

	Dice = {
		SpinSpeed = 0.8,     -- radians per second
		BobHeight = 0.35,
		SpinRange = 140,     -- only dice this close to the camera spin
		PreviewEvery = 2.6,  -- seconds between roll-effect previews on the card
		PreviewSoundVolume = 0.5,
	},

	-- The Index hall is a showpiece: the rarest turrets on pedestals; walking in opens the Index menu.
	Museum = {
		-- the hall (MapTools.LobbyPremium.Museum) has a centrepiece and one vitrine per top tier; LobbyMuseum fills them:
		-- the centrepiece shows the rarest ShowcaseCategory item, each vitrine the rarest item of its tier not shown yet
		ShowcaseCategory = "Turret",
		SpinSpeed = 0.35,         -- radians per second
		Bob = 0.25,               -- studs up and down
		AnimateWithin = 160,      -- studs from the hall: farther away the items stop turning
		PaintingLight = 0.45,     -- LightInfluence of the world paintings (0 = glowing screen, 1 = only lit by the picture lights)
		PaintingBrightness = 1.0,
		-- the Index menu opens a few steps inside the door and closes again once you walk back out (origin space)
		OpenZone = { HalfWidth = 28, From = 6, To = 47, Height = 14, LeaveZ = 2 },
		FirstRowZ = 10, RowSpacing = 5.8, StepHeight = 0.5, -- hall floor steps (MapTools.LobbyBuilder only)
	},

	Leaderboards = {
		RefreshSeconds = 60, -- read the top list this often
		WriteSeconds = 60,   -- write changed player values this often
		Top = 10,
		StorePrefix = "LB_",
		StoreVersion = "_v1",
		Boards = {
			{ Id = "HighestWave", Title = "HIGHEST WAVE", Icon = "Wave", Color = Color3.fromRGB(70, 206, 232), Angle = 200 },
			{ Id = "RarestPull", Title = "RAREST PULL", Icon = "Luck", Color = Color3.fromRGB(190, 110, 255), Angle = 180 },
			{ Id = "Rebirths", Title = "REBIRTHS", Icon = "Rebirth", Color = Color3.fromRGB(255, 204, 64), Angle = 160 },
		},
	},

	-- World portal art (client SurfaceGui). Colours come from Worlds.<id>.Palette.
	-- lobby look (LightingService:ApplyLobby): blue dusk night, warm lanterns, art direction "Lobby" recipe
	Lighting = {
		ClockTime = 20.5, GeographicLatitude = 30, Brightness = 3, ExposureCompensation = 0.35,
		-- design reset: neutral blue dusk (was violet) so warm lamp pools and the portals carry the colour
		-- lobby-luxury: brighter cool fill so shadows read lavender, not black (the reference's soft moonlit look)
		Ambient = Color3.fromRGB(118, 122, 160), OutdoorAmbient = Color3.fromRGB(150, 156, 204),
		ColorShift_Top = Color3.fromRGB(220, 220, 240), ColorShift_Bottom = Color3.fromRGB(28, 30, 48),
		EnvironmentDiffuseScale = 0.5, EnvironmentSpecularScale = 0.5, GlobalShadows = true, ShadowSoftness = 0.35,
		FogEnd = 100000, FogColor = Color3.fromRGB(58, 68, 104),
		Atmosphere = { Density = 0.3, Offset = 0.12, Haze = 1.1, Glare = 0.4, Color = Color3.fromRGB(100, 116, 160), Decay = Color3.fromRGB(56, 62, 110) },
		Sky = {
			SkyboxBk = "rbxasset://textures/sky/sky512_bk.tex", SkyboxFt = "rbxasset://textures/sky/sky512_ft.tex",
			SkyboxLf = "rbxasset://textures/sky/sky512_lf.tex", SkyboxRt = "rbxasset://textures/sky/sky512_rt.tex",
			SkyboxUp = "rbxasset://textures/sky/sky512_up.tex", SkyboxDn = "rbxasset://textures/sky/sky512_dn.tex",
			SunTextureId = "rbxassetid://6196665106", MoonTextureId = "rbxassetid://6444320592",
			SunAngularSize = 11, MoonAngularSize = 14, StarCount = 4000, CelestialBodiesShown = true,
		},
		Bloom = { Enabled = true, Intensity = 0.55, Size = 24, Threshold = 1.9 }, -- soft glow only on bright neon, no blown-out lamps
		ColorCorrection = { Enabled = true, Saturation = 0.05, Contrast = 0.1, Brightness = 0.03, TintColor = Color3.fromRGB(242, 238, 255) },
		SunRays = { Enabled = true, Intensity = 0.02, Spread = 0.5 },
		DepthOfField = { Enabled = false },
		-- lobby floor is Terrain (MapTools.LobbyPremium.Ground): tall frosted grass (near white, the moonlight makes it
		-- lavender), smooth lavender-grey Salt paths; Ground is the deep fill (same colour in case it shows)
		GrassLength = 0.5,
		TerrainColors = { Grass = Color3.fromRGB(232, 242, 238), Salt = Color3.fromRGB(186, 184, 200), Ground = Color3.fromRGB(182, 182, 202) },
	},
	-- Worlds that show COMING SOON (PLAY menu cards, lobby portals) and can't be started, whatever is unlocked (user
	-- 2026-12-16: "in terms of the other worlds, puase on them, label them as coming soon"; their art pass is paused).
	-- PartyService refuses them on the server.
	ComingSoon = { OceanIslands = true, HauntedForest = true, SkyRealm = true },
	-- Portal doorways (LobbyPortals): a glowing window into each world. Top = deep sky at the top of the door,
	-- Horizon = the light the world glows with, Sil = darkest silhouette tone; the biome motif is drawn as layered
	-- silhouettes between them (far ridge lighter, near ground darkest) with a path of light leading in.
	Portals = {
		Grasslands = { Motif = "Trees", Sun = true, Top = Color3.fromRGB(44, 86, 156), Horizon = Color3.fromRGB(255, 226, 150), Sil = Color3.fromRGB(30, 66, 64) },
		Desert = { Motif = "Cactus", Sun = true, Top = Color3.fromRGB(116, 58, 84), Horizon = Color3.fromRGB(255, 196, 110), Sil = Color3.fromRGB(104, 56, 52) },
		Snow = { Motif = "Pines", Sun = true, Snow = true, Top = Color3.fromRGB(56, 86, 160), Horizon = Color3.fromRGB(206, 238, 255), Sil = Color3.fromRGB(58, 86, 142) },
		Swamp = { Motif = "Mushrooms", Sun = false, Top = Color3.fromRGB(26, 58, 50), Horizon = Color3.fromRGB(170, 240, 150), Sil = Color3.fromRGB(20, 46, 38) },
		Volcano = { Motif = "Volcano", Sun = false, Top = Color3.fromRGB(50, 16, 22), Horizon = Color3.fromRGB(255, 122, 44), Sil = Color3.fromRGB(38, 14, 16) },
		OceanIslands = { Motif = "Islands", Sun = true, Top = Color3.fromRGB(20, 78, 140), Horizon = Color3.fromRGB(150, 242, 236), Sil = Color3.fromRGB(14, 56, 88) },
		HauntedForest = { Motif = "DeadTrees", Sun = false, Moon = true, Top = Color3.fromRGB(28, 16, 58), Horizon = Color3.fromRGB(196, 146, 255), Sil = Color3.fromRGB(24, 14, 44) },
		SkyRealm = { Motif = "Clouds", Sun = true, Top = Color3.fromRGB(86, 116, 206), Horizon = Color3.fromRGB(255, 236, 196), Sil = Color3.fromRGB(116, 136, 206) },
	},
}
