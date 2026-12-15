-- LavaRivers (Volcano): glowing lava rivers across the land between the build area and the edge.
-- They move to new places at the start of every wave. Standing on one burns players and placed things.
-- cfg (Worlds.<w>.Mechanics.LavaRivers): Count, Width (the burning width), PlayerDamagePerSecond,
-- StructureDamagePerSecond, optional MinR/MaxR (chord midpoints), MinLen/MaxLen, MaxRise (the most the ground may
-- rise and fall along a river: lava doesn't run over hills) and Avoid = { { Deg, R, Radius } } (the map's scenes).
local Players = game:GetService("Players")
local RunState = game:GetService("ReplicatedStorage"):WaitForChild("RunState")
local Impacts = require(script.Parent.Impacts)
local LavaRivers = {}
local cfg, conn
local strips = {} -- { {A, B, Parts} }

-- the look matches the map's lava lake: a red-orange body, a broken brighter seam, dark crust banks
local LAVA = Color3.fromRGB(214, 74, 26)
local SEAM = Color3.fromRGB(240, 106, 32) -- close to the body: a bright yellow seam read as lane markings
local CRUST = Color3.fromRGB(42, 30, 30)
local LIGHT = Color3.fromRGB(255, 128, 52)

local function clear()
	for _, s in ipairs(strips) do for _, p in ipairs(s.Parts) do p:Destroy() end end
	table.clear(strips)
end

local function deco(parts, cf, size, color, mat)
	local p = Instance.new("Part")
	p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch = true, false, false, false
	p.CastShadow = false
	p.Material = mat or Enum.Material.Neon
	p.Color = color
	p.Size = size
	p.CFrame = cf
	p.Parent = Impacts.Folder()
	table.insert(parts, p)
	return p
end

local function avoidCircles()
	local out = {}
	for _, a in ipairs(cfg.Avoid or {}) do
		local r = math.rad(a[1])
		table.insert(out, { Vector3.new(math.cos(r) * a[2], 0, math.sin(r) * a[2]), a[3] })
	end
	return out
end

-- distance from point p to segment ab (flat)
local function segDist(p, a, b)
	local ab = b - a
	local t = math.clamp((p - a):Dot(ab) / ab:Dot(ab), 0, 1)
	return (a + ab * t - p).Magnitude
end

local function pick(rng, avoid)
	local minR, maxR = cfg.MinR or 180, cfg.MaxR or 380
	local minL, maxL = cfg.MinLen or 120, cfg.MaxLen or 220
	for _ = 1, 60 do
		local a = rng:NextNumber(0, math.pi * 2)
		local r = rng:NextNumber(minR, maxR)
		local mid = Vector3.new(math.cos(a) * r, 0, math.sin(a) * r)
		-- a chord, turned a little off the tangent so the rivers don't all run round the map
		local t = a + math.pi / 2 + rng:NextNumber(-0.5, 0.5)
		local dir = Vector3.new(math.cos(t), 0, math.sin(t))
		local len = rng:NextNumber(minL, maxL)
		local A, B = mid - dir * len / 2, mid + dir * len / 2
		local ok = true
		for _, c in ipairs(avoid) do
			if segDist(c[1], A, B) < c[2] + cfg.Width then ok = false break end
		end
		if ok then
			local lo, hi = math.huge, -math.huge
			for k = 0, 12 do
				local q = A:Lerp(B, k / 12)
				local y = Impacts.GroundAt(q.X, q.Z).Y
				lo, hi = math.min(lo, y), math.max(hi, y)
			end
			if hi - lo > (cfg.MaxRise or 16) then ok = false end
		end
		if ok then
			for _, s in ipairs(strips) do
				-- keep rivers apart: sample this one against the others
				for k = 0, 8 do
					if segDist(A:Lerp(B, k / 8), s.A, s.B) < 50 then ok = false break end
				end
				if not ok then break end
			end
		end
		if ok then return A, B end
	end
	return nil
end

