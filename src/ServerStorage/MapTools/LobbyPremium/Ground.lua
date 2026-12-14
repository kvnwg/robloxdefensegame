-- LobbyPremium.Ground: the lobby floor as smooth Terrain in place of the flagstone Floor model (lobby-luxury pass):
-- soft grass mounds rise between the attractions toward the cove cliffs, a small fountain plaza, and low-contrast
-- curving paths (one trunk per portal pair that forks to both portals, plus spawn / Dice Shop / Index / boards).
-- Everything that stands on the floor stays level: columns under an attraction are kept flat (found by raycasting
-- the attraction folders) and the mounds blend in around them. Grass blades come from Terrain decoration; the lobby's
-- terrain colours and GrassLength are in Data.Lobby.Lighting (LightingService). Nature props are re-seated on the
-- new surface. Edit-time: require(clone)(). Old Floor -> ServerStorage.LobbyFloorBackup.
local ServerStorage = game:GetService("ServerStorage")

local CENTER = Vector3.new(0, 0, 1700)
local FLAT = 60.9          -- terrain top on flat ground (0.45 above the old floor top, so part bottoms sink in)
local RADIUS = 178         -- terrain disc radius (the island)
local BOTTOM = -8          -- terrain goes this deep (thick terrain streams reliably), narrowing like a cone
local RES = 4
local GRASS = Enum.Material.Grass
local PATH = Enum.Material.Salt -- the flattest terrain texture (Snow glitters, Ground is pebbly); tinted by Data.Lobby.Lighting.TerrainColors
local ATTRACTIONS = { "Portals", "PortalScapes", "Caves", "DiceShop", "Museum", "Leaderboards", "Fountain" }

local function smooth(t)
	t = math.clamp(t, 0, 1)
	return t * t * (3 - 2 * t)
end

-- distance from (px, pz) to a polyline of Vector2 points
local function polyDist(px, pz, pts)
	local best = math.huge
	for i = 1, #pts - 1 do
		local a, b = pts[i], pts[i + 1]
		local abx, abz = b.X - a.X, b.Y - a.Y
		local t = math.clamp(((px - a.X) * abx + (pz - a.Y) * abz) / (abx * abx + abz * abz), 0, 1)
		local dx, dz = px - (a.X + abx * t), pz - (a.Y + abz * t)
		best = math.min(best, math.sqrt(dx * dx + dz * dz))
	end
	return best
end

local function bezier(p0, c, p1, n)
	local pts = {}
	for i = 0, n do
		local t = i / n
		table.insert(pts, p0 * (1 - t) ^ 2 + c * 2 * (1 - t) * t + p1 * t * t)
	end
	return pts
end

local function v2(v3) return Vector2.new(v3.X, v3.Z) end

-- path list: { pts = {Vector2}, w = half width }
-- (terrain blending spreads a material about one voxel each side from above, but grass blades lean over the edges
-- at eye level, so these widths are what reads as a walkway from the player camera)
local function buildPaths(lobby)
	local c2 = v2(CENTER)
	local paths = {}
	local function line(a, b, w) table.insert(paths, { pts = { a, b }, w = w }) end
	local function curve(a, c, b, w) table.insert(paths, { pts = bezier(a, c, b, 16), w = w }) end
	local function dir(deg) return Vector2.new(math.cos(math.rad(deg)), math.sin(math.rad(deg))) end -- atan2(z, x) degrees

	-- spawn (+Z), Dice Shop (-X), Index (+X), leaderboards (-Z)
	curve(c2 + dir(90) * 28, c2 + Vector2.new(5, 60), c2 + Vector2.new(0, 104), 5.5)
	line(c2 + dir(180) * 28, c2 + Vector2.new(-96, 0), 6)
	line(c2 + dir(0) * 28, c2 + Vector2.new(96, 0), 6)
	curve(c2 + dir(-90) * 28, c2 + Vector2.new(-4, -70), c2 + Vector2.new(0, -116), 5.5)

	-- portal pairs share a trunk that forks to both portal fronts
	local fronts = {}
	for _, p in ipairs(lobby.Portals:GetChildren()) do
		local cf = p:GetBoundingBox()
		local pos = v2(cf.Position)
		fronts[p.Name:gsub("^Portal_", "")] = pos + (c2 - pos).Unit * 13
	end
	for _, pair in ipairs({ { "Grasslands", "Desert" }, { "Snow", "Swamp" }, { "Volcano", "OceanIslands" }, { "HauntedForest", "SkyRealm" } }) do
		local a, b = fronts[pair[1]], fronts[pair[2]]
		if a and b then
			local mid = ((a + b) / 2 - c2).Unit
			local start = c2 + mid * 28
			local ctrl = c2 + mid * 78
			curve(start, ctrl, a, 4.5)
			curve(start, ctrl, b, 4.5)
		end
	end
	return paths
