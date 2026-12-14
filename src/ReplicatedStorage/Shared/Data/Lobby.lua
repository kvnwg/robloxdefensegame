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
		ShowcaseCount = 2,        -- how many of the rarest items are on display
		ShowcaseCategory = "Turret",
		ShowcaseSpacing = 42,     -- studs between the pedestals
		ShowcaseDepth = 12,       -- studs into the hall from the entrance
		ShowcaseScale = 2.4,      -- model scale on the pedestal
		PedestalHeight = 8,
		SpinSpeed = 0.35,         -- radians per second
		OpenZone = { HalfWidth = 30, From = -6, To = 60, Height = 14 }, -- hall area (origin space) that opens the menu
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
		Ambient = Color3.fromRGB(92, 98, 122), OutdoorAmbient = Color3.fromRGB(128, 136, 166),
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
		Bloom = { Enabled = true, Intensity = 0.9, Size = 30, Threshold = 1.4 },
		ColorCorrection = { Enabled = true, Saturation = 0.0, Contrast = 0.16, Brightness = 0.02, TintColor = Color3.fromRGB(255, 249, 240) },
		SunRays = { Enabled = true, Intensity = 0.02, Spread = 0.5 },
		DepthOfField = { Enabled = false },
	},
	Portals = {
		Grasslands = { Motif = "Trees", Sun = true },
		Desert = { Motif = "Cactus", Sun = true },
		Snow = { Motif = "Pines", Sun = true, Snow = true },
		Swamp = { Motif = "Mushrooms", Sun = false },
		Volcano = { Motif = "Volcano", Sun = false, Glow = Color3.fromRGB(255, 110, 40) },
		OceanIslands = { Motif = "Islands", Sun = true },
		HauntedForest = { Motif = "DeadTrees", Sun = false, Moon = true },
		SkyRealm = { Motif = "Clouds", Sun = true },
	},
}
