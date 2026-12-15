-- LightingService: applies a world's look from Worlds.<w>.Lighting (Lighting props + post effects under
-- Lighting: Atmosphere, Sky, Bloom, ColorCorrection, SunRays, DepthOfField) and tweens to its Night overrides.
-- Worlds without a Lighting table: post effects are reset to neutral defaults, then the stored
-- ServerStorage.WorldMaps.<Id>.Lighting Configuration is applied (old per-world look).
-- The lobby (RunState.Mode = "Lobby") uses Data.Lobby.Lighting (dusk), else Grasslands day. Safe to require in Edit (no yields at load).
local Lighting = game:GetService("Lighting")
local TweenService = game:GetService("TweenService")

local LightingService = {}
local tweens = {}

local function cancelTweens()
	for _, t in ipairs(tweens) do t:Cancel() end
	table.clear(tweens)
end

-- effect key in the data -> { ClassName, instance name }
local EFFECTS = {
	Atmosphere = { "Atmosphere", "Atmosphere" },
	Sky = { "Sky", "Sky" },
	Bloom = { "BloomEffect", "Bloom" },
	ColorCorrection = { "ColorCorrectionEffect", "ColorCorrection" },
	SunRays = { "SunRaysEffect", "SunRays" },
	DepthOfField = { "DepthOfFieldEffect", "DepthOfField" },
}

-- Neutral look used before applying a world that has no Lighting table (stops one world's effects leaking).
local NEUTRAL = {
	Brightness = 2.5, ExposureCompensation = 0, GeographicLatitude = 41.7333,
	ColorShift_Top = Color3.new(0, 0, 0), ColorShift_Bottom = Color3.new(0, 0, 0),
	EnvironmentDiffuseScale = 1, EnvironmentSpecularScale = 1, GlobalShadows = true, ShadowSoftness = 0.2,
	Atmosphere = { Density = 0.3, Offset = 0.25, Haze = 0, Glare = 0, Color = Color3.fromRGB(199, 199, 199), Decay = Color3.fromRGB(106, 112, 125) },
	Sky = {
		SkyboxBk = "rbxassetid://6444884337", SkyboxFt = "rbxassetid://6444884337", SkyboxLf = "rbxassetid://6444884337",
		SkyboxRt = "rbxassetid://6444884337", SkyboxUp = "rbxassetid://6412503613", SkyboxDn = "rbxassetid://6444884785",
		SunTextureId = "rbxassetid://6196665106", MoonTextureId = "rbxassetid://6444320592",
		SunAngularSize = 11, MoonAngularSize = 11, StarCount = 3000, CelestialBodiesShown = true,
	},
	Bloom = { Enabled = true, Intensity = 1, Size = 24, Threshold = 2 },
	ColorCorrection = { Enabled = false, Saturation = 0, Contrast = 0, Brightness = 0, TintColor = Color3.new(1, 1, 1) },
	SunRays = { Enabled = true, Intensity = 0.01, Spread = 0.1 },
	DepthOfField = { Enabled = false, FarIntensity = 0.1, NearIntensity = 0, FocusDistance = 200, InFocusRadius = 450 },
}

-- keys of a Lighting table that are not Lighting properties
local SKIP = { Night = true, DayClock = true, ClockTime = true, TerrainColors = true, GrassLength = true, Water = true }

-- Terrain material colours: Lighting.TerrainColors = { Grass = Color3, ... } per world; materials a world
-- doesn't list go back to these Roblox defaults (so one world's colours never leak into another).
local TERRAIN_DEFAULTS = {
	Grass = Color3.fromRGB(111, 126, 62), LeafyGrass = Color3.fromRGB(106, 134, 64), Ground = Color3.fromRGB(140, 130, 104),
	Mud = Color3.fromRGB(121, 112, 98), Rock = Color3.fromRGB(99, 100, 102), Slate = Color3.fromRGB(88, 89, 86),
	Snow = Color3.fromRGB(235, 253, 255), Salt = Color3.fromRGB(255, 255, 254),
	-- the place's own colours, so the Desert's sand and sandstone don't leak into other worlds
	Sand = Color3.fromRGB(207, 203, 167), Sandstone = Color3.fromRGB(148, 124, 95), Limestone = Color3.fromRGB(255, 243, 192),
	-- and the Snow's ice
	Glacier = Color3.fromRGB(221, 228, 229), Ice = Color3.fromRGB(204, 210, 223),
	-- and the Volcano's basalt, cooled lava and roads (the place's own colours)
	Basalt = Color3.fromRGB(75, 74, 74), CrackedLava = Color3.fromRGB(255, 24, 67), Asphalt = Color3.fromRGB(80, 84, 84),
}
local DEFAULT_GRASS_LENGTH = 0.45 -- Terrain.GrassLength unless a look sets GrassLength (the lobby's grass is taller)
-- terrain water look: Lighting.Water = { WaterColor = Color3, WaterTransparency = n, ... } per world; props a world
-- doesn't set go back to these (the place's own water, used by the Ocean Islands)
local WATER_DEFAULTS = {
	WaterColor = Color3.fromRGB(12, 84, 92), WaterTransparency = 0.3, WaterWaveSize = 0.15, WaterWaveSpeed = 10, WaterReflectance = 1,
}
local function applyTerrainColors(colors, grassLength, water)
	local terrain = workspace:FindFirstChildOfClass("Terrain")
	if not terrain then return end
	pcall(function() terrain.GrassLength = grassLength or DEFAULT_GRASS_LENGTH end)
	for prop, def in pairs(WATER_DEFAULTS) do
		local v = (water and water[prop] ~= nil) and water[prop] or def
		pcall(function() terrain[prop] = v end)
	end
	for mat, def in pairs(TERRAIN_DEFAULTS) do
		terrain:SetMaterialColor(Enum.Material[mat], (colors and colors[mat]) or def)
	end
	for mat, col in pairs(colors or {}) do
		if not TERRAIN_DEFAULTS[mat] then terrain:SetMaterialColor(Enum.Material[mat], col) end
	end
