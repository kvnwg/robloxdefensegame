-- MapService: swaps the world-specific parts of workspace.Map when a run starts in another world.
-- Each world is stored in ServerStorage.WorldMaps.<WorldId>:
--   Terrain (TerrainRegion copied from voxel (-152,-16,-152)), Decor, EnemySpawns, Gates (folders),
--   Lighting (Configuration with Lighting/Atmosphere attributes).
-- Shared parts (Core, Plaza, PlayerSpawn, CoopShopSpot, Boundary) stay. workspace.Map attribute World
-- says which world is loaded. ServerStorage.MapTools.WorldMapCapture saves the current map as a world.
local Lighting = game:GetService("Lighting")
local ServerStorage = game:GetService("ServerStorage")

local MapService = {}
MapService.CORNER = Vector3int16.new(-152, -16, -152)
local PARTS = { "Decor", "EnemySpawns", "Gates" }

function MapService:Loaded()
	return workspace.Map:GetAttribute("World") or "Grasslands"
end

local function applyLighting(cfg)
	if not cfg then return end
	for _, prop in ipairs({ "Ambient", "OutdoorAmbient", "Brightness", "FogColor", "FogEnd" }) do
		local v = cfg:GetAttribute(prop)
		if v ~= nil then Lighting[prop] = v end
	end
	local atm = Lighting:FindFirstChildOfClass("Atmosphere")
	if atm then
		for attr, prop in pairs({ AtmDensity = "Density", AtmColor = "Color", AtmDecay = "Decay", AtmHaze = "Haze", AtmGlare = "Glare" }) do
			local v = cfg:GetAttribute(attr)
			if v ~= nil then atm[prop] = v end
		end
	end
	local clock = cfg:GetAttribute("ClockTime")
	if clock then Lighting.ClockTime = clock end
end

-- Loads a world's map (yields briefly). Returns true if the map is ready.
function MapService:Load(world)
	local stored = ServerStorage:FindFirstChild("WorldMaps") and ServerStorage.WorldMaps:FindFirstChild(world.Id)
	if not stored then
		warn("[MapService] No stored map for " .. world.Id .. "; keeping " .. self:Loaded())
		return false
	end
	if self:Loaded() ~= world.Id then
		local terrain = workspace.Terrain
		terrain:Clear()
		task.wait()
		terrain:PasteRegion(stored.Terrain, self.CORNER, true)
		local map = workspace.Map
		for _, name in ipairs(PARTS) do
			local old = map:FindFirstChild(name)
			if old then old:Destroy() end
			local src = stored:FindFirstChild(name)
			if src then src:Clone().Parent = map end
			task.wait()
		end
		map:SetAttribute("World", world.Id)
	end
	applyLighting(stored:FindFirstChild("Lighting"))
	return true
end

function MapService:Init()
	if workspace.Map:GetAttribute("World") == nil then workspace.Map:SetAttribute("World", "Grasslands") end
end

return MapService
