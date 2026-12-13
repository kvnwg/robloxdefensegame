-- ArtKit.Place (edit-time): hand placement of kit models into workspace.Map.Decor.Cell_x_z (200-stud cells).
-- Each call places one prop at explicit coordinates, on the terrain, and refuses collidable props in a lane
-- (closer than LaneClear + Radius to an enemy route) or inside the buildable flat radius.
--   local P = require(fresh clone); P.Init("Grasslands")
--   P.put("Oak1", x, z, {yaw=deg, s=scale, tilt=deg, sink=studs, group="Vignette name"})
local SS = game:GetService("ServerStorage")
local Place = {}
Place.LaneClear = 14     -- lane half width (8) + 4 + margin
Place.FlatRadius = 110
local kit, routes, rp, groups = nil, {}, nil, {}
Place.Skipped = {}

function Place.Init(world)
	kit = SS.ArtKit[world]
	routes = {}
	local store = SS:FindFirstChild("_ArtRoutes")
	if store then
		Place.Routes = {}
		for name, s in pairs(store:GetAttributes()) do
			local pts = {}
			for x, y, z in s:gmatch("([%-%d%.]+),([%-%d%.]+),([%-%d%.]+)") do
				table.insert(pts, Vector2.new(tonumber(x), tonumber(z)))
			end
			table.insert(routes, pts)
			Place.Routes[name] = pts
		end
	end
	rp = RaycastParams.new()
	rp.FilterType = Enum.RaycastFilterType.Include
	rp.FilterDescendantsInstances = { workspace.Terrain, workspace.Map:FindFirstChild("Plaza") }
	groups = {}
	table.clear(Place.Skipped)
end

-- distance from (x, z) to the nearest enemy route segment
function Place.routeDist(x, z)
	local q, best = Vector2.new(x, z), math.huge
	for _, pts in ipairs(routes) do
		for i = 1, #pts - 1 do
			local a, b = pts[i], pts[i + 1]
			local ab = b - a
			local t = ab.Magnitude > 0 and math.clamp((q - a):Dot(ab) / ab:Dot(ab), 0, 1) or 0
			local d = (a + ab * t - q).Magnitude
			if d < best then best = d end
		end
	end
	return best
end

