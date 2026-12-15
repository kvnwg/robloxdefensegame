-- WorldMapCapture (edit-time tool): saves the current workspace.Map world parts + Terrain + Lighting
-- into ServerStorage.WorldMaps.<worldId> for MapService. Usage:
--   require(game.ServerStorage.MapTools.WorldMapCapture).Capture("Desert")
--   require(game.ServerStorage.MapTools.WorldMapCapture).Restore("Grasslands") -- loads a stored map back in Edit
local ServerStorage = game:GetService("ServerStorage")
local Lighting = game:GetService("Lighting")
-- Note: Capture stores only the basic Lighting/Atmosphere values (fallback for worlds whose
-- Worlds.<w>.Lighting is nil). The full look (Sky, Bloom, ColorCorrection, ...) lives in Worlds.<w>.Lighting.
local Capture = {}
local CORNER = Vector3int16.new(-152, -16, -152)
local PARTS = { "Decor", "EnemySpawns", "Gates" }
local OPTIONAL = { "Plaza" } -- per-world look (MapTools.ArenaPlaza); kept only when present

function Capture.Capture(worldId)
	local root = ServerStorage:FindFirstChild("WorldMaps") or Instance.new("Folder")
	root.Name = "WorldMaps"
	root.Parent = ServerStorage
	local f = root:FindFirstChild(worldId) or Instance.new("Folder")
	f.Name = worldId
	f.Parent = root
	local old = f:FindFirstChild("Terrain")
	if old then old:Destroy() end
	local tr = workspace.Terrain:CopyRegion(Region3int16.new(CORNER, Vector3int16.new(151, 99, 151)))
	tr.Name = "Terrain"
	tr.Parent = f
	for _, name in ipairs(PARTS) do
		local o = f:FindFirstChild(name)
		if o then o:Destroy() end
		workspace.Map[name]:Clone().Parent = f
		task.wait()
	end
	for _, name in ipairs(OPTIONAL) do
		local src = workspace.Map:FindFirstChild(name)
		if src then
			local o = f:FindFirstChild(name)
			if o then o:Destroy() end
			src:Clone().Parent = f
		end
	end
	local cfg = f:FindFirstChild("Lighting") or Instance.new("Configuration")
	cfg.Name = "Lighting"
	for _, prop in ipairs({ "Ambient", "OutdoorAmbient", "Brightness", "FogColor", "FogEnd", "ClockTime" }) do
		cfg:SetAttribute(prop, Lighting[prop])
	end
	local A = Lighting:FindFirstChildOfClass("Atmosphere")
	if A then
		cfg:SetAttribute("AtmDensity", A.Density)
		cfg:SetAttribute("AtmColor", A.Color)
		cfg:SetAttribute("AtmDecay", A.Decay)
		cfg:SetAttribute("AtmHaze", A.Haze)
		cfg:SetAttribute("AtmGlare", A.Glare)
	end
	cfg.Parent = f
	workspace.Map:SetAttribute("World", worldId)
	return f
end

function Capture.Restore(worldId)
	local f = ServerStorage.WorldMaps[worldId]
	-- no Terrain:Clear(): the lobby's terrain (z ~1700) lives only in the place file. Every stored map covers the
	-- same region and pastes its empty cells too, so pasting replaces the old map and nothing else.
	workspace.Terrain:PasteRegion(f.Terrain, CORNER, true)
	for _, name in ipairs(PARTS) do
		local o = workspace.Map:FindFirstChild(name)
		if o then o:Destroy() end
		f[name]:Clone().Parent = workspace.Map
		task.wait()
	end
	for _, name in ipairs(OPTIONAL) do
		if f:FindFirstChild(name) then
			local o = workspace.Map:FindFirstChild(name)
			if o then o:Destroy() end
			f[name]:Clone().Parent = workspace.Map
		end
	end
	-- lighting: Worlds.<w>.Lighting via LightingService (fresh clone so edits are picked up),
	-- else the stored Configuration
	local Worlds = require(game:GetService("ReplicatedStorage").Shared.Data.Worlds:Clone())
	local LS = require(game:GetService("ServerScriptService").Services.LightingService:Clone())
	LS:ApplyWorld(Worlds.ById[worldId], f:FindFirstChild("Lighting"))
	workspace.Map:SetAttribute("World", worldId)
end

return Capture