local function build()
	clear()
	local rng = Random.new()
	local avoid = avoidCircles()
	local W = cfg.Width
	for _ = 1, cfg.Count do
		local A, B = pick(rng, avoid)
		if A then
			local parts = {}
			local steps = math.ceil((B - A).Magnitude / 6)
			for i = 0, steps - 1 do
				local p0 = A:Lerp(B, i / steps)
				local p1 = A:Lerp(B, (i + 1) / steps)
				local g0, g1 = Impacts.GroundAt(p0.X, p0.Z), Impacts.GroundAt(p1.X, p1.Z)
				-- the ends taper (the burning width is the full Width everywhere)
				local edge = math.min(i + 1, steps - i)
				local w = (edge == 1) and W * 0.55 or ((edge == 2) and W * 0.8 or W)
				local len = (g1 - g0).Magnitude + 1
				-- a thick body sunk into the ground, so short dips and bumps don't leave it floating
				local cf = CFrame.lookAt((g0 + g1) / 2 + Vector3.new(0, -0.35, 0), g1 + Vector3.new(0, -0.35, 0))
				deco(parts, cf, Vector3.new(w, 1.6, len), LAVA)
				-- a broken seam of brighter lava wandering down the middle
				if i % 4 ~= 3 then
					local off = math.sin(i * 0.7) * 0.14
					deco(parts, cf * CFrame.new(off * w, 0.08, 0), Vector3.new(w * 0.26, 1.6, len + 0.4), SEAM)
				end
				-- dark crust banks
				for _, side in ipairs({ -1, 1 }) do
					deco(parts, cf * CFrame.new(side * (w / 2 + 0.6), 0.45, 0) * CFrame.Angles(0, 0, math.rad(side * 10)),
						Vector3.new(2.2, 1.6, len + 0.6), CRUST, Enum.Material.SmoothPlastic)
				end
				-- a light and a few embers every third segment
				if i % 6 == 2 then
					local src = deco(parts, cf * CFrame.new(0, 2.4, 0), Vector3.new(w, 0.4, len), LAVA, Enum.Material.SmoothPlastic)
					src.Transparency = 1
					local l = Instance.new("PointLight")
					l.Color, l.Range, l.Brightness, l.Shadows = LIGHT, 20, 1.3, false
					l.Parent = src
					local e = Instance.new("ParticleEmitter")
					e.Texture = "rbxasset://textures/particles/sparkles_main.dds"
					e.Rate = 3
					e.Lifetime = NumberRange.new(1.4, 2.6)
					e.Speed = NumberRange.new(2, 4)
					e.SpreadAngle = Vector2.new(20, 20)
					e.LightEmission = 1
					e.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.3), NumberSequenceKeypoint.new(1, 0) })
					e.Color = ColorSequence.new(Color3.fromRGB(255, 184, 80))
					e.Shape = Enum.ParticleEmitterShape.Box
					e.ShapeStyle = Enum.ParticleEmitterShapeStyle.Volume
					e.Parent = src
				end
			end
			table.insert(strips, { A = A, B = B, Parts = parts })
		end
	end
end

local function onLava(pos)
	for _, s in ipairs(strips) do
		local flat = Vector3.new(pos.X, 0, pos.Z)
		if segDist(flat, s.A, s.B) <= cfg.Width / 2 then return true end
	end
	return false
end
LavaRivers.OnLava = onLava

function LavaRivers.Start(c)
	cfg = c
	build()
	conn = RunState:GetAttributeChangedSignal("Wave"):Connect(function() if cfg then build() end end)
end

function LavaRivers.Stop()
	cfg = nil
	if conn then conn:Disconnect() conn = nil end
	clear()
end

function LavaRivers.Tick(dt)
	if not cfg then return end
	local weather = require(script.Parent.Parent.WeatherService)
	for _, p in ipairs(Players:GetPlayers()) do
		local root = p.Character and p.Character:FindFirstChild("HumanoidRootPart")
		if root and onLava(root.Position) then weather:HurtPlayer(p, cfg.PlayerDamagePerSecond * dt) end
	end
	local PlacementService = require(script.Parent.Parent.PlacementService)
	for _, obj in pairs(PlacementService:GetAll()) do
		if obj.Host == nil and onLava(obj.CFrame.Position) then
			PlacementService:Damage(obj, obj.MaxHealth * cfg.StructureDamagePerSecond * dt)
		end
	end
end

return LavaRivers
