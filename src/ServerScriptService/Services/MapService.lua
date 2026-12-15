-- MapService: swaps the world-specific parts of workspace.Map when a run starts in another world.
-- Each world is stored in ServerStorage.WorldMaps.<WorldId>:
--   Terrain (TerrainRegion copied from voxel (-152,-16,-152)), Decor, EnemySpawns, Gates (folders),
--   Lighting (Configuration with Lighting/Atmosphere attributes; only used when Worlds.<w>.Lighting is nil).
-- Lighting is applied by Services.LightingService (Worlds.<w>.Lighting, else the stored Configuration).
-- The Plaza has a look per world (built by MapTools.ArenaPlaza, stored as WorldMaps.<WorldId>.Plaza); a world
-- without a stored Plaza keeps the current one. Shared parts (PlayerSpawn, CoopShopSpot, Boundary) stay. workspace.Map attribute World
-- says which world is loaded. ServerStorage.MapTools.WorldMapCapture saves the current map as a world.
local ServerStorage = game:GetService("ServerStorage")
local LightingService = require(script.Parent.LightingService)

local MapService = {}
MapService.CORNER = Vector3int16.new(-152, -16, -152)
local PARTS = { "Decor", "EnemySpawns", "Gates" }

function MapService:Loaded()
	return workspace.Map:GetAttribute("World") or "Grasslands"
end

-- Loads a world's map (yields briefly). Returns true if the map is ready.
function MapService:Load(world)
	local stored = ServerStorage:FindFirstChild("WorldMaps") and ServerStorage.WorldMaps:FindFirstChild(world.Id)
	if not stored then
		warn("[MapService] No stored map for " .. world.Id .. "; keeping " .. self:Loaded())
		LightingService:ApplyWorld(world, nil)
		return false
	end
	if self:Loaded() ~= world.Id then
		-- every stored map covers the same region and pastes its empty cells too, so this replaces the old map
		-- without touching terrain elsewhere (the lobby floor is terrain at z ~1700)
		workspace.Terrain:PasteRegion(stored.Terrain, self.CORNER, true)
		local map = workspace.Map
		for _, name in ipairs(PARTS) do
			local old = map:FindFirstChild(name)
			if old then old:Destroy() end
			local src = stored:FindFirstChild(name)
			if src then src:Clone().Parent = map end
			task.wait()
		end
		local plaza = stored:FindFirstChild("Plaza")
		if plaza then
			local old = map:FindFirstChild("Plaza")
			if old then old:Destroy() end
			plaza:Clone().Parent = map
		end
		map:SetAttribute("World", world.Id)
	end
	LightingService:ApplyWorld(world, stored:FindFirstChild("Lighting"))
	return true
end

function MapService:Init()
	if workspace.Map:GetAttribute("World") == nil then workspace.Map:SetAttribute("World", "Grasslands") end
	LightingService:Init() -- lobby look now and whenever RunState.Mode becomes "Lobby"
end

return MapService
