-- GrasslandsProps (edit-time map tool): chunky low-poly prop builders for the Grasslands decor.
-- Every builder: Props.<Kind>(groundCFrame, scale, rng) -> Model (anchored parts, origin at ground level).
-- Collidable: trunks, rocks, fences, hay, logs, windmills. Leaves/bushes/flowers/mushrooms: no collide/query.
local Props = {}

local SMOOTH = Enum.Material.SmoothPlastic

local function part(model, name, size, cf, color, opts)
	opts = opts or {}
	local p = Instance.new(opts.Class or "Part")
	p.Name = name
	p.Size = size
	p.CFrame = cf
	p.Color = color
	p.Material = opts.Material or SMOOTH
	p.Anchored = true
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	if opts.Shape then p.Shape = opts.Shape end
	if opts.Solid == false then
		p.CanCollide = false
		p.CanQuery = false
		p.CanTouch = false
	end
	if opts.NoShadow or size.Magnitude < 3 then p.CastShadow = false end
	p.Parent = model
	return p
end
Props.part = part

local function pick(rng, list) return list[rng:NextInteger(1, #list)] end
local function jitter(rng, c, amt)
	local h, s, v = c:ToHSV()
	return Color3.fromHSV((h + rng:NextNumber(-amt, amt) * 0.15) % 1, math.clamp(s + rng:NextNumber(-amt, amt), 0, 1), math.clamp(v + rng:NextNumber(-amt, amt), 0, 1))
end
local function rot(rng, deg) return CFrame.Angles(math.rad(rng:NextNumber(-deg, deg)), math.rad(rng:NextNumber(0, 360)), math.rad(rng:NextNumber(-deg, deg))) end

Props.Palette = {
	Leaf = { Color3.fromRGB(98, 196, 72), Color3.fromRGB(76, 176, 64), Color3.fromRGB(126, 212, 84), Color3.fromRGB(64, 160, 70), Color3.fromRGB(146, 218, 88) },
	Pine = { Color3.fromRGB(46, 140, 92), Color3.fromRGB(58, 160, 98), Color3.fromRGB(40, 124, 86) },
	Blossom = { Color3.fromRGB(255, 160, 200), Color3.fromRGB(245, 128, 178), Color3.fromRGB(255, 190, 216) },
	Autumn = { Color3.fromRGB(255, 168, 56), Color3.fromRGB(240, 118, 48), Color3.fromRGB(255, 204, 78) },
	Trunk = { Color3.fromRGB(122, 84, 56), Color3.fromRGB(106, 72, 50), Color3.fromRGB(134, 94, 62) },
	Rock = { Color3.fromRGB(140, 146, 162), Color3.fromRGB(122, 128, 144), Color3.fromRGB(158, 160, 172), Color3.fromRGB(132, 130, 142) },
	Moss = { Color3.fromRGB(110, 180, 70), Color3.fromRGB(90, 160, 66) },
	Flower = { Color3.fromRGB(255, 92, 132), Color3.fromRGB(255, 214, 64), Color3.fromRGB(250, 250, 255), Color3.fromRGB(172, 116, 255), Color3.fromRGB(255, 140, 60), Color3.fromRGB(96, 176, 255) },
}
local PAL = Props.Palette

local function newModel(name, cf)
	local m = Instance.new("Model")
	m.Name = name
	m.WorldPivot = cf
	return m
end

-- trunk: two blocks 45 deg apart (octagonal prism) + 3 root wedges
local function trunk(m, cf, w, h, color, rng)
	part(m, "Trunk", Vector3.new(w, h + 1, w), cf * CFrame.new(0, h / 2 - 0.5, 0), color)
	part(m, "Trunk", Vector3.new(w, h + 1, w), cf * CFrame.new(0, h / 2 - 0.5, 0) * CFrame.Angles(0, math.rad(45), 0), color)
	local a0 = rng:NextNumber(0, 120)
	for i = 0, 2 do
		local a = math.rad(a0 + i * 120)
		local rc = cf * CFrame.Angles(0, a, 0) * CFrame.new(0, 0.35 * w, -w * 0.75)
		part(m, "Root", Vector3.new(w * 0.45, w * 0.9, w * 0.9), rc * CFrame.Angles(0, math.pi, 0), color:Lerp(Color3.new(0, 0, 0), 0.08), { Class = "WedgePart" })
	end
end

local function cluster(m, cf, size, color, rng, tilt)
	return part(m, "Leaves", size, cf * rot(rng, tilt or 14), color, { Solid = false })
end

-- Round oak / blossom / autumn: trunk + 4 leaf clusters
function Props.Oak(cf, s, rng, palette)
	local m = newModel("Tree", cf)
	local pal = palette or PAL.Leaf
	local h = 6.5 * s
	trunk(m, cf, 1.7 * s, h, pick(rng, PAL.Trunk), rng)
	local top = cf * CFrame.new(0, h + 1.6 * s, 0)
	cluster(m, top, Vector3.new(7, 5.4, 7) * s, jitter(rng, pick(rng, pal), 0.05), rng)
	local a0 = rng:NextNumber(0, 360)
	for i = 0, 2 do
		local a = math.rad(a0 + i * 120 + rng:NextNumber(-20, 20))
		local off = CFrame.Angles(0, a, 0) * CFrame.new(0, rng:NextNumber(-1.2, 1.4) * s, -3.1 * s)
		cluster(m, top * off, Vector3.new(4.4, 3.8, 4.4) * s * rng:NextNumber(0.85, 1.1), jitter(rng, pick(rng, pal), 0.06), rng, 22)
	end
	return m
end

-- Tall pine: trunk + 3 tiers (2 crossed blocks each) + tip
function Props.Pine(cf, s, rng)
	local m = newModel("Pine", cf)
	part(m, "Trunk", Vector3.new(1.3, 5, 1.3) * s, cf * CFrame.new(0, 2 * s, 0), pick(rng, PAL.Trunk))
	local base = jitter(rng, pick(rng, PAL.Pine), 0.04)
	local y = 3.4 * s
	local yaw = rng:NextNumber(0, 90)
	for i, w in ipairs({ 7.2, 5.4, 3.6 }) do
		local c = base:Lerp(Color3.fromRGB(120, 200, 110), (i - 1) * 0.12)
		local tcf = cf * CFrame.new(0, y, 0) * CFrame.Angles(0, math.rad(yaw + i * 20), 0)
		part(m, "Needles", Vector3.new(w, 2.6, w) * s, tcf, c, { Solid = false })
		part(m, "Needles", Vector3.new(w * 0.72, 3.2, w * 0.72) * s, tcf * CFrame.new(0, 0.4 * s, 0) * CFrame.Angles(0, math.rad(45), 0), c, { Solid = false })
		y += 2.9 * s
	end
	part(m, "Tip", Vector3.new(1.4, 2.2, 1.4) * s, cf * CFrame.new(0, y - 0.6 * s, 0) * CFrame.Angles(0, math.rad(45), 0), base:Lerp(Color3.fromRGB(140, 210, 120), 0.3), { Solid = false })
	return m
end

-- Birch: tall pale trunk with dark marks, light canopy
function Props.Birch(cf, s, rng)
	local m = newModel("Birch", cf)
	local h = 10 * s
	part(m, "Trunk", Vector3.new(1.1, h + 1, 1.1) * Vector3.new(s, 1, s), cf * CFrame.new(0, h / 2 - 0.5, 0) * CFrame.Angles(0, math.rad(45), 0), Color3.fromRGB(236, 232, 222))
	for i = 1, 2 do
		part(m, "Mark", Vector3.new(1.2 * s, 0.35, 0.6 * s), cf * CFrame.new(0, h * (0.25 + 0.3 * i), 0) * CFrame.Angles(0, math.rad(45 + i * 70), 0), Color3.fromRGB(58, 54, 56), { NoShadow = true })
	end
	local pal = { Color3.fromRGB(170, 222, 92), Color3.fromRGB(150, 210, 80), Color3.fromRGB(190, 228, 104) }
	local top = cf * CFrame.new(0, h + 0.6 * s, 0)
	cluster(m, top, Vector3.new(4.6, 5.6, 4.6) * s, pick(rng, pal), rng)
	cluster(m, top * CFrame.new(1.4 * s, -2.2 * s, 0.6 * s), Vector3.new(3.4, 3.6, 3.4) * s, pick(rng, pal), rng, 25)
	cluster(m, top * CFrame.new(-1.3 * s, -3 * s, -0.8 * s), Vector3.new(3, 3, 3) * s, pick(rng, pal), rng, 25)
	return m
end

-- Big wide oak with two branches and 5 clusters
function Props.BigOak(cf, s, rng)
	local m = newModel("BigTree", cf)
	local h = 7 * s
	local tc = pick(rng, PAL.Trunk)
	trunk(m, cf, 2.4 * s, h, tc, rng)
	local yaw = rng:NextNumber(0, 360)
	local top = cf * CFrame.new(0, h + 2 * s, 0)
	cluster(m, top, Vector3.new(8.5, 6, 8.5) * s, jitter(rng, pick(rng, PAL.Leaf), 0.05), rng, 10)
	for i, side in ipairs({ -1, 1 }) do
		local bcf = cf * CFrame.Angles(0, math.rad(yaw), 0) * CFrame.new(side * 1.9 * s, h * 0.72, 0) * CFrame.Angles(0, 0, math.rad(-side * 50))
		part(m, "Branch", Vector3.new(1.1, 4.2, 1.1) * s, bcf, tc)
		local tip = bcf * CFrame.new(0, 2.4 * s, 0)
		cluster(m, CFrame.new(tip.Position + Vector3.new(0, 1.2 * s, 0)), Vector3.new(5.5, 4.4, 5.5) * s, jitter(rng, pick(rng, PAL.Leaf), 0.06), rng, 20)
	end
	cluster(m, top * CFrame.new(0, 2.6 * s, 1.5 * s), Vector3.new(5, 3.8, 5) * s, jitter(rng, pick(rng, PAL.Leaf), 0.06), rng, 20)
	return m
end

function Props.Tree(variant, cf, s, rng)
	if variant == "Pine" then return Props.Pine(cf, s, rng)
	elseif variant == "Birch" then return Props.Birch(cf, s, rng)
	elseif variant == "BigOak" then return Props.BigOak(cf, s, rng)
	elseif variant == "Blossom" then local m = Props.Oak(cf, s, rng, PAL.Blossom) m.Name = "BlossomTree" return m
	elseif variant == "Autumn" then local m = Props.Oak(cf, s, rng, PAL.Autumn) m.Name = "AutumnTree" return m
	end
	return Props.Oak(cf, s, rng)
end

-- Faceted rock: 2-3 randomly rotated chunks, half buried, optional moss cap
function Props.Rock(cf, s, rng)
	local m = newModel("Rock", cf)
	local c = pick(rng, PAL.Rock)
	local main = part(m, "Rock", Vector3.new(rng:NextNumber(2.6, 3.6), rng:NextNumber(1.8, 2.6), rng:NextNumber(2.4, 3.4)) * s, cf * CFrame.new(0, 0.5 * s, 0) * rot(rng, 25), c)
	for i = 1, rng:NextInteger(1, 2) do
		local off = CFrame.Angles(0, rng:NextNumber(0, 6.28), 0) * CFrame.new(0, 0, -rng:NextNumber(1.4, 2.0) * s)
		part(m, "Rock", Vector3.new(rng:NextNumber(1.2, 2), rng:NextNumber(1, 1.6), rng:NextNumber(1.2, 2)) * s, cf * off * CFrame.new(0, 0.25 * s, 0) * rot(rng, 35), jitter(rng, c, 0.05), { Class = rng:NextNumber() < 0.4 and "WedgePart" or "Part" })
	end
	if rng:NextNumber() < 0.45 then
		part(m, "Moss", Vector3.new(main.Size.X * 0.7, 0.35 * s, main.Size.Z * 0.7), CFrame.new(main.Position + Vector3.new(0, main.Size.Y * 0.42, 0)) * CFrame.Angles(0, rng:NextNumber(0, 6.28), 0), pick(rng, PAL.Moss), { Solid = false, NoShadow = true })
	end
	return m
end

-- Bush: 2-3 leafy blocks, sometimes berries
function Props.Bush(cf, s, rng)
	local m = newModel("Bush", cf)
	local c = jitter(rng, pick(rng, PAL.Leaf), 0.06)
	part(m, "Leaves", Vector3.new(3.2, 2.4, 3.2) * s, cf * CFrame.new(0, 0.9 * s, 0) * rot(rng, 12), c, { Solid = false })
	part(m, "Leaves", Vector3.new(2.2, 1.8, 2.2) * s, cf * CFrame.new(1.4 * s, 0.7 * s, rng:NextNumber(-0.8, 0.8) * s) * rot(rng, 18), jitter(rng, c, 0.05), { Solid = false })
	if rng:NextNumber() < 0.5 then
		part(m, "Leaves", Vector3.new(2, 1.6, 2) * s, cf * CFrame.new(-1.3 * s, 0.6 * s, rng:NextNumber(-0.8, 0.8) * s) * rot(rng, 18), jitter(rng, c, 0.05), { Solid = false })
	end
	if rng:NextNumber() < 0.35 then
		local bc = pick(rng, { Color3.fromRGB(235, 50, 70), Color3.fromRGB(255, 120, 190), Color3.fromRGB(250, 250, 255) })
		for i = 1, 3 do
			part(m, "Berry", Vector3.new(0.45, 0.45, 0.45) * s, cf * CFrame.Angles(0, i * 2.1, 0) * CFrame.new(0, (1.6 + rng:NextNumber(-0.3, 0.3)) * s, -1.45 * s), bc, { Solid = false, NoShadow = true })
		end
	end
	return m
end

-- Flower patch: 3-5 flowers (stem + rotated head), one colour family
function Props.Flowers(cf, s, rng)
	local m = newModel("Flowers", cf)
	local c = pick(rng, PAL.Flower)
	for i = 1, rng:NextInteger(3, 5) do
		local p = cf * CFrame.new(rng:NextNumber(-2, 2) * s, 0, rng:NextNumber(-2, 2) * s)
		local h = rng:NextNumber(1.1, 1.8) * s
		part(m, "Stem", Vector3.new(0.18, h, 0.18), p * CFrame.new(0, h / 2, 0), Color3.fromRGB(80, 160, 60), { Solid = false, NoShadow = true })
		part(m, "Bloom", Vector3.new(0.75, 0.4, 0.75) * s, p * CFrame.new(0, h, 0) * CFrame.Angles(0, rng:NextNumber(0, 6.28), 0), jitter(rng, c, 0.05), { Solid = false, NoShadow = true })
	end
	return m
end

-- Mushrooms: 1-3 (stem, cap, spot)
function Props.Mushrooms(cf, s, rng)
	local m = newModel("Mushrooms", cf)
	local cap = pick(rng, { Color3.fromRGB(230, 60, 60), Color3.fromRGB(240, 140, 50), Color3.fromRGB(200, 90, 210) })
	for i = 1, rng:NextInteger(1, 3) do
		local k = (i == 1) and 1 or rng:NextNumber(0.5, 0.75)
		local p = cf * CFrame.new(i == 1 and 0 or rng:NextNumber(-1.4, 1.4) * s, 0, i == 1 and 0 or rng:NextNumber(-1.4, 1.4) * s)
		local h = 1.2 * s * k
		part(m, "Stem", Vector3.new(0.6, h + 0.3, 0.6) * Vector3.new(s * k, 1, s * k), p * CFrame.new(0, h / 2, 0), Color3.fromRGB(245, 236, 214), { Solid = false })
		local capCf = p * CFrame.new(0, h + 0.2 * s * k, 0) * CFrame.Angles(0, rng:NextNumber(0, 6.28), math.rad(rng:NextNumber(-10, 10)))
		part(m, "Cap", Vector3.new(1.8, 0.8, 1.8) * s * k, capCf, cap, { Solid = false })
		part(m, "Spot", Vector3.new(0.5, 0.2, 0.5) * s * k, capCf * CFrame.new(0.3 * s * k, 0.45 * s * k, 0) * CFrame.Angles(0, math.rad(45), 0), Color3.fromRGB(255, 250, 240), { Solid = false, NoShadow = true })
	end
	return m
end

-- Round hay bale lying on its side (+ band)
function Props.HayBale(cf, s, rng)
	local m = newModel("HayBale", cf)
	local c = jitter(rng, Color3.fromRGB(232, 196, 92), 0.04)
	local bcf = cf * CFrame.new(0, 1.7 * s, 0) * CFrame.Angles(0, rng:NextNumber(0, 6.28), 0)
	part(m, "Hay", Vector3.new(3.2, 3.4, 3.4) * s, bcf, c, { Shape = Enum.PartType.Cylinder })
	part(m, "Band", Vector3.new(0.4, 3.5, 3.5) * s, bcf, c:Lerp(Color3.fromRGB(150, 110, 60), 0.5), { Shape = Enum.PartType.Cylinder, NoShadow = true })
	return m
end

function Props.Log(cf, s, rng)
	local m = newModel("Log", cf)
	local lcf = cf * CFrame.new(0, 0.8 * s, 0) * CFrame.Angles(0, rng:NextNumber(0, 6.28), 0)
	part(m, "Log", Vector3.new(6, 1.8, 1.8) * s, lcf, pick(rng, PAL.Trunk), { Shape = Enum.PartType.Cylinder })
	part(m, "LogEnd", Vector3.new(0.2, 1.5, 1.5) * s, lcf * CFrame.new(3 * s, 0, 0), Color3.fromRGB(214, 176, 120), { Shape = Enum.PartType.Cylinder, NoShadow = true })
	return m
end

-- Fence segment from a to b (ground points): post at a + 2 rails
function Props.FenceSegment(m, a, b, color)
	local up = Vector3.new(0, 1, 0)
	part(m, "Post", Vector3.new(0.7, 3.6, 0.7), CFrame.new(a + up * 1.3), color)
	local mid = (a + b) / 2
	local len = (b - a).Magnitude
	for _, y in ipairs({ 1.2, 2.3 }) do
		part(m, "Rail", Vector3.new(0.35, 0.45, len + 0.3), CFrame.lookAt(mid + up * y, b + up * y), color:Lerp(Color3.new(1, 1, 1), 0.08))
	end
end

-- Windmill: stone tower, wooden cap, 4 sails (static)
function Props.Windmill(cf, s, rng)
	local m = newModel("Windmill", cf)
	local stone = Color3.fromRGB(226, 214, 190)
	local stone2 = Color3.fromRGB(206, 192, 168)
	part(m, "Tower", Vector3.new(12, 10, 12) * s, cf * CFrame.new(0, 4 * s, 0), stone)
	part(m, "Tower", Vector3.new(12, 10, 12) * s, cf * CFrame.new(0, 4 * s, 0) * CFrame.Angles(0, math.rad(45), 0), stone)
	part(m, "Tower", Vector3.new(10, 9, 10) * s, cf * CFrame.new(0, 13 * s, 0), stone2)
	part(m, "Tower", Vector3.new(10, 9, 10) * s, cf * CFrame.new(0, 13 * s, 0) * CFrame.Angles(0, math.rad(45), 0), stone2)
	part(m, "Band", Vector3.new(11.2, 0.8, 11.2) * s, cf * CFrame.new(0, 17.6 * s, 0) * CFrame.Angles(0, math.rad(22.5), 0), Color3.fromRGB(120, 84, 60))
	local roof = Color3.fromRGB(196, 72, 60)
	part(m, "Roof", Vector3.new(9.5, 4, 9.5) * s, cf * CFrame.new(0, 20 * s, 0) * CFrame.Angles(0, math.rad(45), 0), roof)
	part(m, "Roof", Vector3.new(6, 3, 6) * s, cf * CFrame.new(0, 23 * s, 0), roof:Lerp(Color3.new(1, 1, 1), 0.08))
	part(m, "Door", Vector3.new(3, 5, 0.6) * s, cf * CFrame.new(0, 1.5 * s, -6.6 * s), Color3.fromRGB(110, 74, 50))
	part(m, "Window", Vector3.new(2, 2, 0.5) * s, cf * CFrame.new(0, 12 * s, -5.3 * s), Color3.fromRGB(80, 120, 170))
	local hub = cf * CFrame.new(0, 19 * s, -6.2 * s)
	part(m, "Hub", Vector3.new(2, 2, 2.4) * s, hub, Color3.fromRGB(110, 74, 50))
	local a0 = rng:NextNumber(0, 90)
	for i = 0, 3 do
		local bcf = hub * CFrame.new(0, 0, -1.4 * s) * CFrame.Angles(0, 0, math.rad(a0 + i * 90))
		part(m, "Spar", Vector3.new(0.6, 15, 0.5) * s, bcf * CFrame.new(0, 7.5 * s, 0), Color3.fromRGB(120, 84, 60))
		part(m, "Sail", Vector3.new(3, 11, 0.25) * s, bcf * CFrame.new(1.8 * s, 9 * s, 0), Color3.fromRGB(250, 246, 236))
	end
	return m
end

return Props
