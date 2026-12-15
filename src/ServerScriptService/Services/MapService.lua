-- MapService: swaps the world-specific parts of workspace.Map when a run starts in another world.
-- Each world is stored in ServerStorage.WorldMaps.<WorldId>:
--   Terrain (TerrainRegion copied from voxel (-152,-16,-152)), Decor, EnemySpawns, Gates (folders),
--   Lighting (Configuration with Lighting/Atmosphere attributes; only used when Worlds.<w>.Lighting is nil).
-- Lighting is applied by Services.LightingService (Worlds.<w>.Lighting, else the stored Configuration).
-- The Plaza has a look per world (built by MapTools.ArenaPlaza, stored as WorldMaps.<WorldId>.Plaza); a world
-- without a stored Plaza keeps the current one. Grass terrain under the plaza becomes the plaza's UnderMat
-- (grass blades would grow up through the thin stones). Shared parts (PlayerSpawn, CoopShopSpot, Boundary) stay. workspace.Map attribute World
-- says which world is loaded. ServerStorage.MapTools.WorldMapCapture saves the current map as a world.
local ServerStorage = game:GetService("ServerStorage")
local LightingService = require(script.Parent.LightingService)

local MapService = {}
MapService.CORNER = Vector3int16.new(-152, -16, -152)
local PARTS = { "Decor", "EnemySpawns", "Gates" }

-- Turns the Grass voxels within the plaza's UnderR of the map centre into its UnderMat (attributes set by
-- MapTools.ArenaPlaza). The voxel shapes stay as they are.
function MapService.ClearGrassUnder(plaza)
	local matName, r = plaza:GetAttribute("UnderMat"), plaza:GetAttribute("UnderR")
	if type(matName) ~= "string" or type(r) ~= "number" then return 0 end
	local ok, under = pcall(function() return Enum.Material[matName] end)
	if not ok or not under then return 0 end
	local T = workspace.Terrain
	local region = Region3.new(Vector3.new(-r - 4, -12, -r - 4), Vector3.new(r + 4, 8, r + 4)):ExpandToGrid(4)
	local mats, occ = T:ReadVoxels(region, 4)
	local size = mats.Size
	local min = region.CFrame.Position - region.Size / 2
	local changed = 0
	for x = 1, size.X do
		local cx = min.X + (x - 0.5) * 4
		for z = 1, size.Z do
			local cz = min.Z + (z - 0.5) * 4
			if cx * cx + cz * cz <= r * r then
				for y = 1, size.Y do
					if mats[x][y][z] == Enum.Material.Grass then
						mats[x][y][z] = under
						changed += 1
					end
				end
			end
		end
	end
	if changed > 0 then T:WriteVoxels(region, 4, mats, occ) end
	return changed
end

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
		local current = map:FindFirstChild("Plaza")
		if current then MapService.ClearGrassUnder(current) end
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
