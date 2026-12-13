-- GrasslandsDecor (edit-time map tool): regenerates workspace.Map.Decor for Grasslands with
-- GrasslandsProps. Keeps collidable props out of CoreFlatRadius (+8), the enemy routes (12-stud
-- clearance + prop radius), the dirt paths (Ground material) and the gates.
--   require(fresh clone).Generate(routes, seed)   routes = { {Vector3...}, ... } ground route points
local MapTools = game:GetService("ServerStorage").MapTools
local Decor = {}

function Decor.Generate(routes, seed)
	local Props = require(MapTools.GrasslandsProps:Clone())
	local rng = Random.new(seed or 2026)
	local map = workspace.Map
	local old = map:FindFirstChild("Decor")
	if old then old:Destroy() end
	local root = Instance.new("Folder")
	root.Name = "Decor"
	root.Parent = map

	-- resample routes every 4 studs
	local pts = {}
	for _, r in ipairs(routes) do
		for i = 1, #r - 1 do
			local a, b = r[i], r[i + 1]
			local n = math.max(1, math.ceil((b - a).Magnitude / 4))
			for k = 0, n do
				local p = a:Lerp(b, k / n)
				table.insert(pts, Vector2.new(p.X, p.Z))
			end
		end
	end
	local spawns = {}
	for _, sp in ipairs(map.EnemySpawns:GetChildren()) do table.insert(spawns, Vector2.new(sp.Position.X, sp.Position.Z)) end
	local function routeDist(x, z)
		local q, best = Vector2.new(x, z), math.huge
		for _, p in ipairs(pts) do
			local d = (p - q).Magnitude
			if d < best then best = d end
		end
		return best
	end
	local rp = RaycastParams.new()
	rp.FilterType = Enum.RaycastFilterType.Include
	rp.FilterDescendantsInstances = { workspace.Terrain }
	local function ground(x, z)
		return workspace:Raycast(Vector3.new(x, 400, z), Vector3.new(0, -800, 0), rp)
	end

	local placed = {} -- {x, z, r}
	local function free(x, z, r)
		for _, o in ipairs(placed) do
			if (o[1] - x) ^ 2 + (o[2] - z) ^ 2 < (o[3] + r) ^ 2 then return false end
		end
		return true
	end
	local cells = {}
	local function cellFor(x, z)
		local cx = math.clamp(math.floor((x + 600) / 200), 0, 5) * 200 - 500
		local cz = math.clamp(math.floor((z + 600) / 200), 0, 5) * 200 - 500
		local key = "Cell_" .. cx .. "_" .. cz
		if not cells[key] then
			local m = Instance.new("Model")
			m.Name = key
			cells[key] = m
		end
		return cells[key]
	end
	local counts = {}
	-- opts: r (footprint radius), solid, minCore, minRoute, maxSlope (normal.Y min), allowRock
	local tries = 0
	local function try(x, z, r, opts, build)
		tries += 1
		if tries % 400 == 0 then task.wait() end
		if math.abs(x) > 575 or math.abs(z) > 575 then return false end
		local dc = math.sqrt(x * x + z * z)
		if dc < (opts.minCore or 0) + r then return false end
		for _, s in ipairs(spawns) do
			if (s - Vector2.new(x, z)).Magnitude < 42 + r then return false end
		end
		if routeDist(x, z) < (opts.minRoute or 12) + r then return false end
		if not free(x, z, r * (opts.spacing or 1)) then return false end
		local hit = ground(x, z)
		if not hit then return false end
		if hit.Material == Enum.Material.Ground or hit.Material == Enum.Material.Mud then return false end
		if hit.Material == Enum.Material.Rock and not opts.allowRock then return false end
		if hit.Normal.Y < (opts.minNormal or 0.8) then return false end
		local cf = CFrame.new(hit.Position - Vector3.new(0, opts.sink or 0.2, 0)) * CFrame.Angles(0, rng:NextNumber(0, math.pi * 2), 0)
		local m = build(cf)
		m.Parent = cellFor(x, z)
		table.insert(placed, { x, z, r })
		counts[m.Name] = (counts[m.Name] or 0) + 1
		return true
	end

	local function forest(x, z) return math.noise(x / 170, z / 170, 0.37) end
	local function meadow(x, z) return math.noise(x / 90, z / 90, 4.1) end

	-- windmills + a small farm (hay, fences) far from the Core
	local farmSpots = {}
	for _, ang in ipairs({ 45, 225 }) do
		for _, rad in ipairs({ 430, 400, 460, 370 }) do
			local a = math.rad(ang)
			local x, z = math.cos(a) * rad, math.sin(a) * rad
			if try(x, z, 12, { solid = true, minNormal = 0.85, sink = 1.5 }, function(cf) return Props.Windmill(cf, 0.9, rng) end) then
				table.insert(farmSpots, Vector2.new(x, z))
				break
			end
		end
	end
	for _, f in ipairs(farmSpots) do
		for i = 1, 8 do
			local a = rng:NextNumber(0, math.pi * 2)
			local d = rng:NextNumber(18, 40)
			try(f.X + math.cos(a) * d, f.Y + math.sin(a) * d, 2.2, { solid = true, minNormal = 0.85, sink = 0.3 }, function(cf) return Props.HayBale(cf, rng:NextNumber(0.9, 1.15), rng) end)
		end
	end

	-- trees
	local variants = { "Oak", "Oak", "Oak", "BigOak", "Pine", "Pine", "Birch", "Blossom", "Autumn" }
	local nTrees, attempts = 0, 0
	while nTrees < 270 and attempts < 9000 do
		attempts += 1
		local x, z = rng:NextNumber(-575, 575), rng:NextNumber(-575, 575)
		local f = forest(x, z)
		local dc = math.sqrt(x * x + z * z)
		if f > 0.05 or rng:NextNumber() < 0.12 or dc > 500 then
			local v = variants[rng:NextInteger(1, #variants)]
			if dc > 480 and rng:NextNumber() < 0.6 then v = "Pine" end
			local s = rng:NextNumber(0.85, 1.3)
			local r = (v == "BigOak" and 6 or 3.8) * s
			if try(x, z, r, { solid = true, minCore = 118, minRoute = 12, minNormal = 0.78, sink = 0.6, spacing = 0.8 }, function(cf) return Props.Tree(v, cf, s, rng) end) then
				nTrees += 1
			end
		end
	end
	-- rocks (also on rocky slopes)
	local n = 0
	attempts = 0
	while n < 210 and attempts < 6000 do
		attempts += 1
		local x, z = rng:NextNumber(-575, 575), rng:NextNumber(-575, 575)
		local big = rng:NextNumber() < 0.15
		local s = big and rng:NextNumber(1.8, 2.8) or rng:NextNumber(0.7, 1.3)
		if try(x, z, 2.2 * s, { solid = true, minCore = 118, minRoute = 12, minNormal = 0.6, allowRock = true, sink = 0.3 * s }, function(cf) return Props.Rock(cf, s, rng) end) then n += 1 end
	end
	-- logs
	n, attempts = 0, 0
	while n < 18 and attempts < 1500 do
		attempts += 1
		local x, z = rng:NextNumber(-560, 560), rng:NextNumber(-560, 560)
		if forest(x, z) > 0 and try(x, z, 3.5, { solid = true, minCore = 118, minRoute = 12, minNormal = 0.85, sink = 0.2 }, function(cf) return Props.Log(cf, rng:NextNumber(0.9, 1.2), rng) end) then n += 1 end
	end
	-- bushes (non-collidable), near forests
	n, attempts = 0, 0
	while n < 170 and attempts < 6000 do
		attempts += 1
		local x, z = rng:NextNumber(-570, 570), rng:NextNumber(-570, 570)
		if forest(x, z) > -0.15 then
			local s = rng:NextNumber(0.8, 1.3)
			if try(x, z, 2 * s, { minCore = 112, minRoute = 7, minNormal = 0.75, sink = 0.3 }, function(cf) return Props.Bush(cf, s, rng) end) then n += 1 end
		end
	end
	-- mushrooms in forests
	n, attempts = 0, 0
	while n < 45 and attempts < 4000 do
		attempts += 1
		local x, z = rng:NextNumber(-570, 570), rng:NextNumber(-570, 570)
		if forest(x, z) > 0.1 and try(x, z, 1.6, { minCore = 112, minRoute = 6, minNormal = 0.8, sink = 0.1 }, function(cf) return Props.Mushrooms(cf, rng:NextNumber(0.9, 1.4), rng) end) then n += 1 end
	end
	-- flower patches in meadows (a few inside the flat area, outside the plaza)
	n, attempts = 0, 0
	while n < 85 and attempts < 6000 do
		attempts += 1
		local x, z = rng:NextNumber(-570, 570), rng:NextNumber(-570, 570)
		if meadow(x, z) > 0.0 and forest(x, z) < 0.15 then
			if try(x, z, 2.5, { minCore = 70, minRoute = 5, minNormal = 0.8, sink = 0 }, function(cf) return Props.Flowers(cf, rng:NextNumber(0.9, 1.2), rng) end) then n += 1 end
		end
	end
	-- wooden fences along the routes (both sides, 16 studs out), in stretches
	local fenceColor = Color3.fromRGB(156, 108, 68)
	local nf = 0
	for ri, r in ipairs(routes) do
		-- polyline arc length sampling every 9 studs
		local samples = {}
		local acc = 0
		local last = r[1]
		table.insert(samples, last)
		for i = 2, #r do
			local p = r[i]
			local seg = (p - last).Magnitude
			acc += seg
			if acc >= 9 then
				table.insert(samples, p)
				acc = 0
			end
			last = p
		end
		for _, side in ipairs({ -1, 1 }) do
			local fm
			local prev
			for i = 2, #samples - 1 do
				local p = samples[i]
				local dc = Vector2.new(p.X, p.Z).Magnitude
				local inStretch = (dc > 150 and dc < 230) or (dc > 300 and dc < 380)
				if inStretch then
					local dir = (samples[i + 1] - samples[i - 1]) * Vector3.new(1, 0, 1)
					local perp = dir.Unit:Cross(Vector3.yAxis) * side
					local q = p + perp * 16
					local hit = ground(q.X, q.Z)
					local ok = hit and routeDist(q.X, q.Z) >= 13.5 and free(q.X, q.Z, 1) and hit.Normal.Y > 0.8
					if ok then
						local gp = hit.Position - Vector3.new(0, 0.6, 0)
						if prev and (gp - prev).Magnitude < 14 then
							if not fm then
								fm = Instance.new("Model")
								fm.Name = "Fence"
								fm.Parent = cellFor(q.X, q.Z)
							end
							Props.FenceSegment(fm, prev, gp, fenceColor)
							nf += 1
						end
						prev = gp
					else
						prev, fm = nil, nil
					end
				else
					if fm and prev then
						Props.part(fm, "Post", Vector3.new(0.7, 3.6, 0.7), CFrame.new(prev + Vector3.new(0, 1.3, 0)), fenceColor)
					end
					prev, fm = nil, nil
				end
			end
		end
	end
	counts.FenceSegments = nf
	-- parent cells one by one
	for key, m in pairs(cells) do
		m.Parent = root
		task.wait()
	end
	local total = 0
	for _, d in ipairs(root:GetDescendants()) do if d:IsA("BasePart") then total += 1 end end
	counts.TotalParts = total
	return counts
end

return Decor