end

return function()
	local lobby = workspace.Lobby
	local terrain = workspace.Terrain

	-- 1. old flagstone floor out (kept in ServerStorage)
	local floor = lobby:FindFirstChild("Floor")
	if floor then
		local old = ServerStorage:FindFirstChild("LobbyFloorBackup")
		if old then old:Destroy() end
		floor.Name = "LobbyFloorBackup"
		floor.Parent = ServerStorage
	end

	-- 2. which columns hold an attraction (flat there); low floor parts get the path material (no blades poking up)
	local include = {}
	for _, n in ipairs(ATTRACTIONS) do
		local f = lobby:FindFirstChild(n)
		if f then table.insert(include, f) end
	end
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Include
	params.FilterDescendantsInstances = include

	local x0 = math.floor((CENTER.X - RADIUS - 4) / RES) * RES -- voxel-grid aligned
	local z0 = math.floor((CENTER.Z - RADIUS - 4) / RES) * RES
	local N = math.ceil((RADIUS * 2 + 12) / RES)
	local occ, lowFloor = {}, {}
	for i = 1, N do
		occ[i], lowFloor[i] = {}, {}
		for k = 1, N do
			local x, z = x0 + (i - 0.5) * RES, z0 + (k - 0.5) * RES
			local hit
			for _, o in ipairs({ { 0, 0 }, { -1.3, -1.3 }, { 1.3, 1.3 }, { -1.3, 1.3 }, { 1.3, -1.3 } }) do
				local r = workspace:Raycast(Vector3.new(x + o[1], 220, z + o[2]), Vector3.new(0, -164, 0), params)
				if r and (not hit or r.Position.Y > hit.Position.Y) then hit = r end
			end
			if hit then
				occ[i][k] = true
				lowFloor[i][k] = hit.Position.Y < 62.6
			end
		end
	end
	-- distance (in cells) to the nearest occupied cell: two-pass chamfer
	local dist = {}
	for i = 1, N do
		dist[i] = {}
		for k = 1, N do dist[i][k] = occ[i][k] and 0 or 1e9 end
	end
	local D1, D2 = 1, 1.4142
	for i = 1, N do
		for k = 1, N do
			local d = dist[i][k]
			if i > 1 then d = math.min(d, dist[i - 1][k] + D1) end
			if k > 1 then d = math.min(d, dist[i][k - 1] + D1) end
			if i > 1 and k > 1 then d = math.min(d, dist[i - 1][k - 1] + D2) end
			if i > 1 and k < N then d = math.min(d, dist[i - 1][k + 1] + D2) end
			dist[i][k] = d
		end
	end
	for i = N, 1, -1 do
		for k = N, 1, -1 do
			local d = dist[i][k]
			if i < N then d = math.min(d, dist[i + 1][k] + D1) end
			if k < N then d = math.min(d, dist[i][k + 1] + D1) end
			if i < N and k < N then d = math.min(d, dist[i + 1][k + 1] + D2) end
			if i < N and k > 1 then d = math.min(d, dist[i + 1][k - 1] + D2) end
			dist[i][k] = d
		end
	end

	-- 3. height + material per column
	local paths = buildPaths(lobby)
	local height, mat = {}, {}
	for i = 1, N do
		height[i], mat[i] = {}, {}
		for k = 1, N do
			local x, z = x0 + (i - 0.5) * RES, z0 + (k - 0.5) * RES
			local dx, dz = x - CENTER.X, z - CENTER.Z
			local r = math.sqrt(dx * dx + dz * dz)
			if r <= RADIUS then
				-- path distance (edge wobble so the borders aren't ruler-straight)
				local wobble = math.noise(x / 9, z / 9, 4.2) * 1.2
				local pathD = math.huge
				for _, p in ipairs(paths) do
					pathD = math.min(pathD, polyDist(x, z, p.pts) - p.w)
				end
				local plazaD = r - (29 + math.noise(x / 11, z / 11, 1.7) * 1.5)
				local onPath = math.min(pathD, plazaD) + wobble < 0
				-- how much a mound may rise here (0 near attractions and paths)
				local fAttr = smooth((dist[i][k] - 1.5) / 4.5)
				local fPath = smooth((math.min(pathD, plazaD) - 3) / 16)
				local f = math.min(fAttr, fPath)
				local amp = 13 * smooth((r - 88) / 58) + 12 * smooth((r - 148) / 26)
				local n = 0.62 + 0.42 * math.noise(x / 34, z / 34, 3.7) + 0.16 * math.noise(x / 13, z / 13, 9.1)
				local ripple = 0.7 * math.noise(x / 18, z / 18, 6.3) -- gentle swell on the open lawns
				height[i][k] = FLAT + f * (amp * math.max(n, 0.15) + ripple * smooth((r - 30) / 20))
				if onPath or (occ[i][k] and lowFloor[i][k]) then
					mat[i][k] = PATH
				else
					mat[i][k] = GRASS
				end
			end
		end
	end

	-- 4. write voxels (cone-shaped underside inside the island rock)
	local yLo = BOTTOM
	local maxH = FLAT
	for i = 1, N do for k = 1, N do if height[i][k] then maxH = math.max(maxH, height[i][k]) end end end
	local yHi = math.ceil((maxH + 2) / RES) * RES
	local NY = (yHi - yLo) / RES
	local region = Region3.new(Vector3.new(x0, yLo, z0), Vector3.new(x0 + N * RES, yHi, z0 + N * RES))
	terrain:FillRegion(region, RES, Enum.Material.Air)
	local mats, occs = {}, {}
	for i = 1, N do
		mats[i], occs[i] = {}, {}
		for j = 1, NY do
			mats[i][j], occs[i][j] = {}, {}
			local yb = yLo + (j - 1) * RES
			for k = 1, N do
				local h = height[i][k]
				local m, o = Enum.Material.Air, 0
				if h then
					local x, z = x0 + (i - 0.5) * RES, z0 + (k - 0.5) * RES
					local r = math.sqrt((x - CENTER.X) ^ 2 + (z - CENTER.Z) ^ 2)
					local coneR = RADIUS - (FLAT - yb) * 1.6
					if r <= coneR or yb >= FLAT - 6 then
						o = math.clamp((h - yb) / RES, 0, 1)
						if o > 0 then
							-- surface material five layers deep: shallower, thin top voxels and narrow paths showed the layer below
							m = (h - yb <= RES * 5) and mat[i][k] or Enum.Material.Ground
						end
					end
				end
				mats[i][j][k] = m
				occs[i][j][k] = o
			end
		end
	end
	terrain:WriteVoxels(region, RES, mats, occs)

	-- 5. re-seat props that stood on the old flat floor
	local seatParams = RaycastParams.new()
	seatParams.FilterType = Enum.RaycastFilterType.Include
	seatParams.FilterDescendantsInstances = { terrain }
	local moved = 0
	local nature = lobby:FindFirstChild("Nature")
	if nature then
		for _, group in ipairs(nature:GetChildren()) do
			for _, m in ipairs(group:GetChildren()) do
				if m:IsA("Model") or m:IsA("BasePart") then
					local p = m:GetPivot().Position
					local y0 = m:GetAttribute("SeatBaseY") or p.Y -- pivot height on the old flat floor
					m:SetAttribute("SeatBaseY", y0)
					local hit = workspace:Raycast(Vector3.new(p.X, 200, p.Z), Vector3.new(0, -160, 0), seatParams)
					local lift = hit and math.max(0, hit.Position.Y - FLAT) or 0
					local target = y0 + lift + (lift > 0 and 0.2 or 0)
					if math.abs(target - p.Y) > 0.05 then
						m:PivotTo(m:GetPivot() + Vector3.new(0, target - p.Y, 0))
						moved += 1
					end
				end
			end
		end
	end
	return ("ground: %d x %d columns, top %.1f, %d props re-seated"):format(N, N, maxH, moved)
end
