-- LobbyPremium.Nature: soft stylized trees (round canopies + layered pines), bushes, rocks, flower clusters,
-- glowing mushrooms, grass tufts and fireflies on the lobby island, kept off paths, buildings and portals.
local Kit = require(script.Parent.Kit)
local rgb, part, cyl, ball, blob = Kit.rgb, Kit.part, Kit.cyl, Kit.ball, Kit.blob
local SM = Kit.SM
local WOOD = rgb(96, 66, 78)
local LEAF = { rgb(40, 100, 86), rgb(52, 120, 96), rgb(66, 140, 104), rgb(84, 156, 112) }
local PINE = { rgb(30, 74, 76), rgb(38, 90, 86), rgb(48, 106, 94) }
local FLOWERS = { rgb(255, 150, 200), rgb(255, 245, 250), rgb(255, 220, 110), rgb(190, 160, 255), rgb(140, 220, 255) }

local Nature = {}

function Nature.roundTree(parent, pos, s, rng)
	local m = Kit.model(parent, "Tree")
	local lean = CFrame.Angles(math.rad(rng:NextNumber(-5, 5)), 0, math.rad(rng:NextNumber(-5, 5)))
	local base = CFrame.new(pos) * CFrame.Angles(0, rng:NextNumber(0, 6.28), 0) * lean
	local th = 7 * s
	part(m, "Trunk", base * CFrame.new(0, th * 0.3, 0) * CFrame.Angles(0, 0, math.rad(90)), Vector3.new(th * 0.6, 1.9 * s, 1.9 * s), WOOD, SM, Enum.PartType.Cylinder)
	part(m, "Trunk2", base * CFrame.new(0, th * 0.8, 0) * CFrame.Angles(0, 0, math.rad(90)), Vector3.new(th * 0.5, 1.3 * s, 1.3 * s), WOOD, SM, Enum.PartType.Cylinder)
	part(m, "Branch", base * CFrame.new(0.9 * s, th * 0.75, 0) * CFrame.Angles(0, 0, math.rad(40)), Vector3.new(0.7 * s, 3 * s, 0.7 * s), WOOD, SM)
	local top = base * CFrame.new(0, th + 3 * s, 0)
	local d = 10 * s
	blob(m, "Canopy", top, Vector3.new(d, d * 0.8, d), LEAF[2], SM)
	for i = 1, rng:NextInteger(4, 6) do
		local a = rng:NextNumber(0, math.pi * 2)
		local r = d * rng:NextNumber(0.28, 0.4)
		local k = rng:NextNumber(0.5, 0.7)
		blob(m, "Canopy", top * CFrame.new(math.cos(a) * r, rng:NextNumber(-1.5, 1.2) * s, math.sin(a) * r), Vector3.new(d * k, d * k * 0.8, d * k), LEAF[rng:NextInteger(1, 3)], SM)
	end
	blob(m, "CanopyTop", top * CFrame.new(rng:NextNumber(-1, 1) * s, d * 0.32, rng:NextNumber(-1, 1) * s), Vector3.new(d * 0.55, d * 0.42, d * 0.55), LEAF[4], SM)
	return m
end

function Nature.pine(parent, pos, s, rng)
	local m = Kit.model(parent, "Pine")
	local base = CFrame.new(pos) * CFrame.Angles(0, rng:NextNumber(0, 6.28), 0)
	part(m, "Trunk", base * CFrame.new(0, 1.5 * s, 0) * CFrame.Angles(0, 0, math.rad(90)), Vector3.new(3 * s, 1.4 * s, 1.4 * s), WOOD, SM, Enum.PartType.Cylinder)
	local y = 2.2 * s
	local tiers = { { 11, 6 }, { 9, 5.4 }, { 7, 4.8 }, { 4.8, 4.2 } }
	for i, t in ipairs(tiers) do
		Kit.pyramid(m, "Tier", base * CFrame.new(0, y, 0) * CFrame.Angles(0, math.rad(45 * i), 0), t[1] * s, t[2] * s, PINE[math.min(i, 3)], SM)
		y += t[2] * s * 0.55
	end
	return m
end

