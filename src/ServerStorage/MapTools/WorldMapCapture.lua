-- WorldMapCapture (edit-time tool): saves the current workspace.Map world parts + Terrain + Lighting
-- into ServerStorage.WorldMaps.<worldId> for MapService. Usage:
--   require(game.ServerStorage.MapTools.WorldMapCapture).Capture("Desert")
--   require(game.ServerStorage.MapTools.WorldMapCapture).Restore("Grasslands") -- loads a stored map back in Edit
local ServerStorage = game:GetService("ServerStorage")
local Lighting = game:GetService("Lighting")
local Capture = {}
local CORNER = Vector3int16.new(-152, -16, -152)
local PARTS = { "Decor", "EnemySpawns", "Gates" }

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
	workspace.Terrain:Clear()
	workspace.Terrain:PasteRegion(f.Terrain, CORNER, true)
	for _, name in ipairs(PARTS) do
		local o = workspace.Map:FindFirstChild(name)
		if o then o:Destroy() end
		f[name]:Clone().Parent = workspace.Map
		task.wait()
	end
	local cfg = f:FindFirstChild("Lighting")
	if cfg then
		for _, prop in ipairs({ "Ambient", "OutdoorAmbient", "Brightness", "FogColor", "FogEnd", "ClockTime" }) do
			if cfg:GetAttribute(prop) ~= nil then Lighting[prop] = cfg:GetAttribute(prop) end
		end
		local A = Lighting:FindFirstChildOfClass("Atmosphere")
		if A then
			for attr, prop in pairs({ AtmDensity = "Density", AtmColor = "Color", AtmDecay = "Decay", AtmHaze = "Haze", AtmGlare = "Glare" }) do
				if cfg:GetAttribute(attr) ~= nil then A[prop] = cfg:GetAttribute(attr) end
			end
		end
	end
	workspace.Map:SetAttribute("World", worldId)
end

return Capture
