-- LobbyPremium.Cove: encloses the lobby in a ring of tall chunky cliffs (inner ring + taller outer ring for depth),
-- with pines on the ledges, glowing crystal clusters, two waterfalls with pools, and an invisible boundary.
-- (lobby-luxury: smooth plastic everywhere; the realistic Slate/Snow textures looked dated next to the stylized props)
local Kit = require(script.Parent.Kit)
local rgb, part, SM = Kit.rgb, Kit.part, Kit.SM
local ROCK = { rgb(86, 82, 118), rgb(100, 96, 134), rgb(116, 110, 150), rgb(72, 68, 100) }
local MOSS = rgb(58, 108, 88)
local GROUND = 60

local function rockCol(rng, dark)
	return ROCK[rng:NextInteger(1, #ROCK)]:Lerp(rgb(40, 38, 60), dark or 0)
end

-- one mountain: 2-3 overlapping faceted pyramids (rotated so facets differ), snow cap, a cliff slab at the foot
-- night-toned peaks (lobby-luxury): bright white caps competed with the attractions; dark backdrop = depth
local SNOW = rgb(150, 160, 214)
local function column(parent, deg, r, height, width, rng, treeFn)
	local a = math.rad(deg)
	local base = Kit.CENTER + Vector3.new(math.cos(a) * r, GROUND - 4, math.sin(a) * r)
	local face = CFrame.lookAt(base, Vector3.new(Kit.CENTER.X, base.Y, Kit.CENTER.Z))
	local peaks = rng:NextInteger(2, 3)
	local top = 0
	for i = 1, peaks do
		local w = width * rng:NextNumber(0.7, 1.15)
		local h = height * rng:NextNumber(0.6, 1)
		local cf = face * CFrame.new(rng:NextNumber(-width * 0.35, width * 0.35), 0, rng:NextNumber(0, width * 0.3)) * CFrame.Angles(0, math.rad(rng:NextNumber(0, 90)), 0)
		local col = rockCol(rng, 0.05):Lerp(rgb(40, 40, 76), 0.55)
		Kit.pyramid(parent, "Mountain", cf, w, h, col, SM)
		-- snow cap: same apex, top 28%
		local k = rng:NextNumber(0.24, 0.32)
		Kit.pyramid(parent, "SnowCap", cf * CFrame.new(0, h * (1 - k) + 0.3, 0), w * k + 0.6, h * k, SNOW, SM)
		top = math.max(top, h)
	end
	-- cliff slab + moss at the foot facing the plaza
	local slab = face * CFrame.new(rng:NextNumber(-4, 4), 7, -width * 0.25) * CFrame.Angles(math.rad(rng:NextNumber(-6, 6)), math.rad(rng:NextNumber(-25, 25)), 0)
	local col = rockCol(rng, 0.2)
	part(parent, "Cliff", slab, Vector3.new(width * 0.7, 16, 10), col, SM)
	part(parent, "CliffCap", slab * CFrame.new(0, 8.25, 0), Vector3.new(width * 0.7 - 1.6, 0.5, 8.4), col:Lerp(rgb(170, 165, 210), 0.25), SM)
	Kit.blob(parent, "MossCap", slab * CFrame.new(0, 8.6, 0), Vector3.new(width * 0.5, 2.4, 7), MOSS, SM)
	if treeFn and rng:NextNumber() < 0.6 then
		treeFn((slab * CFrame.new(rng:NextNumber(-width * 0.2, width * 0.2), 8.5, 0)).Position)
	end
	return top
end

return function()
	local lobby = workspace.Lobby
	local old = lobby:FindFirstChild("Cove")
	if old then old:Destroy() end
	local root = Kit.model(lobby, "Cove")
	local rng = Random.new(77)
	local Nature = require(script.Parent.Nature)
	local pines = Kit.model(root, "LedgePines")
	local function ledgePine(pos)
		local m = require(script.Parent.Nature)
		-- Nature module returns the build function; use a simple local pine instead
		local t = Kit.model(pines, "Pine")
		local tiers = { { 7, 5 }, { 5.6, 4.4 }, { 4, 3.8 } }
		local y = pos.Y + 1.5
		Kit.part(t, "Trunk", CFrame.new(pos + Vector3.new(0, 1, 0)), Vector3.new(1, 2, 1), rgb(96, 66, 78), SM)
		for i, ti in ipairs(tiers) do
			Kit.pyramid(t, "Tier", CFrame.new(pos.X, y, pos.Z) * CFrame.Angles(0, math.rad(45 * i), 0), ti[1], ti[2], rgb(34, 82, 80):Lerp(rgb(50, 106, 94), i / 3), SM)
			y += ti[2] * 0.55
		end
	end
	-- inner ring
	local inner = Kit.model(root, "InnerCliffs")
	local deg = 0
	while deg < 360 do
		local step = rng:NextNumber(8, 11)
		column(inner, deg, rng:NextNumber(192, 200), rng:NextNumber(60, 100), rng:NextNumber(40, 55), rng, ledgePine)
		deg += step
		if math.floor(deg) % 60 < 7 then task.wait() end
	end
	-- outer ring: taller, further out, fades into the atmosphere
	local outer = Kit.model(root, "OuterCliffs")
	deg = rng:NextNumber(0, 5)
	while deg < 360 do
		local step = rng:NextNumber(11, 15)
		column(outer, deg, rng:NextNumber(240, 262), rng:NextNumber(120, 180), rng:NextNumber(70, 90), rng, nil)
		deg += step
	end
	task.wait()
	-- rubble boulders along the cliff feet (soft transition into the grass)
	local rubble = Kit.model(root, "Rubble")
	for i = 1, 90 do
		local d = rng:NextNumber(0, 360)
		local a = math.rad(d)
		local r = rng:NextNumber(174, 184)
		local p = Kit.CENTER + Vector3.new(math.cos(a) * r, GROUND, math.sin(a) * r)
		local k = rng:NextNumber(4, 10)
		Kit.blob(rubble, "Boulder", CFrame.new(p) * CFrame.Angles(0, rng:NextNumber(0, 6.28), math.rad(rng:NextNumber(-10, 10))),
			Vector3.new(k * 1.3, k * 0.8, k), rockCol(rng, 0.1), SM)
		if rng:NextNumber() < 0.4 then
			Kit.blob(rubble, "Moss", CFrame.new(p + Vector3.new(0, k * 0.35, 0)), Vector3.new(k, k * 0.3, k * 0.8), MOSS, SM)
		end
	end
	-- glowing crystal clusters at the cliff feet
	local crystals = Kit.model(root, "Crystals")
	for i = 1, 14 do
		local d = rng:NextNumber(0, 360)
		local a = math.rad(d)
		local base = Kit.CENTER + Vector3.new(math.cos(a) * 177, GROUND, math.sin(a) * 177)
		local col = ({ rgb(120, 210, 255), rgb(200, 140, 255), rgb(130, 255, 200) })[rng:NextInteger(1, 3)]
		for k = 1, rng:NextInteger(3, 5) do
			local len = rng:NextNumber(3, 7)
			local dir = (Vector3.new(0, 1, 0) + Vector3.new(rng:NextNumber(-0.5, 0.5), 0, rng:NextNumber(-0.5, 0.5))).Unit
			local cf = CFrame.lookAt(base + Vector3.new(rng:NextNumber(-2, 2), 0, rng:NextNumber(-2, 2)), base + dir * 10) * CFrame.Angles(-math.pi / 2, 0, 0)
			local body = part(crystals, "Crystal", cf * CFrame.new(0, len * 0.35, 0), Vector3.new(1.4, len * 0.7, 1.4), col, Enum.Material.Glass)
			body.Transparency = 0.15
			local tip = Kit.pyramid(crystals, "Tip", cf * CFrame.new(0, len * 0.7, 0), 1.4, len * 0.4, col, Enum.Material.Glass)
			local core = part(crystals, "Core", cf * CFrame.new(0, len * 0.35, 0), Vector3.new(0.5, len * 0.6, 0.5), col, Enum.Material.Neon)
			core.CastShadow = false
			if k == 1 then Kit.light(core, col, 16, 1.2, false) end
		end
	end
	-- waterfalls (behind the gaps between portals) with pools
	local falls = Kit.model(root, "Waterfalls")
	for _, d in ipairs({ 135, 225, 315 }) do
		local a = math.rad(d)
		local top = Kit.CENTER + Vector3.new(math.cos(a) * 184, GROUND + 62, math.sin(a) * 184)
		local bottom = Kit.CENTER + Vector3.new(math.cos(a) * 176, GROUND + 0.5, math.sin(a) * 176)
		local face = CFrame.lookAt(top, Vector3.new(Kit.CENTER.X, top.Y, Kit.CENTER.Z))
		local sheet = part(falls, "Fall", CFrame.lookAt((top + bottom) / 2, Vector3.new(Kit.CENTER.X, (top.Y + bottom.Y) / 2, Kit.CENTER.Z)) * CFrame.Angles(math.rad(-7), 0, 0),
			Vector3.new(9, (top - bottom).Magnitude, 1), rgb(120, 200, 255), Enum.Material.Glass)
		sheet.Transparency = 0.35
		sheet.CanCollide = false
		local glow = part(falls, "FallGlow", sheet.CFrame * CFrame.new(0, 0, 0.6), Vector3.new(7, sheet.Size.Y, 0.2), rgb(80, 170, 255), Enum.Material.Neon)
		glow.Transparency = 0.55
		glow.CanCollide = false
		local e = Instance.new("ParticleEmitter")
		e.Texture = "rbxasset://textures/particles/smoke_main.dds"
		e.Rate = 30
		e.Lifetime = NumberRange.new(2.4, 2.8)
		e.Speed = NumberRange.new(4, 6)
		e.Acceleration = Vector3.new(0, -12, 0)
		e.EmissionDirection = Enum.NormalId.Bottom
		e.LightEmission = 0.5
		e.Transparency = NumberSequence.new(0.5, 1)
		e.Size = NumberSequence.new(2, 4)
		e.Color = ColorSequence.new(rgb(170, 220, 255))
		e.Shape = Enum.ParticleEmitterShape.Box
		local src = part(falls, "FallTop", face * CFrame.new(0, 0, -2), Vector3.new(9, 1, 2), rgb(120, 200, 255))
		src.Transparency = 1
		src.CanCollide = false
		e.Parent = src
		local pool = Kit.part(falls, "Pool", CFrame.new(bottom) * CFrame.Angles(0, 0, math.rad(90)), Vector3.new(0.6, 18, 18), rgb(70, 170, 255), Enum.Material.Glass, Enum.PartType.Cylinder)
		pool.Transparency = 0.3
		Kit.light(pool, rgb(80, 170, 255), 20, 1.2, false)
		local mist = e:Clone()
		mist.Rate = 10
		mist.Speed = NumberRange.new(1, 2)
		mist.Acceleration = Vector3.new(0, 1, 0)
		mist.EmissionDirection = Enum.NormalId.Top
		mist.Size = NumberSequence.new(4, 8)
		mist.Transparency = NumberSequence.new(0.7, 1)
		mist.Parent = pool
	end
	-- the old low edge walls are no longer needed visually; keep the invisible barrier, hide the low wall
	local edge = lobby:FindFirstChild("Edge")
	if edge then
		for _, p in ipairs(edge:GetChildren()) do
			if p.Name == "Wall" then p.Transparency = 1 p.CanCollide = false end
		end
	end
	return #root:GetDescendants()
end