function Nature.bush(parent, pos, s, rng, flowers)
	local m = Kit.model(parent, "Bush")
	for i = 1, rng:NextInteger(3, 5) do
		local a = rng:NextNumber(0, 6.28)
		local r = rng:NextNumber(0, 1.6) * s
		local k = rng:NextNumber(2.4, 3.6) * s
		blob(m, "Leaf", CFrame.new(pos + Vector3.new(math.cos(a) * r, k * 0.32, math.sin(a) * r)), Vector3.new(k, k * 0.8, k), LEAF[rng:NextInteger(1, 4)], SM)
	end
	if flowers then
		local col = FLOWERS[rng:NextInteger(1, #FLOWERS)]
		for i = 1, 6 do
			local a = rng:NextNumber(0, 6.28)
			local r = rng:NextNumber(0.6, 1.8) * s
			local f = ball(m, "Flower", pos + Vector3.new(math.cos(a) * r, rng:NextNumber(1.6, 2.6) * s, math.sin(a) * r), 0.45 * s, col, Enum.Material.Neon)
			f.CanCollide = false
			f.CastShadow = false
		end
	end
	return m
end

function Nature.rock(parent, pos, s, rng)
	local m = Kit.model(parent, "Rock")
	local col = rgb(112, 108, 142):Lerp(rgb(80, 78, 110), rng:NextNumber())
	blob(m, "Rock", CFrame.new(pos + Vector3.new(0, 1 * s, 0)) * CFrame.Angles(0, rng:NextNumber(0, 6.28), math.rad(rng:NextNumber(-8, 8))), Vector3.new(5 * s, 2.8 * s, 3.8 * s), col, Enum.Material.Slate)
	blob(m, "Rock", CFrame.new(pos + Vector3.new(2.4 * s, 0.5 * s, 1 * s)), Vector3.new(2.4 * s, 1.5 * s, 2 * s), col:Lerp(rgb(150, 145, 180), 0.2), Enum.Material.Slate)
	return m
end

function Nature.flowers(parent, pos, rng)
	local m = Kit.model(parent, "Flowers")
	local col = FLOWERS[rng:NextInteger(1, #FLOWERS)]
	for i = 1, rng:NextInteger(5, 8) do
		local p = pos + Vector3.new(rng:NextNumber(-1.6, 1.6), 0, rng:NextNumber(-1.6, 1.6))
		local h = rng:NextNumber(0.8, 1.6)
		local st = cyl(m, "Stem", p + Vector3.new(0, h / 2, 0), h, 0.15, rgb(60, 120, 80))
		st.CanCollide = false
		local f = ball(m, "Bloom", p + Vector3.new(0, h, 0), 0.55, col, Enum.Material.Neon)
		f.CanCollide = false
		f.CastShadow = false
	end
	return m
end

function Nature.mushrooms(parent, pos, rng)
	local m = Kit.model(parent, "Mushrooms")
	local col = ({ rgb(90, 220, 255), rgb(255, 120, 220), rgb(160, 255, 170) })[rng:NextInteger(1, 3)]
	for i = 1, rng:NextInteger(2, 4) do
		local p = pos + Vector3.new(rng:NextNumber(-1.5, 1.5), 0, rng:NextNumber(-1.5, 1.5))
		local h = rng:NextNumber(0.8, 1.8)
		local st = cyl(m, "Stem", p + Vector3.new(0, h / 2, 0), h, h * 0.35, rgb(225, 220, 240))
		st.CanCollide = false
		local cap = blob(m, "Cap", CFrame.new(p + Vector3.new(0, h, 0)), Vector3.new(h * 1.3, h * 0.6, h * 1.3), col, Enum.Material.Neon)
		cap.CanCollide = false
		cap.CastShadow = false
		if i == 1 then Kit.light(cap, col, 9, 0.8, false) end
	end
	return m
end

function Nature.tuft(parent, pos, rng)
	local m = Kit.model(parent, "Tuft")
	local col = rgb(70, 132, 100):Lerp(rgb(110, 170, 130), rng:NextNumber())
	for i = 1, 3 do
		local w = Instance.new("WedgePart")
		w.Name = "Blade"
		w.Anchored = true
		w.CanCollide = false
		w.CastShadow = false
		local h = rng:NextNumber(1.1, 2)
		w.Size = Vector3.new(0.15, h, rng:NextNumber(0.6, 1))
		w.CFrame = CFrame.new(pos + Vector3.new(rng:NextNumber(-0.4, 0.4), h / 2, rng:NextNumber(-0.4, 0.4)))
			* CFrame.Angles(0, rng:NextNumber(0, 6.28), math.rad(rng:NextNumber(-12, 12)))
		w.Color = col
		w.Material = SM
		w.Parent = m
	end
	return m
end

-- ---------------------------------------------------------------- placement
local EX_BOXES = {
	{ -164, -71, 1668, 1732 },   -- dice shop
	{ 77, 186, 1659, 1741 },     -- museum
	{ -60, 60, 1566, 1622 },     -- leaderboards
	{ -16, 16, 1756, 1812 },     -- spawn walk
}
local function blocked(p, pad)
	local rel = Vector3.new(p.X - Kit.CENTER.X, 0, p.Z - Kit.CENTER.Z)
	local r = rel.Magnitude
	if r < 86 + pad or r > 172 - pad then return true end
	for _, b in ipairs(EX_BOXES) do
		if p.X > b[1] - pad and p.X < b[2] + pad and p.Z > b[3] - pad and p.Z < b[4] + pad then return true end
	end
	-- 12 paths every 30 deg; portals at r 150 on the non-cardinal ones
	local ang = math.deg(math.atan2(rel.Z, rel.X)) % 360
	for k = 0, 11 do
		local deg = 30 * k
		local a = math.rad(deg)
		local dir = Vector3.new(math.cos(a), 0, math.sin(a))
		local along = rel:Dot(dir)
		local perp = (rel - dir * along).Magnitude
		local hw = (deg % 90 == 0) and 9 or 7
		if along > 0 and perp < hw + 3 + pad then return true end
		if deg % 90 ~= 0 then
			local portal = Kit.CENTER + dir * 150
			if (Vector3.new(p.X, 0, p.Z) - Vector3.new(portal.X, 0, portal.Z)).Magnitude < 26 + pad then return true end
		end
	end
	return false
end
Nature.blocked = blocked

local function scatter(rng, count, pad, rMin, rMax, fn)
	local placed, tries = 0, 0
	while placed < count and tries < count * 40 do
		tries += 1
		local a = rng:NextNumber(0, math.pi * 2)
		local r = math.sqrt(rng:NextNumber(rMin * rMin, rMax * rMax))
		local p = Kit.CENTER + Vector3.new(math.cos(a) * r, 60, math.sin(a) * r)
		if not blocked(p, pad) then
			fn(p)
			placed += 1
		end
	end
	return placed
end

return function()
	local lobby = workspace.Lobby
	local old = lobby:FindFirstChild("Nature")
	if old then old:Destroy() end
	local root = Kit.model(lobby, "Nature")
	local rng = Random.new(2024)
	local trees = Kit.model(root, "Trees")
	-- forest belt near the edge (mostly pines), round trees further in
	scatter(rng, 46, 4, 150, 170, function(p)
		if rng:NextNumber() < 0.6 then Nature.pine(trees, p, rng:NextNumber(1.0, 1.6), rng)
		else Nature.roundTree(trees, p, rng:NextNumber(1.0, 1.4), rng) end
	end)
	task.wait()
	scatter(rng, 18, 5, 95, 148, function(p)
		if rng:NextNumber() < 0.65 then Nature.roundTree(trees, p, rng:NextNumber(0.8, 1.15), rng)
		else Nature.pine(trees, p, rng:NextNumber(0.8, 1.1), rng) end
	end)
	task.wait()
	local small = Kit.model(root, "Small")
	scatter(rng, 70, 1.5, 88, 170, function(p) Nature.bush(small, p, rng:NextNumber(0.8, 1.3), rng, rng:NextNumber() < 0.45) end)
	scatter(rng, 26, 2, 90, 170, function(p) Nature.rock(small, p, rng:NextNumber(0.7, 1.5), rng) end)
	scatter(rng, 50, 0.5, 87, 168, function(p) Nature.flowers(small, p, rng) end)
	scatter(rng, 22, 1, 100, 170, function(p) Nature.mushrooms(small, p, rng) end)
	task.wait()
	local grass = Kit.model(root, "Grass")
	scatter(rng, 320, 0, 86, 172, function(p) Nature.tuft(grass, p, rng) end)
	task.wait()
	-- fireflies
	local ff = Kit.model(root, "Fireflies")
	scatter(rng, 18, 0, 90, 165, function(p)
		local src = part(ff, "Fireflies", CFrame.new(p + Vector3.new(0, 4, 0)), Vector3.new(14, 5, 14), rgb(255, 230, 120))
		src.Transparency = 1
		src.CanCollide = false
		src.CanQuery = false
		local e = Instance.new("ParticleEmitter")
		e.Texture = "rbxasset://textures/particles/sparkles_main.dds"
		e.Rate = 2
		e.Lifetime = NumberRange.new(3, 5)
		e.Speed = NumberRange.new(0.2, 0.8)
		e.SpreadAngle = Vector2.new(180, 180)
		e.LightEmission = 1
		e.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(0.3, 0.35), NumberSequenceKeypoint.new(1, 0) })
		e.Color = ColorSequence.new(rgb(255, 235, 140))
		e.Shape = Enum.ParticleEmitterShape.Box
		e.Parent = src
	end)
	-- ground colour that suits the dusk palette
	local g = lobby.Island:FindFirstChild("Grass")
	if g then g.Color = rgb(58, 112, 86) g.Material = Enum.Material.Grass end
	return #root:GetDescendants()
end