-- point on a spawn's route at radial distance r from the map centre, offset sideways by off
-- (positive = to the right when walking from the centre outwards). Returns x, z, tangent yaw (deg).
function Place.lane(spawnName, r, off)
	local pts = Place.Routes[spawnName]
	for i = 1, #pts - 1 do
		local a, b = pts[i], pts[i + 1]
		if (a.Magnitude - r) * (b.Magnitude - r) <= 0 and a.Magnitude ~= b.Magnitude then
			local t = (r - a.Magnitude) / (b.Magnitude - a.Magnitude)
			-- smooth the tangent over a few points
			local p0, p1 = pts[math.max(1, i - 3)], pts[math.min(#pts, i + 4)]
			local dir = (p0 - p1).Unit -- outward (routes run gate -> centre)
			local right = Vector2.new(-dir.Y, dir.X)
			local p = a:Lerp(b, t) + right * (off or 0)
			return p.X, p.Y, math.deg(math.atan2(-dir.Y, dir.X)), dir, right
		end
	end
	return nil
end

function Place.ground(x, z)
	local hit = workspace:Raycast(Vector3.new(x, 600, z), Vector3.new(0, -1200, 0), rp)
	return hit and hit.Position or Vector3.new(x, 0, z), hit and hit.Normal or Vector3.yAxis, hit and hit.Material
end

function Place.cell(x, z)
	local cx = math.clamp(math.floor((x + 600) / 200), 0, 5) * 200 - 500
	local cz = math.clamp(math.floor((z + 600) / 200), 0, 5) * 200 - 500
	local key = "Cell_" .. cx .. "_" .. cz
	local decor = workspace.Map.Decor
	local m = decor:FindFirstChild(key)
	if not m then
		m = Instance.new("Model")
		m.Name = key
		m.Parent = decor
	end
	return m
end

-- o: yaw (deg), s (scale), tilt (deg, random lean amount), sink (studs), y (absolute height), group (vignette)
function Place.put(name, x, z, o)
	o = o or {}
	local src = kit:FindFirstChild(name)
	assert(src, "no kit model " .. name)
	local s = o.s or 1
	local r = (o.r or src:GetAttribute("Radius") or 1) * s
	if src:GetAttribute("Solid") and not o.force then
		local rd = Place.routeDist(x, z)
		if rd < Place.LaneClear + r then
			table.insert(Place.Skipped, ("%s @%d,%d lane %.0f"):format(name, x, z, rd))
			return nil
		end
		if math.sqrt(x * x + z * z) < Place.FlatRadius + r * 0.5 then
			table.insert(Place.Skipped, ("%s @%d,%d in build area"):format(name, x, z))
			return nil
		end
	end
	local pos = Place.ground(x, z)
	local y = o.y or (pos.Y - (o.sink or 0.15))
	local c = src:Clone()
	if s ~= 1 then c:ScaleTo(s) end
	local tilt = o.tilt or 0
	local seed = math.floor(x * 7 + z * 13)
	local rng = Random.new(seed)
	local cf = CFrame.new(x, y, z) * CFrame.Angles(0, math.rad(o.yaw or rng:NextNumber(0, 360)), 0)
		* CFrame.Angles(math.rad(rng:NextNumber(-tilt, tilt)), 0, math.rad(rng:NextNumber(-tilt, tilt)))
	c:PivotTo(cf)
	local parent = Place.cell(x, z)
	if o.group then
		local key = parent.Name .. "/" .. o.group
		local g = groups[key] or parent:FindFirstChild(o.group)
		if not g then
			g = Instance.new("Model")
			g.Name = o.group
			g.Parent = parent
		end
		groups[key] = g
		parent = g
	end
	c.Parent = parent
	return c
end

-- a run of fence sections from a to b (Vector2 x,z), posts closing the ends
function Place.fence(a, b, o)
	o = o or {}
	local d = b - a
	local n = math.max(1, math.floor(d.Magnitude / 8 + 0.5))
	local yaw = math.deg(math.atan2(-d.Y, d.X))
	local out = {}
	for i = 0, n - 1 do
		local p = a + d * ((i + 0.5) / n)
		local c = Place.put("Fence", p.X, p.Y, { yaw = yaw + (i % 2 == 0 and 2 or -2), group = o.group, s = d.Magnitude / n / 8, sink = 0.3, r = 1 })
		if c then table.insert(out, c) end
	end
	return out
end

-- tilts every fence section so both posts stand on the ground (follows slopes)
function Place.settleFences(root)
	local n = 0
	for _, m in ipairs((root or workspace.Map.Decor):GetDescendants()) do
		if m:IsA("Model") and m.Name == "Fence" and m.PrimaryPart then
			local cf = m:GetPivot()
			local half = 4 * m:GetScale()
			local ax = cf.RightVector * Vector3.new(1, 0, 1)
			if ax.Magnitude > 0.01 then
				ax = ax.Unit
				local a = Place.ground(cf.X - ax.X * half, cf.Z - ax.Z * half)
				local b = Place.ground(cf.X + ax.X * half, cf.Z + ax.Z * half)
				local a3 = Vector3.new(cf.X - ax.X * half, a.Y - 0.3, cf.Z - ax.Z * half)
				local b3 = Vector3.new(cf.X + ax.X * half, b.Y - 0.3, cf.Z + ax.Z * half)
				local mid = (a3 + b3) / 2
				m:PivotTo(CFrame.lookAt(mid, b3) * CFrame.Angles(0, math.rad(90), 0))
				n += 1
			end
		end
	end
	return n
end

function Place.count(inst)
	local n = 0
	for _, d in ipairs((inst or workspace.Map.Decor):GetDescendants()) do
		if d:IsA("BasePart") then n += 1 end
	end
	return n
end

return Place