end

local function effect(key)
	local def = EFFECTS[key]
	local inst = Lighting:FindFirstChild(def[2])
	if inst and not inst:IsA(def[1]) then inst = nil end
	if not inst then
		inst = Lighting:FindFirstChildOfClass(def[1])
		if inst then inst.Name = def[2] end
	end
	if not inst then
		inst = Instance.new(def[1])
		inst.Name = def[2]
		inst.Parent = Lighting
	end
	return inst
end

local function setProps(inst, props)
	for k, v in pairs(props) do
		local ok, err = pcall(function() inst[k] = v end)
		if not ok then warn("[LightingService] " .. inst.Name .. "." .. k .. ": " .. tostring(err)) end
	end
end

-- Splits a look table into { [instance] = props }.
local function split(look)
	local out = { [Lighting] = {} }
	for k, v in pairs(look) do
		if EFFECTS[k] then
			out[effect(k)] = v
		elseif not SKIP[k] then
			out[Lighting][k] = v
		end
	end
	return out
end

local function applyLook(look)
	for inst, props in pairs(split(look)) do setProps(inst, props) end
end

-- Day look merged with the Night overrides (one level deep for effect tables).
function LightingService:NightLook(look)
	local merged = {}
	for k, v in pairs(look) do merged[k] = v end
	for k, v in pairs(look.Night or {}) do
		if type(v) == "table" and type(merged[k]) == "table" then
			local t = table.clone(merged[k])
			for k2, v2 in pairs(v) do t[k2] = v2 end
			merged[k] = t
		else
			merged[k] = v
		end
	end
	merged.Night = nil
	return merged
end

-- Old per-world look stored by WorldMapCapture (attributes on a Configuration).
local function applyStored(cfg)
	if not cfg then return end
	for _, prop in ipairs({ "Ambient", "OutdoorAmbient", "Brightness", "FogColor", "FogEnd", "ClockTime" }) do
		local v = cfg:GetAttribute(prop)
		if v ~= nil then Lighting[prop] = v end
	end
	local atm = effect("Atmosphere")
	for attr, prop in pairs({ AtmDensity = "Density", AtmColor = "Color", AtmDecay = "Decay", AtmHaze = "Haze", AtmGlare = "Glare" }) do
		local v = cfg:GetAttribute(attr)
		if v ~= nil then atm[prop] = v end
	end
end

-- Applies a world's day look instantly. world = Worlds entry; storedCfg = WorldMaps.<Id>.Lighting (fallback).
function LightingService:ApplyWorld(world, storedCfg)
	cancelTweens()
	local look = world and world.Lighting
	applyTerrainColors(look and look.TerrainColors, look and look.GrassLength, look and look.Water)
	if look then
		applyLook(look)
		Lighting.ClockTime = look.ClockTime or 14
	else
		applyLook(NEUTRAL)
		applyStored(storedCfg)
	end
	self.Current = look
end

-- Tweens between the current world's day and night looks (only props that can tween; others are set).
function LightingService:TweenNight(isNight, seconds)
	local look = self.Current
	if not look or not look.Night then return end
	local target = isNight and self:NightLook(look) or look
	cancelTweens()
	local info = TweenInfo.new(seconds or 6, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut)
	for inst, props in pairs(split(target)) do
		local tweenable, instant = {}, {}
		for k, v in pairs(props) do
			local t = typeof(v)
			if t == "number" or t == "Color3" then tweenable[k] = v else instant[k] = v end
		end
		setProps(inst, instant)
		if next(tweenable) then
			local t = TweenService:Create(inst, info, tweenable)
			table.insert(tweens, t)
			t:Play()
		end
	end
end

function LightingService:ApplyLobby()
	local Shared = game:GetService("ReplicatedStorage").Shared.Data
	local lobbyLook = require(Shared.Lobby).Lighting
	if lobbyLook then
		self:ApplyWorld({ Id = "Lobby", Lighting = lobbyLook })
	else
		self:ApplyWorld(require(Shared.Worlds).ById.Grasslands)
	end
end

function LightingService:Init()
	local RunState = game:GetService("ReplicatedStorage"):WaitForChild("RunState")
	RunState:GetAttributeChangedSignal("Mode"):Connect(function()
		if RunState:GetAttribute("Mode") == "Lobby" then self:ApplyLobby() end
	end)
	self:ApplyLobby()
end

return LightingService
