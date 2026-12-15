-- ArtKit.Volcano (edit-time builder): builds the Volcano asset kit into ServerStorage.ArtKit.Volcano.
-- Every model: PrimaryPart "Base" (invisible) at the ground centre, attributes Kit = "Volcano",
-- Radius (footprint, studs) and Solid (true = has collidable parts; keep it out of lanes and the build area).
-- Style: docs/art-direction.md (Volcano: basalt, ash, lava orange, ember gold, obsidian) and
-- docs/design-review/volcano-arena/PLAN.md. The signature shape is the hexagonal basalt column; every top face
-- wears a pale ash cap (value contrast against the black rock), lava and embers glow orange in the cracks.
--   require(fresh clone).Build()            -> folder (rebuilds every model)
--   require(fresh clone).BuildOnly(names)   -> rebuilds some
--   require(fresh clone).Preview(origin)    -> preview model laid out in rows (delete after review)
local SS = game:GetService("ServerStorage")
local Kit = require(SS.MapTools.LobbyPremium.Kit)
local rgb = Kit.rgb
local M = Enum.Material
local SM = M.SmoothPlastic
local STONE = SM

local P = {
	basalt = rgb(60, 53, 57), basaltDark = rgb(40, 35, 40), basaltLight = rgb(90, 80, 84),
	ash = rgb(132, 122, 118), ashLight = rgb(166, 156, 150), ashDark = rgb(98, 90, 88),
	obsidian = rgb(30, 24, 40), obsidianHi = rgb(92, 72, 128),
	lava = rgb(255, 106, 30), lavaHot = rgb(255, 184, 80), lavaDeep = rgb(222, 60, 22), crust = rgb(58, 36, 32),
	rust = rgb(132, 62, 44), rustLight = rgb(170, 88, 56),
	sulphur = rgb(232, 202, 70), sulphurPale = rgb(246, 234, 150), sulphurDark = rgb(182, 144, 50),
	acid = rgb(72, 214, 198), acidDeep = rgb(36, 156, 156), sinter = rgb(228, 216, 190), sinterDark = rgb(192, 174, 142),
	mud = rgb(118, 112, 108),
	char = rgb(58, 48, 46), charLight = rgb(88, 74, 68),
	iron = rgb(54, 52, 56), ironLight = rgb(92, 90, 96), bronze = rgb(180, 120, 60), gold = rgb(232, 182, 66),
	red = rgb(166, 40, 32), redDark = rgb(112, 30, 28),
	bone = rgb(200, 186, 160), boneDark = rgb(156, 142, 120), -- toned down: pale bone glared white in the dusk light
	wood = rgb(66, 48, 38), woodLight = rgb(98, 74, 56), leather = rgb(110, 66, 44),
	fire = rgb(255, 104, 34), fireHot = rgb(255, 214, 120), light = rgb(255, 150, 72),
	steam = rgb(238, 238, 236), crystal = rgb(255, 86, 40), crystalHot = rgb(255, 170, 90),
	grass = rgb(126, 70, 46), grassTip = rgb(255, 140, 56),
}
local LAVA_LIGHT = rgb(255, 128, 52)
local FAR_ASH, FAR_ASH_DARK = rgb(74, 66, 68), rgb(62, 55, 59) -- ash bands on the far volcanoes and plugs

local G = {}
G.Palette = P

-- ------------------------------------------------------------------ helpers
local function nc(p)
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	return p
end
local function tiny(p)
	nc(p)
	p.CastShadow = false
	return p
end
local part = Kit.part
local blob = Kit.blob
-- block with a pale ash cap on its top face (the kit's bevel)
local function bevel(m, name, cf, size, col, mat, capCol)
	local b = part(m, name, cf, size, col, mat)
	local t = math.clamp(math.min(size.X, size.Z) * 0.06, 0.12, 0.45)
	local inset = math.min(size.X, size.Z) * 0.08
	local cap = part(m, name .. "Cap", cf * CFrame.new(0, size.Y / 2 + t / 2, 0),
		Vector3.new(size.X - inset * 2, t, size.Z - inset * 2), capCol or P.ash, mat)
	return b, cap
end
-- cylinder standing along cf's up axis
local function cyl(m, name, cf, h, d, col, mat)
	return part(m, name, cf * CFrame.Angles(0, 0, math.rad(90)), Vector3.new(h, d, d), col, mat, Enum.PartType.Cylinder)
end
-- cylinder from a to b (model space)
local function limb(m, name, a, b, d, col, mat)
	local cf = CFrame.lookAt((a + b) / 2, b)
	return part(m, name, cf * CFrame.Angles(0, math.rad(90), 0), Vector3.new((a - b).Magnitude, d, d), col, mat or SM, Enum.PartType.Cylinder)
end
-- WedgePart: tall at local +Z, sloping down to -Z
local function wedge(m, name, cf, size, col, mat)
	local w = Instance.new("WedgePart")
	w.Name = name
	w.Anchored = true
	w.Size = size
	w.CFrame = cf
	w.Color = col
	w.Material = mat or SM
	w.Parent = m
	return w
end
local function cornerWedge(m, name, cf, size, col, mat)
	local cw = Instance.new("CornerWedgePart")
	cw.Name = name
	cw.Anchored = true
	cw.Size = size
	cw.CFrame = cf
	cw.Color = col
	cw.Material = mat or SM
	cw.Parent = m
	return cw
end
-- square pyramid (4 corner wedges named `name`), base centre at cf
local function pyr(m, name, cf, w, h, col, mat)
	for i = 0, 3 do
		cornerWedge(m, name, cf * CFrame.Angles(0, math.rad(90 * i), 0) * CFrame.new(w / 4, h / 2, -w / 4) * CFrame.Angles(0, math.pi, 0),
			Vector3.new(w / 2, h, w / 2), col, mat)
	end
end
-- truncated rectangular pyramid: base w x d, top tw x td, height h (centre block, 4 side wedges, 4 corner
-- wedges; base wider than top)
local function frustumR(m, name, cf, w, d, tw, td, h, col, mat)
	local rx, rz = (w - tw) / 2, (d - td) / 2
	part(m, name, cf * CFrame.new(0, h / 2, 0), Vector3.new(tw, h, td), col, mat)
	for i = 0, 3 do
		local odd = i % 2 == 1
		local f = cf * CFrame.Angles(0, math.rad(90 * i), 0)
		local sw, sr, cr = odd and td or tw, odd and rx or rz, odd and rz or rx
		local a = (odd and tw or td) / 2 + sr / 2
		local b = (odd and td or tw) / 2 + cr / 2
		wedge(m, name, f * CFrame.new(0, h / 2, -a), Vector3.new(sw, h, sr), col, mat)
		cornerWedge(m, name, f * CFrame.new(b, h / 2, -a) * CFrame.Angles(0, math.pi, 0), Vector3.new(cr, h, sr), col, mat)
	end
end
-- truncated square pyramid: base w, top t, height h
local function frustum(m, name, cf, w, t, h, col, mat)
	frustumR(m, name, cf, w, w, t, t, h, col, mat)
end
-- faceted cone: two square pyramids turned 45 degrees against each other (8 facets)
local function cone8(m, name, cf, w, h, col, col2, mat)
	pyr(m, name, cf, w, h, col, mat)
	pyr(m, name, cf * CFrame.Angles(0, math.rad(45), 0), w * 0.96, h * 0.985, col2 or col, mat)
end
-- faceted truncated cone (8 facets)
local function frustum8(m, name, cf, w, t, h, col, col2, mat)
	frustum(m, name, cf, w, t, h, col, mat)
	frustum(m, name, cf * CFrame.Angles(0, math.rad(45), 0), w * 0.96, t * 0.96, h * 0.99, col2 or col, mat)
end
-- hexagonal prism, w across the flats (three bands at 0/60/120 degrees)
local function hex(m, name, cf, w, h, col, mat)
	local s = w / math.sqrt(3)
	for i = 0, 2 do
		part(m, name, cf * CFrame.Angles(0, math.rad(60 * i), 0), Vector3.new(w, h, s + 0.02), col, mat or SM)
	end
end
-- basalt column (the kit's signature): a hexagonal prism standing on cf with a pale ash cap
local function column(m, cf, w, h, col, capCol)
	hex(m, "Column", cf * CFrame.new(0, h / 2, 0), w, h, col or P.basalt)
	hex(m, "ColumnCap", cf * CFrame.new(0, h + 0.14, 0), w * 0.84, 0.28, capCol or P.ash)
end
-- slab whose centre line runs from a to b (model space), w across, t thick, its bottom face on the line
local function slab(m, name, a, b, w, t, col, mat)
	local cf = CFrame.lookAt((a + b) / 2, b)
	return part(m, name, cf * CFrame.new(0, t / 2, 0), Vector3.new(w, t, (a - b).Magnitude), col, mat), cf
end
-- one-part spike standing along cf's up axis (apex over one corner), base centre at cf
local function spike(m, name, cf, k, h, col, mat)
	return cornerWedge(m, name, cf * CFrame.new(0, h / 2, 0), Vector3.new(k, h, k), col, mat)
end
-- thin glowing crack (cf = its centre on the surface)
local function crack(m, cf, len, w, col)
	return tiny(part(m, "Crack", cf, Vector3.new(w or 0.22, 0.12, len), col or P.lava, M.Neon))
end
local function newModel(name, radius, solid)
	local m = Instance.new("Model")
	m.Name = name
	local base = Instance.new("Part")
	base.Name = "Base"
	base.Anchored = true
	base.Transparency = 1
	base.Size = Vector3.new(1, 0.1, 1)
	base.CFrame = CFrame.new()
	nc(base)
	base.CastShadow = false
	base.Parent = m
	m.PrimaryPart = base
	m:SetAttribute("Kit", "Volcano")
	m:SetAttribute("Radius", radius)
	m:SetAttribute("Solid", solid == true)
	return m
end
-- collide = set of part names that keep collision; query = names that stay queryable (shelter roofs)
local function finish(m, collide, query)
	for _, d in ipairs(m:GetDescendants()) do
		if d:IsA("BasePart") and d.Name ~= "Base" then
			d.TopSurface = Enum.SurfaceType.Smooth
			d.BottomSurface = Enum.SurfaceType.Smooth
			if not (collide and collide[d.Name]) then
				nc(d)
				if query and query[d.Name] then d.CanQuery = true end
			end
			local s = d.Size
			if s.X * s.Y * s.Z < 1.2 or d.Material == M.Neon then d.CastShadow = false end
		end
	end
	return m
end
local function emitter(parent, o)
	local e = Instance.new("ParticleEmitter")
	e.Name = o.Name or "Fx"
	e.Texture = o.Texture or "rbxasset://textures/particles/sparkles_main.dds"
	e.Rate = o.Rate or 4
	e.Lifetime = o.Lifetime or NumberRange.new(1, 2)
	e.Speed = o.Speed or NumberRange.new(1, 2)
	e.SpreadAngle = o.Spread or Vector2.new(15, 15)
	e.LightEmission = o.LightEmission or 1
	e.Size = o.Size or NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.25), NumberSequenceKeypoint.new(1, 0) })
	e.Transparency = o.Transparency or NumberSequence.new(0)
	e.Color = ColorSequence.new(o.Color or P.lavaHot)
	if o.Acceleration then e.Acceleration = o.Acceleration end
	if o.Box then
		e.Shape = Enum.ParticleEmitterShape.Box
		e.ShapeStyle = Enum.ParticleEmitterShapeStyle.Volume
	end
	e.Parent = parent
	return e
end
local function source(m, pos, size)
	local p = tiny(part(m, "FxSource", CFrame.new(pos), size or Vector3.new(0.6, 0.4, 0.6), P.basalt, SM))
	p.Transparency = 1
	return p
end
local function embers(parent, rate, speed)
	return emitter(parent, {
		Name = "Embers", Rate = rate or 3, Lifetime = NumberRange.new(1.4, 2.6), Speed = NumberRange.new(speed or 2.5, (speed or 2.5) * 1.6),
		Spread = Vector2.new(25, 25), Acceleration = Vector3.new(0.4, 0.6, 0.2), Color = P.lavaHot,
		Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.22), NumberSequenceKeypoint.new(1, 0) }),
	})
end
-- dark (or white, for steam) smoke rising from pos
local function smoke(m, pos, rate, col, size, life, speed)
	local p = source(m, pos)
	emitter(p, {
		Name = "Smoke", Texture = "rbxasset://textures/particles/smoke_main.dds", Rate = rate or 2,
		Lifetime = NumberRange.new(life or 4, (life or 4) * 1.5), Speed = NumberRange.new(speed or 2, (speed or 2) * 1.6), Spread = Vector2.new(8, 8),
		Acceleration = Vector3.new(0.8, 0.3, 0.4), LightEmission = 0,
		Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, size or 1.2), NumberSequenceKeypoint.new(1, (size or 1.2) * 4) }),
		Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.45), NumberSequenceKeypoint.new(1, 1) }),
		Color = col or rgb(70, 62, 62),
	})
	return p
end
-- a diamond: a short downward point under a tall upward one, widest at cf
local function diamond(m, name, cf, w, h, col)
	pyr(m, name, cf * CFrame.Angles(math.pi, 0, 0), w, h * 0.3, col, M.Neon)
	pyr(m, name, cf, w, h * 0.7, col, M.Neon)
end
-- a low-poly flame standing on cf: two twisted orange diamonds round a gold tongue, flicker sparks and a light;
-- returns the light holder
local function flame(m, cf, scale, lightRange, brightness)
	local s = scale or 1
	diamond(m, "Flame", cf * CFrame.new(0, 0.34 * s, 0) * CFrame.Angles(0, 0.35, 0), 1.15 * s, 2.3 * s, P.fire)
	diamond(m, "Flame", cf * CFrame.new(0.26 * s, 0.26 * s, 0.14 * s) * CFrame.Angles(0, 1.15, math.rad(-12)), 0.78 * s, 1.6 * s, P.fire:Lerp(P.fireHot, 0.3))
	pyr(m, "Flame", cf * CFrame.new(-0.08 * s, 0.3 * s, -0.06 * s) * CFrame.Angles(0, 0.8, math.rad(6)), 0.62 * s, 1.9 * s, P.fireHot, M.Neon)
	local core = tiny(part(m, "FlameCore", cf * CFrame.new(0, 1 * s, 0), Vector3.new(0.4, 0.4, 0.4), P.fireHot, M.Neon))
	core.Transparency = 1
	Kit.light(core, P.light, lightRange or 14, brightness or 1, false).Name = "FlameLight"
	emitter(core, {
		Name = "Sparks", Rate = 3 * s, Lifetime = NumberRange.new(0.6, 1.2), Speed = NumberRange.new(2 * s, 3.5 * s), Spread = Vector2.new(18, 18),
		Color = P.fireHot, Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.16 * s), NumberSequenceKeypoint.new(1, 0) }),
	})
	return core
end
-- caged iron lantern with a lava-orange glass (cf = the hook point)
local function lantern(m, cf, range, brightness)
	tiny(part(m, "Chain", cf * CFrame.new(0, -0.4, 0), Vector3.new(0.12, 0.8, 0.12), P.iron, M.Metal))
	pyr(m, "LanternTop", cf * CFrame.new(0, -1.2, 0), 1.5, 0.6, P.iron, M.Metal)
	local glass = part(m, "Glass", cf * CFrame.new(0, -1.85, 0), Vector3.new(0.95, 1.25, 0.95), P.lavaHot, M.Neon)
	for _, r in ipairs({ 0, 90 }) do
		tiny(part(m, "Cage", cf * CFrame.new(0, -1.85, 0) * CFrame.Angles(0, math.rad(r), 0), Vector3.new(1.12, 1.3, 0.14), P.iron, M.Metal))
	end
	part(m, "LanternFoot", cf * CFrame.new(0, -2.6, 0), Vector3.new(1.2, 0.3, 1.2), P.iron, M.Metal)
	Kit.light(glass, LAVA_LIGHT, range or 15, brightness or 1, false).Name = "LanternLight"
	return glass
end
-- faceted basalt chunk with an ash cap
local function chunk(m, rng, pos, size, col, capped)
	local cf = CFrame.new(pos) * CFrame.Angles(math.rad(rng:NextNumber(-14, 14)), rng:NextNumber(0, 6.28), math.rad(rng:NextNumber(-14, 14)))
	part(m, "Rock", cf, size, col, STONE)
	if capped then
		part(m, "RockCap", cf * CFrame.new(0, size.Y / 2 + 0.12, 0), Vector3.new(size.X * 0.78, 0.24, size.Z * 0.78), P.ash, STONE)
	end
	return cf
end

-- ------------------------------------------------------------------ basalt and rock
-- basalt column cluster: n hexagonal columns of mixed height around the centre, the tallest near the middle
function G.Columns(name, n, hMin, hMax, spread, seed)
	local rng = Random.new(seed)
	local m = newModel(name, spread + 2, true)
	local placed = {}
	for i = 1, n do
		local w = rng:NextNumber(2.4, 3.6)
		local pos
		for _ = 1, 20 do
			local a, r = rng:NextNumber(0, 6.28), (i == 1) and 0 or rng:NextNumber(1.6, spread)
			local c = Vector3.new(math.cos(a) * r, 0, math.sin(a) * r)
			local ok = true
			for _, q in ipairs(placed) do
				if (q - c).Magnitude < w * 0.82 then ok = false break end
			end
			if ok then pos = c break end
		end
		if pos then
			table.insert(placed, pos)
			local t = 1 - pos.Magnitude / (spread + 1)
			local h = hMin + (hMax - hMin) * math.clamp(t * rng:NextNumber(0.6, 1.15), 0, 1)
			local col = P.basalt:Lerp(i % 3 == 0 and P.basaltLight or P.basaltDark, rng:NextNumber(0, 0.5))
			column(m, CFrame.new(pos + Vector3.new(0, -0.4, 0)) * CFrame.Angles(math.rad(rng:NextNumber(-2, 2)), rng:NextNumber(0, 1), math.rad(rng:NextNumber(-2, 2))), w, h + 0.4, col)
			if i % 4 == 2 and h > 5 then
				crack(m, CFrame.new(pos + Vector3.new(0, h * 0.45, -w * 0.5)) * CFrame.Angles(math.rad(90), 0, math.rad(rng:NextNumber(-12, 12))), h * 0.5, 0.2)
			end
		end
	end
	-- loose broken columns at the foot
	for _ = 1, math.max(1, math.floor(n / 3)) do
		local a, r = rng:NextNumber(0, 6.28), spread + rng:NextNumber(0.5, 2)
		hex(m, "Column", CFrame.new(math.cos(a) * r, 0.7, math.sin(a) * r) * CFrame.Angles(0, rng:NextNumber(0, 3), math.rad(90)) , 1.6, rng:NextNumber(2, 3.2), P.basaltDark)
	end
	return finish(m, { Column = true })
end
function G.Rock(name, s, seed, glow)
	local rng = Random.new(seed)
	local m = newModel(name, 2.8 * s, true)
	local body = P.basalt:Lerp(P.basaltDark, rng:NextNumber(0.1, 0.5))
	chunk(m, rng, Vector3.new(0, 1.2, 0) * s, Vector3.new(5, 3.2, 4.2) * s, body, true)
	chunk(m, rng, Vector3.new(0.7, 2.4, -0.4) * s, Vector3.new(3.4, 2.2, 3) * s, body:Lerp(P.basaltLight, 0.35), true)
	chunk(m, rng, Vector3.new(-1.9, 0.8, 1.2) * s, Vector3.new(2.6, 2, 2.4) * s, body:Lerp(P.basaltDark, 0.4), true)
	chunk(m, rng, Vector3.new(2.5, 0.5, 1.5) * s, Vector3.new(1.6, 1.2, 1.5) * s, body, false)
	if glow then
		crack(m, CFrame.new(0.2 * s, 1.4 * s, -2.15 * s) * CFrame.Angles(math.rad(90), 0, math.rad(20)), 2.4 * s, 0.25 * s)
		crack(m, CFrame.new(-0.4 * s, 0.9 * s, -2.1 * s) * CFrame.Angles(math.rad(90), 0, math.rad(-35)), 1.4 * s, 0.2 * s)
	end
	return finish(m, { Rock = true })
end
-- obsidian spire: black glassy blades with a violet sheen, the tallest in the middle
function G.ObsidianSpire(name, h, seed)
	local rng = Random.new(seed)
	local m = newModel(name, h * 0.22 + 1.5, true)
	local blades = { { 0, 0, 1, 0 }, { 1.4, 0.6, 0.62, 16 }, { -1.3, 0.9, 0.55, -18 }, { 0.3, -1.4, 0.48, 12 }, { -0.9, -1, 0.36, -24 } }
	for i, b in ipairs(blades) do
		local bh = h * b[3] * rng:NextNumber(0.9, 1.1)
		local k = math.max(1.2, bh * 0.2)
		local cf = CFrame.new(b[1] * h * 0.1, -0.3, b[2] * h * 0.1) * CFrame.Angles(math.rad(rng:NextNumber(-6, 6)), rng:NextNumber(0, 6.28), math.rad(b[4]))
		local p = spike(m, "Obsidian", cf, k, bh, i % 2 == 0 and P.obsidianHi:Lerp(P.obsidian, 0.55) or P.obsidian, M.Glass)
		p.Reflectance = 0.15
	end
	for _ = 1, 3 do
		chunk(m, rng, Vector3.new(rng:NextNumber(-2, 2), 0.4, rng:NextNumber(-2, 2)), Vector3.new(1.8, 1, 1.6), P.basaltDark, false)
	end
	return finish(m, { Obsidian = true, Rock = true })
end
-- glowing lava pool: a neon disc with a hotter core, floating crust plates and a rim of dark rocks
function G.LavaPool(name, s, seed, light)
	local rng = Random.new(seed)
	local m = newModel(name, 5 * s, true)
	blob(m, "Lava", CFrame.new(0, 0.1, 0), Vector3.new(9.5, 0.7, 8) * s, P.lava, M.Neon)
	blob(m, "Lava", CFrame.new(rng:NextNumber(-1, 1) * s, 0.25, rng:NextNumber(-0.8, 0.8) * s), Vector3.new(4.6, 0.6, 3.6) * s, P.lavaHot, M.Neon)
	for _ = 1, math.floor(3 + 2.5 * s) do
		local a, r = rng:NextNumber(0, 6.28), rng:NextNumber(1, 3.3) * s
		part(m, "Crust", CFrame.new(math.cos(a) * r, 0.42, math.sin(a) * r * 0.8) * CFrame.Angles(0, rng:NextNumber(0, 3), 0),
			Vector3.new(rng:NextNumber(0.7, 1.7) * s, 0.22, rng:NextNumber(0.5, 1.3) * s), P.crust, SM)
	end
	local n = math.floor(7 + 4 * s)
	for i = 1, n do
		local a = (i / n) * math.pi * 2 + rng:NextNumber(-0.15, 0.15)
		local sz = rng:NextNumber(1.2, 2.2) * math.sqrt(s)
		chunk(m, rng, Vector3.new(math.cos(a) * 4.9 * s, 0.3, math.sin(a) * 4.15 * s), Vector3.new(sz * 1.4, sz * 0.7, sz), P.basaltDark:Lerp(P.crust, rng:NextNumber(0, 0.5)), false)
	end
	local src = source(m, Vector3.new(0, 1, 0), Vector3.new(6 * s, 0.4, 5 * s))
	emitter(src, {
		Name = "Embers", Rate = 2 + 2 * s, Lifetime = NumberRange.new(1.5, 3), Speed = NumberRange.new(2, 4), Spread = Vector2.new(20, 20),
		Color = P.lavaHot, Box = true,
		Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.25), NumberSequenceKeypoint.new(1, 0) }),
	})
	if light ~= false then Kit.light(src, LAVA_LIGHT, 12 + 8 * s, 1.1, false).Name = "LavaLight" end
	return finish(m, { Rock = true })
end
-- small volcanic vent: a cone of dark cinder with a glowing mouth and embers
function G.Vent(name, s, seed)
	local rng = Random.new(seed)
	local m = newModel(name, 2.6 * s, true)
	frustum8(m, "Cone", CFrame.Angles(0, rng:NextNumber(0, 1.5), 0), 5.5 * s, 1.8 * s, 2.6 * s, P.basaltDark, P.crust)
	hex(m, "Mouth", CFrame.new(0, 2.62 * s, 0), 1.5 * s, 0.1, P.lavaHot, M.Neon)
	for i = 1, 3 do
		local a = i * 2.1 + rng:NextNumber(-0.3, 0.3)
		crack(m, CFrame.new(math.cos(a) * 1.7 * s, 1.4 * s, math.sin(a) * 1.7 * s) * CFrame.Angles(0, -a, 0) * CFrame.Angles(math.rad(50), 0, 0), 2 * s, 0.18 * s)
	end
	local src = source(m, Vector3.new(0, 2.8 * s, 0))
	embers(src, 4, 3)
	smoke(m, Vector3.new(0, 3.2 * s, 0), 1.2, rgb(74, 64, 62), 0.8 * s, 3, 2)
	return finish(m, { Cone = true })
end
-- steam vent: a cracked low mound puffing white steam (sulphur springs)
function G.SteamVent(name, seed)
	local rng = Random.new(seed)
	local m = newModel(name, 2.4, false)
	blob(m, "Mound", CFrame.new(0, 0.2, 0), Vector3.new(4.6, 1, 4), P.sinterDark, SM)
	blob(m, "Mound", CFrame.new(rng:NextNumber(-0.5, 0.5), 0.45, 0), Vector3.new(2.4, 0.6, 2), P.sulphur, SM)
	smoke(m, Vector3.new(0, 0.9, 0), 3, P.steam, 1, 3, 3.5)
	return finish(m)
end
-- cracked basalt floor plates with glowing seams (ground detail, walk-over)
function G.CrackedSlab(name, seed)
	local rng = Random.new(seed)
	local m = newModel(name, 4.5, false)
	for _ = 1, 5 do
		part(m, "Plate", CFrame.new(rng:NextNumber(-2.8, 2.8), 0.05, rng:NextNumber(-2.8, 2.8)) * CFrame.Angles(0, rng:NextNumber(0, 3), 0),
			Vector3.new(rng:NextNumber(2.2, 3.6), 0.3, rng:NextNumber(1.8, 3)), P.basaltDark:Lerp(P.basalt, rng:NextNumber(0, 0.6)), STONE)
	end
	for _ = 1, 4 do
		crack(m, CFrame.new(rng:NextNumber(-2.5, 2.5), 0.12, rng:NextNumber(-2.5, 2.5)) * CFrame.Angles(0, rng:NextNumber(0, 3), 0), rng:NextNumber(2, 4), 0.24)
	end
	return finish(m)
end
-- fire crystals: glassy red-orange prisms with glowing cores leaning out of a basalt foot
function G.Crystals(name, s, seed, lit)
	local rng = Random.new(seed)
	local m = newModel(name, 2.4 * s, true)
	for k = 1, 3 do
		local a = k * 2.1 + rng:NextNumber(-0.4, 0.4)
		chunk(m, rng, Vector3.new(math.cos(a) * 0.9, 0.35, math.sin(a) * 0.9) * s, Vector3.new(2.2, 1.1, 1.8) * s, P.basaltDark:Lerp(P.basalt, k / 4), k == 2)
	end
	local n = 5 + math.floor(s * 2)
	for i = 1, n do
		local a = (i / n) * math.pi * 2 + rng:NextNumber(-0.3, 0.3)
		local r = (i == 1) and 0 or rng:NextNumber(0.5, 1.4) * s
		local h = ((i == 1) and 6 or rng:NextNumber(2.4, 4.6)) * s
		local k = ((i == 1) and 1.3 or rng:NextNumber(0.7, 1.05)) * s
		local cf = CFrame.new(math.cos(a) * r, 0.6 * s, math.sin(a) * r) * CFrame.Angles(0, -a, 0) * CFrame.Angles(0, 0, math.rad((i == 1) and 4 or rng:NextNumber(14, 32)))
		local body = part(m, "Crystal", cf * CFrame.new(0, h * 0.36, 0), Vector3.new(k, h * 0.72, k * 0.86), P.crystal, M.Glass)
		body.Transparency = 0.15
		spike(m, "CrystalTip", cf * CFrame.new(0, h * 0.72, 0), k, h * 0.28, P.crystalHot, M.Glass)
		tiny(part(m, "Core", cf * CFrame.new(0, h * 0.4, 0), Vector3.new(k * 0.34, h * 0.62, k * 0.3), P.lavaHot, M.Neon)).Transparency = 0.25
	end
	if lit then Kit.light(source(m, Vector3.new(0, 3 * s, 0)), LAVA_LIGHT, 14 * s, 0.9, false) end
	return finish(m, { Crystal = true, Rock = true })
end
-- sulphur mound: a lumpy yellow crust over pale sinter with two vents puffing yellow steam
function G.SulphurMound(name, seed)
	local rng = Random.new(seed)
	local m = newModel(name, 4, true)
	blob(m, "Mound", CFrame.new(0, 0.6, 0), Vector3.new(8, 2.6, 7), P.sinterDark, SM)
	blob(m, "Mound", CFrame.new(0.4, 1.4, -0.2), Vector3.new(5.6, 2.2, 4.8), P.sulphur, SM)
	blob(m, "Crust", CFrame.new(-1.6, 1.2, 1.4), Vector3.new(3, 1.2, 2.6), P.sulphurPale, SM)
	blob(m, "Crust", CFrame.new(1.8, 0.9, 1.6), Vector3.new(2.6, 1, 2), P.sulphurDark, SM)
	for _, v in ipairs({ Vector3.new(0.6, 2.5, -0.3), Vector3.new(-1.5, 1.8, 1.3) }) do
		cyl(m, "Pipe", CFrame.new(v), 0.8, 1, P.sulphurDark, SM)
		smoke(m, v + Vector3.new(0, 0.5, 0), 1.6, rgb(240, 232, 170), 0.7, 3, 2.4)
	end
	for _ = 1, 4 do
		local a = rng:NextNumber(0, 6.28)
		blob(m, "Crust", CFrame.new(math.cos(a) * 3.6, 0.1, math.sin(a) * 3.2), Vector3.new(1.6, 0.5, 1.3), P.sulphurPale, SM)
	end
	return finish(m, { Mound = true })
end
-- mud pot: a ring of pale sinter around bubbling grey mud
function G.MudPot(name, seed)
	local rng = Random.new(seed)
	local m = newModel(name, 3.4, false)
	blob(m, "Rim", CFrame.new(0, 0.1, 0), Vector3.new(6.6, 0.8, 5.8), P.sinter, SM)
	blob(m, "Mud", CFrame.new(0, 0.32, 0), Vector3.new(5, 0.5, 4.3), P.mud, SM)
	for _ = 1, 4 do
		blob(m, "Bubble", CFrame.new(rng:NextNumber(-1.4, 1.4), 0.55, rng:NextNumber(-1.2, 1.2)), Vector3.new(0.8, 0.5, 0.8) * rng:NextNumber(0.7, 1.3), P.mud:Lerp(P.sinter, 0.3), SM)
	end
	local src = source(m, Vector3.new(0, 0.5, 0), Vector3.new(3.6, 0.2, 3))
	emitter(src, {
		Name = "Bubbles", Rate = 3, Lifetime = NumberRange.new(0.6, 1.1), Speed = NumberRange.new(0.6, 1.2), Color = P.sinter,
		LightEmission = 0, Box = true, Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.2), NumberSequenceKeypoint.new(1, 0.7) }),
		Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.3), NumberSequenceKeypoint.new(1, 1) }),
	})
	smoke(m, Vector3.new(0, 0.7, 0), 1, P.steam, 1, 3, 1.5)
	return finish(m)
end
-- ash drift: soft pale ash heaps (ground detail)
function G.AshDrift(name, seed)
	local rng = Random.new(seed)
	local m = newModel(name, 4, false)
	for i = 1, 4 do
		blob(m, "Ash", CFrame.new(rng:NextNumber(-2.4, 2.4), 0.05, rng:NextNumber(-2, 2)) * CFrame.Angles(0, rng:NextNumber(0, 3), 0),
			Vector3.new(rng:NextNumber(3, 5.4), rng:NextNumber(0.7, 1.2), rng:NextNumber(2.4, 4)), i % 2 == 0 and P.ash or P.ashLight, SM)
	end
	return finish(m)
end
-- loose basalt pebbles (ground detail)
function G.Pebbles(name, seed)
	local rng = Random.new(seed)
	local m = newModel(name, 2.4, false)
	for i = 1, 7 do
		local cf = CFrame.new(rng:NextNumber(-2, 2), 0.2, rng:NextNumber(-2, 2)) * CFrame.Angles(rng:NextNumber(0, 1), rng:NextNumber(0, 3), 0)
		part(m, "Pebble", cf, Vector3.new(rng:NextNumber(0.6, 1.2), rng:NextNumber(0.4, 0.7), rng:NextNumber(0.5, 1)), i % 3 == 0 and P.ash or P.basaltDark, STONE)
	end
	return finish(m)
end

-- ------------------------------------------------------------------ plants
-- charred tree: a black trunk bent like a claw, bare forking branches, glowing ember cracks in the bark
function G.CharredTree(name, h, seed, lite)
	local rng = Random.new(seed)
	local m = newModel(name, h * 0.1 + 1, true)
	-- a faceted beam from a to b (square section turned 45 degrees about its axis)
	local function beam(nm, a, b, w, col)
		local len = (b - a).Magnitude + w * 0.35
		return part(m, nm, CFrame.lookAt((a + b) / 2, b) * CFrame.Angles(0, 0, math.rad(45)), Vector3.new(w, w, len), col, SM)
	end
	local lean = Vector3.new(rng:NextNumber(-1, 1), 0, rng:NextNumber(-1, 1)).Unit * h * 0.07
	local d = h * 0.085
	local pts = { Vector3.new(0, -0.6, 0) }
	local ys = { 0.22, 0.46, 0.68, 0.88 }
	for i, f in ipairs(ys) do
		local jit = Vector3.new(rng:NextNumber(-1, 1), 0, rng:NextNumber(-1, 1)) * h * 0.02
		pts[i + 1] = Vector3.new(0, h * f, 0) + lean * (f / 0.88) + jit
	end
	local widths = { d, d * 0.78, d * 0.58, d * 0.4 }
	for i = 1, 4 do
		beam("Trunk", pts[i], pts[i + 1], widths[i], i % 2 == 1 and P.char or P.char:Lerp(P.charLight, 0.35))
	end
	-- flared roots: wedges leaning on the trunk foot
	for i = 1, 4 do
		local a = i * math.pi / 2 + rng:NextNumber(-0.35, 0.35)
		local dir = Vector3.new(math.cos(a), 0, math.sin(a))
		local rl = d * rng:NextNumber(1.4, 1.9)
		local at = dir * (d * 0.35 + rl / 2) + Vector3.new(0, d * 0.45, 0)
		wedge(m, "Root", CFrame.lookAt(at, at + dir), -- tall end (+Z) against the trunk
			Vector3.new(d * 0.5, d * 1.1, rl), P.char, SM)
	end
	-- branches: tapered pairs of beams angled upward, forked at the tip
	local nb = lite and 3 or 5
	for i = 1, nb do
		local seg = 2 + (i - 1) % 3
		local from = pts[seg]:Lerp(pts[seg + 1], rng:NextNumber(0.3, 0.8))
		local a = i * 2.4 + rng:NextNumber(-0.4, 0.4)
		local len = h * rng:NextNumber(0.2, 0.3) * (1 - (seg - 2) * 0.18)
		local mid = from + Vector3.new(math.cos(a) * len * 0.55, len * 0.35, math.sin(a) * len * 0.55)
		local to = mid + Vector3.new(math.cos(a + 0.25) * len * 0.45, len * 0.5, math.sin(a + 0.25) * len * 0.45)
		beam("Branch", from, mid, d * 0.34, P.char)
		beam("Branch", mid, to, d * 0.22, P.char:Lerp(P.charLight, 0.4))
		if not lite then
			local b = a - 0.7
			tiny(beam("Twig", mid, mid + Vector3.new(math.cos(b) * len * 0.3, len * 0.42, math.sin(b) * len * 0.3), d * 0.13, P.charLight))
		end
	end
	-- ember cracks glowing through the bark, low on the trunk
	for i = 1, (lite and 1 or 3) do
		local seg = (i - 1) % 2 + 1
		local c = pts[seg]:Lerp(pts[seg + 1], rng:NextNumber(0.25, 0.75))
		local a = rng:NextNumber(0, 6.28)
		local off = Vector3.new(math.cos(a), 0, math.sin(a)) * (widths[seg] * 0.6)
		tiny(part(m, "Crack", CFrame.lookAt(c + off, c + off * 2) * CFrame.Angles(0, 0, math.rad(rng:NextNumber(-25, 25))),
			Vector3.new(0.24, h * 0.1, widths[seg] * 0.3), P.lava, M.Neon))
	end
	return finish(m, { Trunk = true })
end
-- ember bloom: a fire-lily clump with glowing petal cups
function G.EmberBloom(name, seed)
	local rng = Random.new(seed)
	local m = newModel(name, 1.6, false)
	for i = 1, 6 do
		local a = i * 1.05 + rng:NextNumber(-0.2, 0.2)
		tiny(part(m, "Leaf", CFrame.new(math.cos(a) * 0.5, 0.6, math.sin(a) * 0.5) * CFrame.Angles(0, -a, 0) * CFrame.Angles(0, 0, math.rad(-30)), Vector3.new(0.2, 1.6, 0.5), P.grass, SM))
	end
	for i = 1, 3 do
		local a = i * 2.1
		local top = Vector3.new(math.cos(a) * 0.6, rng:NextNumber(1.6, 2.4), math.sin(a) * 0.6)
		tiny(limb(m, "Stem", Vector3.new(0, 0, 0), top, 0.16, P.grass, SM))
		for k = 0, 4 do
			local cf = CFrame.new(top) * CFrame.Angles(0, math.rad(k * 72), 0) * CFrame.Angles(math.rad(-40), 0, 0)
			tiny(spike(m, "Petal", cf, 0.4, 0.9, (k % 2 == 0) and P.lava or P.lavaHot, M.Neon))
		end
	end
	return finish(m)
end
-- ash shrub: a dry grey-brown twiggy bush
function G.AshShrub(name, seed)
	local rng = Random.new(seed)
	local m = newModel(name, 1.8, false)
	blob(m, "Bush", CFrame.new(0, 0.6, 0), Vector3.new(2.6, 1.4, 2.4), P.ashDark:Lerp(P.rust, 0.3), SM)
	for i = 1, 7 do
		local a = i * 0.9 + rng:NextNumber(-0.2, 0.2)
		tiny(spike(m, "Twig", CFrame.new(math.cos(a) * 0.8, 0.6, math.sin(a) * 0.8) * CFrame.Angles(0, -a, 0) * CFrame.Angles(0, 0, math.rad(-rng:NextNumber(15, 35))), 0.35, rng:NextNumber(1.4, 2.2), P.charLight, SM))
	end
	return finish(m)
end
-- ember grass: a tuft of rust blades with glowing tips
function G.EmberGrass(name, seed)
	local rng = Random.new(seed)
	local m = newModel(name, 1.4, false)
	for i = 1, 8 do
		local a = i * 0.8 + rng:NextNumber(-0.2, 0.2)
		local h = rng:NextNumber(1, 1.9)
		local cf = CFrame.new(math.cos(a) * 0.4, 0, math.sin(a) * 0.4) * CFrame.Angles(0, -a, 0) * CFrame.Angles(0, 0, math.rad(-rng:NextNumber(8, 24)))
		tiny(spike(m, "Blade", cf, 0.3, h, P.grass:Lerp(P.rustLight, rng:NextNumber(0, 0.5)), SM))
		if i % 2 == 0 then
			tiny(spike(m, "Tip", cf * CFrame.new(0, h * 0.7, 0), 0.16, h * 0.32, P.grassTip, M.Neon))
		end
	end
	return finish(m)
end

-- ------------------------------------------------------------------ base rim and roads
function G.LowWall(name, seed)
	local rng = Random.new(seed)
	local m = newModel(name, 5.5, true)
	bevel(m, "Wall", CFrame.new(0, 0.6, 0), Vector3.new(10.4, 1.2, 2.6), P.basaltDark, STONE, P.ashDark)
	for i = 0, 3 do
		local x = -3.9 + i * 2.6 + rng:NextNumber(-0.2, 0.2)
		bevel(m, "Wall", CFrame.new(x, 1.75, rng:NextNumber(-0.1, 0.1)) * CFrame.Angles(0, math.rad(rng:NextNumber(-4, 4)), 0), Vector3.new(2.5, 1.1, 2.2), P.basalt:Lerp(P.basaltLight, rng:NextNumber(0, 0.4)), STONE)
	end
	crack(m, CFrame.new(rng:NextNumber(-2, 2), 0.7, -1.32) * CFrame.Angles(math.rad(90), 0, math.rad(70)), 1.6, 0.2)
	return finish(m, { Wall = true })
end
-- basalt planter with ember blooms
function G.Planter(name, seed)
	local m = newModel(name, 3, true)
	hex(m, "Box", CFrame.new(0, 1.1, 0), 4.8, 2.2, P.basalt)
	hex(m, "BoxCap", CFrame.new(0, 2.25, 0), 5.2, 0.3, P.ash)
	blob(m, "Soil", CFrame.new(0, 2.35, 0), Vector3.new(4, 0.5, 4), P.crust, SM)
	local bloom = G.EmberBloom("_b", seed)
	for _, d in ipairs(bloom:GetChildren()) do
		if d:IsA("BasePart") and d.Name ~= "Base" then
			d.CFrame = CFrame.new(0, 2.4, 0) * d.CFrame
			d.Parent = m
		end
	end
	bloom:Destroy()
	return finish(m, { Box = true })
end
-- iron brazier on a basalt foot
function G.Brazier(name)
	local m = newModel(name, 1.5, true)
	hex(m, "Stand", CFrame.new(0, 0.6, 0), 2.6, 1.2, P.basaltDark)
	hex(m, "StandCap", CFrame.new(0, 1.26, 0), 2.2, 0.14, P.ash)
	for i = 0, 2 do
		local a = math.rad(i * 120)
		tiny(limb(m, "Leg", Vector3.new(math.cos(a) * 0.4, 1.3, math.sin(a) * 0.4), Vector3.new(math.cos(a) * 1, 3, math.sin(a) * 1), 0.25, P.iron, M.Metal))
	end
	frustum(m, "Bowl", CFrame.new(0, 2.8, 0) * CFrame.Angles(0, 0, math.pi) * CFrame.new(0, -0.9, 0), 2.8, 1.4, 0.9, P.iron, M.Metal)
	tiny(part(m, "Coals", CFrame.new(0, 3.75, 0), Vector3.new(2.2, 0.2, 2.2), P.lavaHot, M.Neon))
	local core = flame(m, CFrame.new(0, 3.8, 0), 0.75, 13, 1)
	embers(core, 3, 3)
	return finish(m, { Stand = true, Bowl = true })
end
-- iron road lantern: a hexagonal iron post on a basalt foot, an arm and a caged lava lantern
function G.LanternPost(name)
	local m = newModel(name, 1.2, true)
	hex(m, "Foot", CFrame.new(0, 0.45, 0), 2, 0.9, P.basaltDark)
	hex(m, "FootCap", CFrame.new(0, 0.95, 0), 1.7, 0.14, P.ash)
	hex(m, "Post", CFrame.new(0, 5.4, 0), 0.65, 9, P.iron, M.Metal)
	tiny(part(m, "Band", CFrame.new(0, 3, 0), Vector3.new(0.85, 0.3, 0.85), P.bronze, M.Metal))
	pyr(m, "Finial", CFrame.new(0, 9.9, 0), 0.9, 1.2, P.iron, M.Metal)
	part(m, "Arm", CFrame.new(1.3, 9.4, 0), Vector3.new(2.8, 0.35, 0.35), P.iron, M.Metal)
	tiny(part(m, "Scroll", CFrame.new(0.7, 8.7, 0) * CFrame.Angles(0, 0, math.rad(45)), Vector3.new(1.4, 0.22, 0.22), P.iron, M.Metal))
	lantern(m, CFrame.new(2.4, 9.3, 0), 16, 1.1)
	return finish(m, { Post = true, Foot = true })
end
-- fire pillar (road-mouth gate post): two stacked basalt column stages with bronze bands and a fire bowl
function G.FirePillar(name)
	local m = newModel(name, 2.8, true)
	hex(m, "Plinth", CFrame.new(0, 0.7, 0), 5, 1.4, P.basaltDark)
	hex(m, "PlinthCap", CFrame.new(0, 1.48, 0), 4.4, 0.16, P.ash)
	column(m, CFrame.new(0, 1.5, 0), 3.6, 5, P.basalt)
	tiny(part(m, "Band", CFrame.new(0, 3.2, 0), Vector3.new(3.9, 0.45, 3.9), P.bronze, M.Metal))
	column(m, CFrame.new(0, 6.8, 0), 3, 3.4, P.basaltLight:Lerp(P.basalt, 0.5))
	for _, f in ipairs({ -1, 1 }) do
		crack(m, CFrame.new(0, 4.4, f * 1.82) * CFrame.Angles(math.rad(90), 0, 0), 2.4, 0.26)
	end
	frustum(m, "Bowl", CFrame.new(0, 10.6, 0) * CFrame.Angles(0, 0, math.pi) * CFrame.new(0, -0.6, 0), 3.8, 2.2, 1.2, P.iron, M.Metal)
	tiny(part(m, "Coals", CFrame.new(0, 11.25, 0), Vector3.new(3, 0.2, 3), P.lavaHot, M.Neon))
	local core = flame(m, CFrame.new(0, 11.3, 0), 1.25, 18, 1.2)
	embers(core, 5, 4)
	return finish(m, { Plinth = true, Column = true, Bowl = true })
end
-- rim pavilion: four basalt columns on a plinth carrying a heavy stone roof with an ash crown, lanterns at the
-- front and a banner (Shade = true; its roof stays queryable)
function G.Shelter(name, seed, banner)
	local rng = Random.new(seed)
	local m = newModel(name, 9.5, true)
	m:SetAttribute("Shade", true)
	bevel(m, "Deck", CFrame.new(0, 0.5, 0), Vector3.new(15, 1, 13.5), P.basaltDark, STONE, P.ashDark)
	for _, c in ipairs({ { 1, 1 }, { -1, 1 }, { 1, -1 }, { -1, -1 } }) do
		column(m, CFrame.new(c[1] * 5.8, 1.1, c[2] * 5), 2, 7.2, P.basalt)
		tiny(part(m, "Band", CFrame.new(c[1] * 5.8, 2, c[2] * 5), Vector3.new(2.15, 0.3, 2.15), P.bronze, M.Metal))
	end
	for _, z in ipairs({ -5, 5 }) do
		part(m, "Beam", CFrame.new(0, 8.8, z), Vector3.new(14, 1, 1.4), P.basaltDark, STONE)
	end
	for _, x in ipairs({ -5.8, 5.8 }) do
		part(m, "Beam", CFrame.new(x, 8.8, 0), Vector3.new(1.4, 1, 11.4), P.basaltDark, STONE)
	end
	part(m, "Roof", CFrame.new(0, 9.6, 0), Vector3.new(17, 0.8, 15.5), P.basalt, STONE)
	frustumR(m, "Roof", CFrame.new(0, 10, 0), 16.4, 14.8, 7, 5.4, 3.6, P.basaltLight:Lerp(P.basalt, 0.4), STONE)
	frustumR(m, "RoofAsh", CFrame.new(0, 13.55, 0), 7.4, 5.8, 3.8, 2.4, 0.9, P.ash, STONE)
	tiny(part(m, "Trim", CFrame.new(0, 9.25, -7.8), Vector3.new(17, 0.3, 0.15), P.bronze, M.Metal))
	for _, sd in ipairs({ -1, 1 }) do
		lantern(m, CFrame.new(sd * 5.8, 8.3, -5.9), 15, 1)
	end
	part(m, "Bench", CFrame.new(0, 1.85, 4.2), Vector3.new(7.5, 0.7, 1.8), P.basaltLight, STONE)
	local cloth = part(m, "Banner", CFrame.new(0, 6.4, -5.3), Vector3.new(3.4, 3.6, 0.12), banner or P.red, M.Fabric)
	tiny(part(m, "Emblem", cloth.CFrame * CFrame.new(0, 0.3, -0.08) * CFrame.Angles(0, 0, math.rad(45)), Vector3.new(1.2, 1.2, 0.05), P.gold, M.Metal))
	wedge(m, "BannerTail", CFrame.new(0, 4.15, -5.3) * CFrame.Angles(math.pi, 0, 0), Vector3.new(3.4, 0.9, 0.12), banner or P.red, M.Fabric)
	blob(m, "Ash", CFrame.new(rng:NextNumber(-4, 4), 1.05, rng:NextNumber(-3, 3)), Vector3.new(2.4, 0.3, 1.8), P.ash, SM)
	return finish(m, { Deck = true, Column = true, Bench = true }, { Roof = true, RoofAsh = true })
end
function G.Signpost(name)
	local m = newModel(name, 1.4, true)
	hex(m, "Post", CFrame.new(0, 2.6, 0), 0.5, 5.2, P.iron, M.Metal)
	for i, a in ipairs({ 18, -22 }) do
		local cf = CFrame.new(0, 3.6 + i * 0.95, 0) * CFrame.Angles(0, math.rad(a), 0) * CFrame.new(1.3, 0, 0)
		part(m, "Sign", cf, Vector3.new(2.8, 0.7, 0.2), P.woodLight, M.Wood)
		wedge(m, "Sign", cf * CFrame.new(1.7, 0, 0) * CFrame.Angles(0, math.rad(-90), 0), Vector3.new(0.2, 0.7, 0.6), P.woodLight, M.Wood)
	end
	return finish(m, { Post = true })
end

-- ------------------------------------------------------------------ props
function G.Barrel(name)
	local m = newModel(name, 1.3, true)
	cyl(m, "Barrel", CFrame.new(0, 1.3, 0), 2.6, 2.2, P.wood, M.Wood)
	for _, y in ipairs({ 0.5, 2.1 }) do
		cyl(m, "Hoop", CFrame.new(0, y, 0), 0.22, 2.3, P.iron, M.Metal)
	end
	return finish(m, { Barrel = true })
end
function G.Crate(name)
	local m = newModel(name, 1.4, true)
	part(m, "Crate", CFrame.new(0, 1.1, 0), Vector3.new(2.2, 2.2, 2.2), P.woodLight, M.Wood)
	for _, a in ipairs({ 45, -45 }) do
		tiny(part(m, "Brace", CFrame.new(0, 1.1, -1.12) * CFrame.Angles(0, 0, math.rad(a)), Vector3.new(2.9, 0.3, 0.1), P.wood, M.Wood))
	end
	tiny(part(m, "Edge", CFrame.new(0, 2.2, 0), Vector3.new(2.3, 0.25, 2.3), P.iron, M.Metal))
	return finish(m, { Crate = true })
end
-- ore cart on short rails, heaped with glowing ore
function G.OreCart(name, seed)
	local rng = Random.new(seed)
	local m = newModel(name, 3, true)
	for _, x in ipairs({ -0.9, 0.9 }) do
		tiny(part(m, "Rail", CFrame.new(x, 0.15, 0), Vector3.new(0.25, 0.3, 7), P.ironLight, M.Metal))
	end
	for z = -3, 3, 1.5 do
		tiny(part(m, "Sleeper", CFrame.new(0, 0.05, z), Vector3.new(2.8, 0.2, 0.5), P.wood, M.Wood))
	end
	frustum(m, "Cart", CFrame.new(0, 0.9, 0) * CFrame.Angles(0, 0, math.pi) * CFrame.new(0, -1.6, 0), 3, 2.2, 1.6, P.iron, M.Metal)
	for _, x in ipairs({ -1.05, 1.05 }) do
		for _, z in ipairs({ -0.9, 0.9 }) do
			tiny(part(m, "Wheel", CFrame.new(x, 0.55, z), Vector3.new(0.3, 0.9, 0.9), P.basaltDark, M.Metal, Enum.PartType.Cylinder))
		end
	end
	for i = 1, 6 do
		local glow = i % 2 == 0
		part(m, "Ore", CFrame.new(rng:NextNumber(-0.8, 0.8), 2.6, rng:NextNumber(-0.8, 0.8)) * CFrame.Angles(rng:NextNumber(0, 3), rng:NextNumber(0, 3), 0),
			Vector3.new(0.9, 0.8, 0.9), glow and P.lavaHot or P.basaltDark, glow and M.Neon or STONE)
	end
	return finish(m, { Cart = true })
end
-- ore pile: dark rubble with glowing ore nuggets
function G.OrePile(name, seed)
	local rng = Random.new(seed)
	local m = newModel(name, 2.8, true)
	blob(m, "Pile", CFrame.new(0, 0.6, 0), Vector3.new(5.2, 2, 4.4), P.basaltDark, SM)
	for i = 1, 9 do
		local a, r = rng:NextNumber(0, 6.28), rng:NextNumber(0, 1.9)
		local glow = i % 3 == 0
		tiny(part(m, "Ore", CFrame.new(math.cos(a) * r, 1.2 - r * 0.35, math.sin(a) * r * 0.85) * CFrame.Angles(rng:NextNumber(0, 3), rng:NextNumber(0, 3), 0),
			Vector3.new(0.9, 0.7, 0.8), glow and P.lavaHot or (i % 2 == 0 and P.rust or P.basalt), glow and M.Neon or STONE))
	end
	return finish(m, { Pile = true })
end
function G.Anvil(name)
	local m = newModel(name, 1.4, true)
	cyl(m, "Stump", CFrame.new(0, 0.8, 0), 1.6, 2.2, P.wood, M.Wood)
	part(m, "Anvil", CFrame.new(0, 1.9, 0), Vector3.new(2.4, 0.6, 1.1), P.iron, M.Metal)
	part(m, "Anvil", CFrame.new(0, 2.45, 0), Vector3.new(2, 0.5, 1.2), P.ironLight, M.Metal)
	wedge(m, "Horn", CFrame.new(1.5, 2.45, 0) * CFrame.Angles(0, math.rad(-90), 0), Vector3.new(1.2, 0.5, 1), P.ironLight, M.Metal)
	tiny(part(m, "Hammer", CFrame.new(-0.3, 2.85, 0.1) * CFrame.Angles(0, 0.5, 0), Vector3.new(1.4, 0.2, 0.2), P.wood, M.Wood))
	tiny(part(m, "HammerHead", CFrame.new(-0.85, 2.85, -0.2) * CFrame.Angles(0, 0.5, 0), Vector3.new(0.4, 0.4, 0.7), P.iron, M.Metal))
	return finish(m, { Stump = true, Anvil = true })
end
-- slag heap: a lumpy dark mound with glowing bits and a thin smoke
function G.SlagHeap(name, seed)
	local rng = Random.new(seed)
	local m = newModel(name, 4.5, true)
	blob(m, "Heap", CFrame.new(0, 1, 0), Vector3.new(8.5, 3.6, 7.5), P.crust:Lerp(P.basaltDark, 0.5), SM)
	blob(m, "Heap", CFrame.new(1.2, 2.2, -0.6), Vector3.new(5, 2.8, 4.4), P.basaltDark, SM)
	for _ = 1, 6 do
		local a, r = rng:NextNumber(0, 6.28), rng:NextNumber(1, 3)
		tiny(part(m, "Glow", CFrame.new(math.cos(a) * r, 2.1 - r * 0.4, math.sin(a) * r * 0.85) * CFrame.Angles(rng:NextNumber(0, 3), rng:NextNumber(0, 3), 0),
			Vector3.new(0.7, 0.5, 0.6), P.lava, M.Neon))
	end
	smoke(m, Vector3.new(1, 3.4, -0.4), 1, rgb(70, 62, 60), 1, 4, 1.6)
	return finish(m, { Heap = true })
end

-- ------------------------------------------------------------------ forge (east)
-- the Great Forge: a basalt hall on a plinth with a glowing furnace arch, an iron hip roof, two tall smoking
-- chimneys, bellows, a quench trough and a gold hammer sign
function G.GreatForge(name, seed)
	local rng = Random.new(seed)
	local m = newModel(name, 17, true)
	bevel(m, "Plinth", CFrame.new(0, 1, 0), Vector3.new(34, 2, 28), P.basaltDark, STONE, P.ashDark)
	-- front steps
	for i = 1, 3 do
		part(m, "Step", CFrame.new(0, i * 0.66 - 0.33, -14 - (4 - i) * 1.1), Vector3.new(12, 0.66, 2.2), P.basalt, STONE)
	end
	-- hall walls: banded courses
	local wallH = 13
	for k = 0, 3 do
		local col = (k % 2 == 0) and P.basalt or P.basaltLight:Lerp(P.basalt, 0.55)
		part(m, "Wall", CFrame.new(0, 2 + k * wallH / 4 + wallH / 8, 2), Vector3.new(26 - k * 0.3, wallH / 4, 20 - k * 0.3), col, STONE)
	end
	-- corner buttress columns
	for _, c in ipairs({ { 1, 1 }, { -1, 1 }, { 1, -1 }, { -1, -1 } }) do
		column(m, CFrame.new(c[1] * 13.2, 2, 2 + c[2] * 10.2), 3.4, wallH + 0.6, P.basaltDark)
	end
	-- furnace arch on the front face: dark recess, glowing mouth, iron grate
	part(m, "Recess", CFrame.new(0, 7, -8.05), Vector3.new(11, 10, 0.4), P.basaltDark, STONE)
	local mouth = part(m, "Furnace", CFrame.new(0, 5.6, -8.3), Vector3.new(7, 7, 0.3), P.lavaHot, M.Neon)
	part(m, "Furnace", CFrame.new(0, 8.6, -8.3) * CFrame.Angles(0, math.rad(90), 0), Vector3.new(0.3, 7, 7), P.lava, M.Neon, Enum.PartType.Cylinder)
	for x = -3, 3, 1.5 do
		tiny(part(m, "Grate", CFrame.new(x, 6.2, -8.55), Vector3.new(0.3, 8.6, 0.25), P.iron, M.Metal))
	end
	part(m, "Arch", CFrame.new(0, 13.6, -8.4), Vector3.new(13, 1.6, 1.2), P.basaltDark, STONE)
	pyr(m, "Keystone", CFrame.new(0, 14.2, -8.6) * CFrame.Angles(math.rad(-90), 0, 0), 2.2, 1.2, P.bronze, M.Metal)
	Kit.light(mouth, LAVA_LIGHT, 32, 2.2, false).Name = "ForgeLight"
	embers(mouth, 8, 4)
	-- iron hip roof with an ash crown
	part(m, "Eave", CFrame.new(0, 2 + wallH + 0.4, 2), Vector3.new(29, 0.8, 23), P.iron, M.Metal)
	frustumR(m, "Roof", CFrame.new(0, 2 + wallH + 0.8, 2), 28, 23, 14, 5, 6.5, P.iron, M.Metal)
	-- chimneys
	for i, x in ipairs({ -7, 7.5 }) do
		local h = (i == 1) and 30 or 25
		column(m, CFrame.new(x, 2 + wallH, 7), 4.2, h - wallH, P.basalt)
		for k = 1, 3 do
			tiny(part(m, "Band", CFrame.new(x, 2 + wallH + k * (h - wallH) / 4, 7), Vector3.new(4.5, 0.4, 4.5), P.iron, M.Metal))
		end
		hex(m, "ChimneyGlow", CFrame.new(x, 2 + h + 0.32, 7), 2.6, 0.12, P.lavaHot, M.Neon)
		smoke(m, Vector3.new(x, 2 + h + 1, 7), 4, rgb(62, 54, 54), 2.2, 6, 4)
	end
	-- bellows on the left side
	local bx = -16.2
	part(m, "Bellows", CFrame.new(bx, 4.2, -1) * CFrame.Angles(0, 0, math.rad(8)), Vector3.new(1.4, 4.6, 6), P.leather, M.Fabric)
	part(m, "BellowsBoard", CFrame.new(bx + 0.9, 4.2, -1) * CFrame.Angles(0, 0, math.rad(8)), Vector3.new(0.3, 4.8, 6.2), P.woodLight, M.Wood)
	tiny(limb(m, "Pipe", Vector3.new(bx + 1, 3.4, -4), Vector3.new(-13, 3.4, -6.5), 0.8, P.iron, M.Metal))
	-- quench trough with steam on the right
	part(m, "Trough", CFrame.new(16.2, 2.9, -3), Vector3.new(3, 1.8, 7), P.basaltDark, STONE)
	part(m, "Water", CFrame.new(16.2, 3.7, -3), Vector3.new(2.3, 0.2, 6.2), P.acidDeep, SM)
	smoke(m, Vector3.new(16.2, 4, -3), 1.6, P.steam, 1, 3, 1.6)
	-- anvils and ingots out front
	for _, x in ipairs({ -8, 8 }) do
		local a = G.Anvil("_a")
		a:PivotTo(CFrame.new(x, 2, -11) * CFrame.Angles(0, rng:NextNumber(-0.4, 0.4), 0))
		for _, d in ipairs(a:GetChildren()) do
			if d:IsA("BasePart") and d.Name ~= "Base" then d.Parent = m end
		end
		a:Destroy()
	end
	for i = 0, 2 do
		tiny(part(m, "Ingot", CFrame.new(11 + i * 0.2, 2.2 + i * 0.4, -10), Vector3.new(1.6, 0.4, 0.7), i == 2 and P.lavaHot or P.gold, i == 2 and M.Neon or M.Metal))
	end
	-- gold hammer sign over the arch
	part(m, "Sign", CFrame.new(0, 16.6, -8.2), Vector3.new(6, 2.6, 0.4), P.redDark, M.Fabric)
	tiny(part(m, "SignHandle", CFrame.new(0, 16.3, -8.45) * CFrame.Angles(0, 0, math.rad(35)), Vector3.new(0.35, 2.2, 0.1), P.gold, M.Metal))
	tiny(part(m, "SignHead", CFrame.new(0.45, 17.1, -8.45) * CFrame.Angles(0, 0, math.rad(35)), Vector3.new(1.4, 0.7, 0.12), P.gold, M.Metal))
	return finish(m, { Plinth = true, Step = true, Wall = true, Column = true, Trough = true, Bellows = true, Stump = true, Anvil = true })
end
-- lava fall: a basalt bluff of stepped columns with lava pouring off its lip into a glowing pool
function G.LavaFall(name, seed)
	local rng = Random.new(seed)
	local m = newModel(name, 12, true)
	-- the bluff: a wall of tall columns, tallest at the back
	for i = -4, 4 do
		for row = 0, 1 do
			local h = 16 + row * 5 - math.abs(i) * 1.2 + rng:NextNumber(-1.2, 1.2)
			column(m, CFrame.new(i * 2.8 + row * 1.4, -0.5, 3 + row * 2.6), 3.2, h, P.basalt:Lerp(P.basaltDark, rng:NextNumber(0, 0.6)))
		end
	end
	-- lava sheet pouring off the lip: a slanted ribbon, then a falling curtain
	local lip = Vector3.new(0, 15.6, 1.2)
	slab(m, "LavaFall", lip + Vector3.new(0, 0, 3), lip, 4.2, 0.5, P.lava, M.Neon)
	part(m, "LavaFall", CFrame.new(0, 8.2, 1.1), Vector3.new(3.8, 15, 0.6), P.lava, M.Neon)
	part(m, "LavaFall", CFrame.new(0.3, 8, 0.85), Vector3.new(1.6, 14.6, 0.4), P.lavaHot, M.Neon)
	-- pool and splash
	blob(m, "Lava", CFrame.new(0, 0.1, -3.4), Vector3.new(13, 0.7, 9), P.lava, M.Neon)
	blob(m, "Lava", CFrame.new(0, 0.3, -1.6), Vector3.new(6, 0.6, 4), P.lavaHot, M.Neon)
	for _ = 1, 9 do
		local a = rng:NextNumber(math.pi, math.pi * 2)
		chunk(m, rng, Vector3.new(math.cos(a) * 7, 0.3, -3.4 + math.sin(a) * 5), Vector3.new(2.2, 1.1, 1.8), P.basaltDark, true)
	end
	local splash = source(m, Vector3.new(0, 1, -0.4), Vector3.new(4, 0.5, 2))
	embers(splash, 10, 5)
	Kit.light(splash, LAVA_LIGHT, 34, 2, false).Name = "FallLight"
	smoke(m, Vector3.new(0, 2, -1), 3, rgb(84, 70, 66), 2, 5, 3)
	return finish(m, { Column = true, Rock = true })
end
-- arched basalt bridge along X with low parapets and bronze-capped posts
function G.StoneBridge(name)
	local m = newModel(name, 12, true)
	part(m, "Deck", CFrame.new(0, 3.4, 0), Vector3.new(24, 1, 8), P.basalt, STONE)
	part(m, "DeckTop", CFrame.new(0, 3.95, 0), Vector3.new(24, 0.1, 6.6), P.ash, STONE)
	-- ramps at both ends
	for _, s in ipairs({ -1, 1 }) do
		wedge(m, "Deck", CFrame.new(s * 14.5, 1.95, 0) * CFrame.Angles(0, math.rad(s * 90), 0), Vector3.new(8, 3.9, 5), P.basalt, STONE)
	end
	-- arch piers
	for _, x in ipairs({ -9, 9 }) do
		part(m, "Pier", CFrame.new(x, 1, 0), Vector3.new(3, 4.2, 8.4), P.basaltDark, STONE)
	end
	part(m, "Arch", CFrame.new(0, 2.4, 0), Vector3.new(15, 1.4, 8.2), P.basaltDark, STONE)
	for _, z in ipairs({ -3.7, 3.7 }) do
		part(m, "Parapet", CFrame.new(0, 4.6, z), Vector3.new(22, 1.3, 0.8), P.basaltLight:Lerp(P.basalt, 0.4), STONE)
		for _, x in ipairs({ -11, 0, 11 }) do
			hex(m, "Post", CFrame.new(x, 5, z), 1.3, 2.2, P.basaltDark)
			tiny(part(m, "PostCap", CFrame.new(x, 6.2, z), Vector3.new(1.3, 0.3, 1.3), P.bronze, M.Metal))
		end
	end
	return finish(m, { Deck = true, Pier = true, Arch = true, Parapet = true, Post = true })
end
-- smithy: an open workshop under an iron lean-to roof, a glowing hearth, an anvil and a tool rack
function G.Smithy(name, seed)
	local rng = Random.new(seed)
	local m = newModel(name, 7.5, true)
	bevel(m, "Floor", CFrame.new(0, 0.4, 0), Vector3.new(13, 0.8, 10), P.basaltDark, STONE, P.ashDark)
	part(m, "Back", CFrame.new(0, 4.4, 4.4), Vector3.new(13, 7.2, 1.2), P.basalt, STONE)
	for _, x in ipairs({ -6, 6 }) do
		column(m, CFrame.new(x, 0.8, -4.2), 1.4, 6.4, P.basaltDark)
	end
	part(m, "Roof", CFrame.new(0, 8.4, 0.2) * CFrame.Angles(math.rad(-12), 0, 0), Vector3.new(14.6, 0.5, 11.4), P.iron, M.Metal)
	-- hearth against the back wall
	part(m, "Hearth", CFrame.new(-3, 1.8, 2.8), Vector3.new(4.6, 2, 2.6), P.basaltLight, STONE)
	local coals = part(m, "Coals", CFrame.new(-3, 2.85, 2.8), Vector3.new(3.6, 0.2, 1.8), P.lavaHot, M.Neon)
	Kit.light(coals, LAVA_LIGHT, 16, 1.4, false)
	embers(coals, 3, 2)
	column(m, CFrame.new(-3, 2.8, 3.6), 1.8, 7.6, P.basaltDark)
	smoke(m, Vector3.new(-3, 11, 3.6), 1.6, rgb(70, 62, 60), 1.2, 4, 2)
	local a = G.Anvil("_a")
	a:PivotTo(CFrame.new(2, 0.8, -0.5) * CFrame.Angles(0, rng:NextNumber(-0.4, 0.4), 0))
	for _, d in ipairs(a:GetChildren()) do
		if d:IsA("BasePart") and d.Name ~= "Base" then d.Parent = m end
	end
	a:Destroy()
	-- tool rack on the back wall
	part(m, "Rack", CFrame.new(3.4, 5.4, 3.7), Vector3.new(4.4, 0.3, 0.4), P.wood, M.Wood)
	for i = 0, 3 do
		tiny(part(m, "Tool", CFrame.new(1.8 + i * 1.1, 4.4, 3.6), Vector3.new(0.2, 2, 0.2), P.wood, M.Wood))
		tiny(part(m, "ToolHead", CFrame.new(1.8 + i * 1.1, 3.4, 3.55), Vector3.new(0.6, 0.4, 0.3), P.ironLight, M.Metal))
	end
	return finish(m, { Floor = true, Back = true, Column = true, Hearth = true, Stump = true, Anvil = true })
end
-- crane: a timber-and-iron jib with a crucible pouring a glowing stream
function G.Crane(name)
	local m = newModel(name, 5, true)
	hex(m, "Foot", CFrame.new(0, 0.6, 0), 4, 1.2, P.basaltDark)
	part(m, "Mast", CFrame.new(0, 7, 0), Vector3.new(1.2, 12, 1.2), P.wood, M.Wood)
	part(m, "Jib", CFrame.new(3.5, 12.6, 0), Vector3.new(8.6, 0.9, 0.9), P.wood, M.Wood)
	tiny(limb(m, "Strut", Vector3.new(0, 9, 0), Vector3.new(4, 12.2, 0), 0.4, P.iron, M.Metal))
	tiny(part(m, "Chain", CFrame.new(7, 10.6, 0), Vector3.new(0.18, 3.6, 0.18), P.iron, M.Metal))
	local cr = CFrame.new(7, 7.9, 0) * CFrame.Angles(0, 0, math.rad(28))
	frustum(m, "Crucible", cr * CFrame.Angles(0, 0, math.pi) * CFrame.new(0, -1, 0), 2.6, 1.8, 2, P.iron, M.Metal)
	tiny(part(m, "Melt", cr * CFrame.new(0, 0.95, 0), Vector3.new(2.2, 0.15, 2.2), P.lavaHot, M.Neon))
	part(m, "Pour", CFrame.new(8.6, 4.2, 0), Vector3.new(0.5, 6, 0.5), P.lavaHot, M.Neon)
	Kit.light(source(m, Vector3.new(8.4, 3, 0)), LAVA_LIGHT, 14, 1.2, false)
	return finish(m, { Foot = true, Mast = true })
end
-- casting trough: a stone channel of molten metal running into a row of glowing ingot moulds
function G.CastingTrough(name)
	local m = newModel(name, 6, true)
	part(m, "Trough", CFrame.new(0, 0.7, 0), Vector3.new(2.6, 1.4, 11), P.basaltLight, STONE)
	part(m, "Melt", CFrame.new(0, 1.42, 0), Vector3.new(1.4, 0.1, 10.6), P.lava, M.Neon)
	for i = -2, 2 do
		part(m, "Mould", CFrame.new(2.6, 0.45, i * 2.1), Vector3.new(2.2, 0.9, 1.6), P.iron, M.Metal)
		tiny(part(m, "Ingot", CFrame.new(2.6, 0.92, i * 2.1), Vector3.new(1.6, 0.1, 1), (i % 2 == 0) and P.lavaHot or P.gold, (i % 2 == 0) and M.Neon or M.Metal))
	end
	Kit.light(source(m, Vector3.new(1, 2, 0)), LAVA_LIGHT, 13, 0.9, false)
	return finish(m, { Trough = true, Mould = true })
end

-- ------------------------------------------------------------------ sulphur springs (south)
-- geyser: a stepped cone of pale sinter with yellow crust bands, a turquoise pool in the crater and a steam column
function G.Geyser(name)
	local m = newModel(name, 7, true)
	frustum8(m, "Cone", CFrame.new(), 14, 9, 2.2, P.sinterDark, P.sinter)
	frustum8(m, "Cone", CFrame.new(0, 2.2, 0), 9.4, 5.6, 2.4, P.sinter, P.sinterDark)
	frustum8(m, "Band", CFrame.new(0, 2.05, 0), 9.8, 9.6, 0.3, P.sulphur, P.sulphurDark)
	hex(m, "Pool", CFrame.new(0, 4.62, 0), 4.6, 0.1, P.acid)
	hex(m, "Pool", CFrame.new(0, 4.66, 0), 2.6, 0.1, P.acid:Lerp(rgb(255, 255, 255), 0.35))
	local s = source(m, Vector3.new(0, 4.8, 0))
	emitter(s, {
		Name = "Steam", Texture = "rbxasset://textures/particles/smoke_main.dds", Rate = 8, Lifetime = NumberRange.new(3, 4.5),
		Speed = NumberRange.new(8, 12), Spread = Vector2.new(6, 6), LightEmission = 0, Acceleration = Vector3.new(0.6, -0.6, 0.2),
		Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1.4), NumberSequenceKeypoint.new(1, 6) }),
		Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.3), NumberSequenceKeypoint.new(1, 1) }),
		Color = P.steam,
	})
	return finish(m, { Cone = true })
end
-- rimstone terraces: three stepped pale basins of turquoise water spilling down a slope
function G.Rimstone(name, seed)
	local rng = Random.new(seed)
	local m = newModel(name, 8, true)
	local steps = { { 0, 0, 3.2, 12, 9 }, { 1.4, -4.6, 2.2, 10, 7.5 }, { 2.8, -8.6, 1.2, 8, 6 } }
	for i, s in ipairs(steps) do
		local y = s[3]
		blob(m, "Basin", CFrame.new(s[1], y - 0.9, s[2] + 2), Vector3.new(s[4] + 1.5, 2.2, s[5]), P.sinterDark, SM)
		part(m, "Basin", CFrame.new(s[1], y / 2 - 0.4, s[2] + 2.4), Vector3.new(s[4] * 0.8, y, s[5] * 0.7), P.sinterDark, SM)
		blob(m, "Rim", CFrame.new(s[1], y + 0.05, s[2] + 2), Vector3.new(s[4], 0.9, s[5] - 0.6), P.sinter, SM)
		blob(m, "Water", CFrame.new(s[1], y + 0.32, s[2] + 2), Vector3.new(s[4] - 1.6, 0.4, s[5] - 2.2), i == 1 and P.acid or P.acid:Lerp(P.acidDeep, 0.4), SM)
		smoke(m, Vector3.new(s[1] + rng:NextNumber(-1, 1), y + 0.7, s[2] + 2), 1.2, P.steam, 1.2, 4, 1)
	end
	for i = 1, 2 do
		local s = steps[i]
		slab(m, "Spill", Vector3.new(s[1] + 0.7, s[3] + 0.25, s[2] + 2 - s[5] / 2 + 0.8), Vector3.new(s[1] + 1.4, steps[i + 1][3] + 0.25, steps[i + 1][2] + 2 + steps[i + 1][5] / 2 - 1), 1.6, 0.2, P.acid, SM)
	end
	return finish(m, { Basin = true })
end

-- ------------------------------------------------------------------ fire temple (west)
-- fire temple: a three-tier basalt ziggurat with bronze trim, a stair, red banners, a ring of six columns on top
-- under a stepped roof, and an eternal flame in a gold bowl
function G.FireTemple(name)
	local m = newModel(name, 19, true)
	local tiers = { { 36, 4 }, { 27, 4 }, { 19, 3.6 } }
	local y = 0
	for i, t in ipairs(tiers) do
		bevel(m, "Tier", CFrame.new(0, y + t[2] / 2, 0), Vector3.new(t[1], t[2], t[1]), i % 2 == 1 and P.basalt or P.basaltLight:Lerp(P.basalt, 0.5), STONE, P.ash)
		tiny(part(m, "Trim", CFrame.new(0, y + t[2] - 0.5, 0), Vector3.new(t[1] + 0.2, 0.35, t[1] + 0.2), P.bronze, M.Metal))
		-- banners on the front of the lower two tiers
		if i <= 2 then
			for _, x in ipairs({ -t[1] * 0.3, t[1] * 0.3 }) do
				local c = part(m, "Banner", CFrame.new(x, y + t[2] / 2 + 0.1, -t[1] / 2 - 0.12), Vector3.new(2.6, t[2] - 1, 0.12), P.red, M.Fabric)
				tiny(part(m, "Emblem", c.CFrame * CFrame.new(0, 0.3, -0.08) * CFrame.Angles(0, 0, math.rad(45)), Vector3.new(1, 1, 0.05), P.gold, M.Metal))
			end
		end
		y += t[2]
	end
	-- the stair up the front
	local steps = 14
	for i = 1, steps do
		local h = y * i / steps
		part(m, "Stair", CFrame.new(0, h / 2, -18 - 2.2 + i * (18 - 9.5 + 2.2) / steps), Vector3.new(7, h, (18 - 9.5 + 2.2) / steps + 0.05), P.basaltDark, STONE)
	end
	for _, x in ipairs({ -4, 4 }) do
		slab(m, "StairWall", Vector3.new(x, 0, -20.2), Vector3.new(x, y, -9.5), 1.2, 1.2, P.basaltLight, STONE)
	end
	-- crown: six columns around a gold flame bowl, under a stepped roof
	for i = 0, 5 do
		local a = math.rad(i * 60 + 30)
		column(m, CFrame.new(math.cos(a) * 6.6, y, math.sin(a) * 6.6), 1.9, 9, P.basaltDark)
	end
	part(m, "RoofRing", CFrame.new(0, y + 9.5, 0), Vector3.new(16, 1, 16), P.basalt, STONE)
	frustum8(m, "Roof", CFrame.new(0, y + 10, 0), 15, 4, 5, P.redDark, P.red:Lerp(P.redDark, 0.5))
	pyr(m, "Spire", CFrame.new(0, y + 15, 0), 3, 3.6, P.gold, M.Metal)
	cyl(m, "Altar", CFrame.new(0, y + 1.6, 0), 3.2, 4.2, P.basaltLight, STONE)
	frustum(m, "Bowl", CFrame.new(0, y + 3.2, 0) * CFrame.Angles(0, 0, math.pi) * CFrame.new(0, -1.2, 0), 4.6, 2.6, 1.2, P.gold, M.Metal)
	tiny(part(m, "Coals", CFrame.new(0, y + 4.45, 0), Vector3.new(3.8, 0.2, 3.8), P.lavaHot, M.Neon))
	local core = flame(m, CFrame.new(0, y + 4.5, 0), 2.1, 30, 1.8)
	embers(core, 8, 5)
	-- corner braziers on the bottom tier
	for _, c in ipairs({ { 1, 1 }, { -1, 1 }, { 1, -1 }, { -1, -1 } }) do
		local b = G.Brazier("_b")
		b:PivotTo(CFrame.new(c[1] * 15.5, tiers[1][2] + 0.4, c[2] * 15.5))
		for _, d in ipairs(b:GetChildren()) do
			if d:IsA("BasePart") and d.Name ~= "Base" then d.Parent = m end
		end
		b:Destroy()
	end
	return finish(m, { Tier = true, Stair = true, StairWall = true, Column = true, Altar = true, Stand = true, Bowl = true })
end
-- dragon statue: a basalt dragon head on a plinth, gold eyes, horns, an open jaw with fire glowing inside
function G.DragonStatue(name)
	local m = newModel(name, 4.5, true)
	bevel(m, "Plinth", CFrame.new(0, 1.4, 0), Vector3.new(6, 2.8, 6), P.basaltDark, STONE, P.ash)
	tiny(part(m, "Trim", CFrame.new(0, 2.5, 0), Vector3.new(6.15, 0.3, 6.15), P.bronze, M.Metal))
	local h = CFrame.new(0, 5.6, 0)
	part(m, "Head", h, Vector3.new(4, 3.4, 4.4), P.basalt, STONE)
	part(m, "Head", h * CFrame.new(0, 0.7, -3.2), Vector3.new(3, 1.6, 3), P.basalt, STONE)
	wedge(m, "Head", h * CFrame.new(0, 1.9, -1.2) * CFrame.Angles(0, math.pi, 0), Vector3.new(3.8, 1, 2.6), P.basaltLight, STONE)
	part(m, "Jaw", h * CFrame.new(0, -1.5, -2.8) * CFrame.Angles(math.rad(14), 0, 0), Vector3.new(2.6, 0.8, 3.2), P.basaltDark, STONE)
	local mouth = part(m, "Mouth", h * CFrame.new(0, -0.45, -3.2), Vector3.new(2.3, 1, 2.4), P.lava, M.Neon)
	Kit.light(mouth, LAVA_LIGHT, 12, 1, false)
	for _, s in ipairs({ -1, 1 }) do
		tiny(part(m, "Eye", h * CFrame.new(s * 1.3, 1.05, -2.25), Vector3.new(0.7, 0.45, 0.3), P.gold, M.Neon))
		spike(m, "Horn", h * CFrame.new(s * 1.3, 1.6, 1.4) * CFrame.Angles(math.rad(-50), 0, math.rad(s * -20)), 0.9, 3.6, P.boneDark, SM)
		for k = 0, 1 do
			tiny(spike(m, "Tooth", h * CFrame.new(s * (0.5 + k * 0.5), -0.25, -4.55) * CFrame.Angles(math.pi, 0, 0), 0.3, 0.6, P.bone, SM))
		end
		wedge(m, "Frill", h * CFrame.new(s * 2.2, 0.4, 1.2) * CFrame.Angles(0, math.rad(s * 90), 0), Vector3.new(0.4, 2.4, 2.4), P.basaltDark, STONE)
	end
	for i = 1, 3 do
		spike(m, "Crest", h * CFrame.new(0, 1.6, 0.4 + i * 0.8) * CFrame.Angles(math.rad(-20), math.rad(45), 0), 0.8, 1.6 - i * 0.3, P.basaltDark, STONE)
	end
	return finish(m, { Plinth = true, Head = true })
end
-- tapered basalt obelisk with glowing rune strips and a gold cap
function G.Obelisk(name, h, broken, seed)
	local rng = Random.new(seed or 1)
	local m = newModel(name, 2.4, true)
	bevel(m, "Plinth", CFrame.new(0, 0.6, 0), Vector3.new(4.4, 1.2, 4.4), P.basaltDark, STONE, P.ash)
	local sh = broken and h * 0.55 or h
	frustum(m, "Shaft", CFrame.new(0, 1.3, 0), 3, 3 - 1.2 * sh / h, sh, P.basalt, STONE)
	for _, f in ipairs({ 0, 90, 180, 270 }) do
		local r = CFrame.Angles(0, math.rad(f), 0)
		for k = 1, 3 do
			local y = 1.3 + sh * (k / 4)
			if y < 1.3 + sh - 0.6 then
				tiny(part(m, "Rune", r * CFrame.new(0, y, -(1.5 - 0.6 * (y - 1.3) / h) - 0.04) * CFrame.Angles(math.rad(-2), 0, 0), Vector3.new(0.9, 0.5, 0.1), P.lava, M.Neon))
			end
		end
	end
	if broken then
		local top = CFrame.new(3.2, 0.95, rng:NextNumber(-1, 1)) * CFrame.Angles(0, rng:NextNumber(-0.5, 0.5), math.rad(90)) * CFrame.new(0, -h * 0.2, 0)
		frustum(m, "Shaft", top, 1.9, 1.8, h * 0.4, P.basalt, STONE)
		pyr(m, "Cap", top * CFrame.new(0, h * 0.4, 0), 1.8, 1.4, P.gold, M.Metal)
	else
		pyr(m, "Cap", CFrame.new(0, 1.3 + sh, 0), 1.8, 1.6, P.gold, M.Metal)
	end
	return finish(m, { Plinth = true, Shaft = true })
end
-- tall iron banner pole: a red cloth with a gold emblem and a forked tail
function G.Banner(name, col)
	local m = newModel(name, 1, true)
	hex(m, "Foot", CFrame.new(0, 0.4, 0), 1.6, 0.8, P.basaltDark)
	hex(m, "Pole", CFrame.new(0, 6, 0), 0.35, 12, P.iron, M.Metal)
	part(m, "Bar", CFrame.new(0, 11.4, -0.1), Vector3.new(3.4, 0.25, 0.25), P.iron, M.Metal)
	local cloth = part(m, "Banner", CFrame.new(0, 8.6, -0.25), Vector3.new(3, 5.4, 0.12), col or P.red, M.Fabric)
	tiny(part(m, "Emblem", cloth.CFrame * CFrame.new(0, 0.8, -0.08) * CFrame.Angles(0, 0, math.rad(45)), Vector3.new(1.2, 1.2, 0.05), P.gold, M.Metal))
	for _, s in ipairs({ -1, 1 }) do
		wedge(m, "Tail", CFrame.new(s * 0.75, 5.4, -0.25) * CFrame.Angles(math.pi, 0, 0), Vector3.new(1.5, 1.2, 0.12), col or P.red, M.Fabric)
	end
	pyr(m, "Finial", CFrame.new(0, 12, 0), 0.7, 1, P.gold, M.Metal)
	return finish(m, { Pole = true, Foot = true })
end

-- ------------------------------------------------------------------ dragon graveyard (north)
-- giant dragon skull half sunk in ash: a long snout, brow ridges, swept horns, teeth and glowing eye sockets
function G.DragonSkull(name)
	local m = newModel(name, 11, true)
	local c = CFrame.new(0, 3.6, 0) * CFrame.Angles(math.rad(-8), 0, math.rad(4))
	blob(m, "Skull", c, Vector3.new(11, 8, 10), P.bone, SM)
	part(m, "Skull", c * CFrame.new(0, -0.8, -7.2), Vector3.new(6.6, 4.4, 9), P.bone, SM)
	wedge(m, "Skull", c * CFrame.new(0, 1.9, -7.2) * CFrame.Angles(0, math.pi, 0), Vector3.new(6.4, 1.6, 9), P.bone, SM)
	wedge(m, "Skull", c * CFrame.new(0, -0.4, -12.4) * CFrame.Angles(0, math.pi, 0), Vector3.new(5.2, 3, 2.6), P.bone, SM)
	-- nostrils
	for _, s in ipairs({ -1, 1 }) do
		tiny(part(m, "Nostril", c * CFrame.new(s * 1.2, 0.6, -11.3), Vector3.new(0.8, 0.6, 0.4), P.char, SM))
	end
	-- brow ridges and eye sockets with ember eyes
	for _, s in ipairs({ -1, 1 }) do
		part(m, "Brow", c * CFrame.new(s * 2.8, 2.6, -3.6) * CFrame.Angles(0, math.rad(s * 18), math.rad(s * -10)), Vector3.new(3.6, 1.2, 3.2), P.boneDark, SM)
		part(m, "Socket", c * CFrame.new(s * 2.9, 1.1, -4.6), Vector3.new(2.6, 2, 1.2), P.char, SM)
		local eye = tiny(part(m, "Eye", c * CFrame.new(s * 2.9, 1.1, -5.15), Vector3.new(1.3, 0.9, 0.2), P.lava, M.Neon))
		if s == 1 then Kit.light(eye, LAVA_LIGHT, 14, 1.2, false) end
		-- horns: three segments sweeping back and up
		local p0 = (c * CFrame.new(s * 3.8, 2.6, 1.2)).Position
		local p1 = p0 + Vector3.new(s * 2.6, 2.6, 4.4)
		local p2 = p1 + Vector3.new(s * 1.4, 3.8, 4)
		limb(m, "Horn", p0, p1, 2, P.boneDark, SM)
		limb(m, "Horn", p1, p2, 1.4, P.boneDark, SM)
		spike(m, "HornTip", CFrame.lookAt(p2, p2 + (p2 - p1)) * CFrame.Angles(math.rad(-90), 0, 0), 1.1, 2.6, P.bone, SM)
		-- teeth along the upper jaw
		for k = 0, 3 do
			tiny(spike(m, "Tooth", c * CFrame.new(s * 2.9, -3, -5 - k * 2) * CFrame.Angles(math.pi, 0, 0), 0.7, 1.4 - k * 0.15, P.bone, SM))
		end
	end
	-- lower jaw lying askew, half buried
	part(m, "Jaw", CFrame.new(1.6, 0.6, -6.6) * CFrame.Angles(math.rad(6), math.rad(10), math.rad(-14)), Vector3.new(5.4, 1.6, 11), P.boneDark, SM)
	-- ash heaped against it
	blob(m, "Ash", CFrame.new(0, 0, 3.4), Vector3.new(14, 2.4, 8), P.ash, SM)
	blob(m, "Ash", CFrame.new(-4, 0, -6), Vector3.new(6, 1.6, 9), P.ashLight, SM)
	return finish(m, { Skull = true, Jaw = true, Brow = true, Horn = true })
end
-- dragon ribs: a half-buried spine with five pairs of curved ribs arching over it
function G.DragonRibs(name, seed)
	local rng = Random.new(seed)
	local m = newModel(name, 10, true)
	for i = 0, 5 do
		blob(m, "Spine", CFrame.new(0, 0.9 - i * 0.05, -9 + i * 3.6), Vector3.new(2.6, 2.2, 3.2), P.boneDark, SM)
	end
	for i = 0, 4 do
		local z = -7.2 + i * 3.6
		local r = 7.4 - math.abs(i - 1.5) * 0.9
		for _, s in ipairs({ -1, 1 }) do
			local pts = {}
			for k = 0, 4 do
				local a = math.rad(k * 38)
				table.insert(pts, Vector3.new(s * (math.sin(a) * r * 0.75 + 0.8), 1 + math.cos(a) * r * 0.2 + math.sin(a * 0.9) * r * 0.85, z + rng:NextNumber(-0.3, 0.3)))
			end
			for k = 1, #pts - 1 do
				limb(m, "Rib", pts[k], pts[k + 1], 1.1 - k * 0.12, (k % 2 == 0) and P.bone or P.boneDark:Lerp(P.bone, 0.5), SM)
			end
		end
	end
	blob(m, "Ash", CFrame.new(0, -0.3, 0), Vector3.new(20, 2, 24), P.ash, SM)
	return finish(m, { Spine = true, Rib = true })
end
-- vertebrae: a chain of six bones getting smaller, each with a spine and two wings
function G.Vertebrae(name, seed)
	local rng = Random.new(seed)
	local m = newModel(name, 7, true)
	local x = -5
	for i = 0, 5 do
		local s = 1 - i * 0.12
		local c = CFrame.new(x, 0.8 * s, rng:NextNumber(-0.4, 0.4)) * CFrame.Angles(0, rng:NextNumber(-0.2, 0.2), math.rad(rng:NextNumber(-8, 8)))
		blob(m, "Bone", c, Vector3.new(2, 1.8, 2.2) * s, P.bone, SM)
		spike(m, "Process", c * CFrame.new(0, 0.6 * s, 0), 0.8 * s, 2.2 * s, P.boneDark, SM)
		for _, sd in ipairs({ -1, 1 }) do
			tiny(part(m, "Wing", c * CFrame.new(0, 0.1, sd * 1.5 * s), Vector3.new(0.6, 0.5, 1.4) * s, P.boneDark, SM))
		end
		x += 2.2 * s
	end
	return finish(m, { Bone = true })
end
-- scattered bones and a small horned skull
function G.Bones(name, seed)
	local rng = Random.new(seed)
	local m = newModel(name, 2.4, false)
	for _ = 1, 4 do
		local a = Vector3.new(rng:NextNumber(-2, 2), 0.25, rng:NextNumber(-2, 2))
		local b = a + Vector3.new(rng:NextNumber(-1.6, 1.6), 0, rng:NextNumber(-1.6, 1.6))
		tiny(limb(m, "Bone", a, b, 0.4, P.bone, SM))
		tiny(blob(m, "Knob", CFrame.new(b), Vector3.new(0.7, 0.55, 0.7), P.boneDark, SM))
	end
	local sk = CFrame.new(0.6, 0.5, 0.4) * CFrame.Angles(0, rng:NextNumber(0, 6), 0)
	blob(m, "Skull", sk, Vector3.new(1.4, 1.1, 1.6), P.bone, SM)
	tiny(part(m, "Skull", sk * CFrame.new(0, -0.15, -0.9), Vector3.new(0.8, 0.6, 1), P.bone, SM))
	for _, s in ipairs({ -1, 1 }) do
		tiny(spike(m, "Horn", sk * CFrame.new(s * 0.5, 0.4, 0.3) * CFrame.Angles(math.rad(-40), 0, 0), 0.3, 1, P.boneDark, SM))
	end
	return finish(m)
end

-- ------------------------------------------------------------------ edges
-- crag (edge wall in front of the terrain mountains): a causeway of giant basalt columns stepping up to a faceted
-- rock mass, ash caps on the column tops, a lava seam down the face
function G.Crag(name, seed, variant)
	local rng = Random.new(seed)
	local m = newModel(name, 32, true)
	-- rock mass behind
	local mass = CFrame.new(0, 0, 10) * CFrame.Angles(0, math.rad(rng:NextNumber(0, 90)), 0)
	if variant == 2 then
		cone8(m, "Rock", mass, 56, 78, P.basalt, P.basaltDark)
		cone8(m, "Rock", CFrame.new(-26, 0, 14) * CFrame.Angles(0, 0.4, 0), 40, 52, P.basaltDark, P.basalt)
	else
		frustum8(m, "Rock", mass, 60, 22, 62, P.basalt, P.basaltDark)
		frustum8(m, "RockAsh", mass * CFrame.new(0, 62, 0), 22, 12, 4, P.ash, P.ashDark)
		cone8(m, "Rock", CFrame.new(28, 0, 16) * CFrame.Angles(0, 0.7, 0), 36, 48, P.basaltDark, P.basalt)
	end
	-- column front: three rows stepping up
	for row = 0, 2 do
		for i = -5, 5 do
			if rng:NextNumber() < 0.85 then
				local w = rng:NextNumber(6.5, 8.5)
				local h = 10 + row * 13 + rng:NextNumber(-3, 4) - math.abs(i) * 0.8
				column(m, CFrame.new(i * 6.6 + (row % 2) * 3.3, -1, -14 + row * 6.4) * CFrame.Angles(0, rng:NextNumber(0, 1), 0), w, h, P.basalt:Lerp(P.basaltDark, rng:NextNumber(0, 0.6)))
			end
		end
	end
	-- lava seam
	local s0 = Vector3.new(rng:NextNumber(-8, 8), 1, -6)
	local s1 = s0 + Vector3.new(rng:NextNumber(-4, 4), 34, 12)
	slab(m, "Seam", s0, s1, 1.6, 0.6, P.lava, M.Neon)
	blob(m, "Lava", CFrame.new(s0 + Vector3.new(0, -0.6, -2)), Vector3.new(7, 1, 4), P.lava, M.Neon)
	return finish(m, { Column = true, Rock = true })
end
-- far volcano (backdrop beyond the map edge): a concave faceted cone (a gentle skirt under a steep upper cone),
-- a ragged crater rim round a glowing crater, lava streams down four sides and a tall smoke plume
function G.FarVolcano(name, w, h, seed)
	local rng = Random.new(seed)
	local m = newModel(name, w / 2, false)
	local rot = CFrame.Angles(0, math.rad(rng:NextNumber(0, 90)), 0)
	local skirtH, mid, t = h * 0.3, w * 0.5, w * 0.17
	frustum8(m, "Cone", rot, w, mid, skirtH, P.basaltDark, P.basalt)
	frustum8(m, "Cone", rot * CFrame.new(0, skirtH - 0.5, 0), mid + 1, t, h - skirtH + 0.5, P.basalt, P.basaltDark)
	-- ash on the upper slopes
	local ashY = h * 0.78
	local ashW = mid + (t - mid) * ((ashY - skirtH) / (h - skirtH))
	-- far silhouettes: the ash band is only a shade lighter than the basalt (pale ash read as tent stripes in the dusk light)
	frustum8(m, "Ash", rot * CFrame.new(0, ashY, 0), ashW + 1.5, t + 1.5, h - ashY - 0.4, FAR_ASH_DARK, FAR_ASH)
	hex(m, "Crater", rot * CFrame.new(0, h + 0.1, 0), t * 0.78, 0.4, P.lavaHot, M.Neon)
	for k = 0, 5 do
		local a = k / 6 * math.pi * 2 + rng:NextNumber(-0.2, 0.2)
		local r = t * 0.46
		pyr(m, "CraterRim", rot * CFrame.new(math.cos(a) * r, h - 0.5, math.sin(a) * r) * CFrame.Angles(0, a, 0), t * 0.34, rng:NextNumber(t * 0.12, t * 0.26), P.basaltDark, SM)
	end
	-- lava streams: zig-zag slabs from the crater down four sides, wider and darker at the foot
	for k = 0, 3 do
		local f = rot * CFrame.Angles(0, math.rad(90 * k + 45 + rng:NextNumber(-15, 15)), 0)
		local function onSlope(frac, side)
			-- point at height frac*h on the front facet (local -Z), shifted sideways by side
			local y = frac * h
			local half = (y < skirtH) and (w / 2 + (mid / 2 - w / 2) * (y / skirtH)) or (mid / 2 + (t / 2 - mid / 2) * ((y - skirtH) / (h - skirtH)))
			-- the corner ridge of the first frustum sticks out furthest (half x sqrt 2)
			return (f * CFrame.new(side, y, -half * 1.414 - 0.8)).Position
		end
		local pts = { onSlope(0.97, 0), onSlope(0.7, w * rng:NextNumber(-0.012, 0.012)), onSlope(0.42, w * rng:NextNumber(-0.02, 0.02)), onSlope(0.12, w * rng:NextNumber(-0.03, 0.03)), onSlope(0.01, w * rng:NextNumber(-0.03, 0.03)) }
		for i = 1, #pts - 1 do
			slab(m, "Stream", pts[i], pts[i + 1], w * (0.024 + 0.008 * i), 1.4, i < 3 and P.lava or P.lavaDeep, M.Neon)
		end
	end
	local src = source(m, (rot * CFrame.new(0, h + 2, 0)).Position)
	emitter(src, {
		Name = "Plume", Texture = "rbxasset://textures/particles/smoke_main.dds", Rate = 1.2, Lifetime = NumberRange.new(16, 22),
		Speed = NumberRange.new(9, 13), Spread = Vector2.new(6, 6), LightEmission = 0, Acceleration = Vector3.new(2.4, 0.2, 1),
		Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, t * 0.5), NumberSequenceKeypoint.new(1, t * 1.6) }),
		Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.25), NumberSequenceKeypoint.new(1, 1) }),
		Color = rgb(64, 56, 58),
	})
	Kit.light(src, LAVA_LIGHT, math.min(60, t * 1.2), 2, false).Name = "CraterLight"
	return finish(m)
end
-- far plugs: three jagged volcanic necks of different heights on a talus skirt, ash on their shoulders
function G.FarSpire(name, seed)
	local rng = Random.new(seed)
	local m = newModel(name, 40, false)
	frustum8(m, "Talus", CFrame.Angles(0, rng:NextNumber(0, 1), 0), 96, 50, 18, P.basaltDark, P.basalt)
	local necks = { { 0, 0, 44, 120 }, { 26, 10, 34, 82 }, { -24, 14, 30, 64 } }
	for i, nk in ipairs(necks) do
		local cf = CFrame.new(nk[1], 10, nk[2]) * CFrame.Angles(math.rad(rng:NextNumber(-4, 4)), rng:NextNumber(0, 1.5), math.rad(rng:NextNumber(-4, 4)))
		cone8(m, "Rock", cf, nk[3], nk[4], i == 1 and P.basalt or P.basaltDark, i == 1 and P.basaltDark or P.basalt)
		-- ash shoulders: a short pale band round each neck at 55-62% of its height
		local f = 0.55
		frustum8(m, "Ash", cf * CFrame.new(0, nk[4] * f, 0), nk[3] * (1 - f) + 1.2, nk[3] * (1 - f - 0.07) + 1.2, nk[4] * 0.07, FAR_ASH_DARK, FAR_ASH)
	end
	return finish(m)
end

-- ------------------------------------------------------------------ defs
G.Defs = {
	{ "ColumnsSmall", function(n) return G.Columns(n, 4, 2.5, 6, 3, 1) end, "Rock" },
	{ "Columns", function(n) return G.Columns(n, 7, 4, 12, 5, 2) end, "Rock" },
	{ "ColumnsTall", function(n) return G.Columns(n, 11, 7, 24, 7.5, 3) end, "Rock" },
	{ "RockSmall", function(n) return G.Rock(n, 0.7, 4) end, "Rock" },
	{ "RockMedium", function(n) return G.Rock(n, 1.2, 6, true) end, "Rock" },
	{ "RockLarge", function(n) return G.Rock(n, 2.2, 12, true) end, "Rock" },
	{ "ObsidianSpire", function(n) return G.ObsidianSpire(n, 18, 3) end, "Rock" },
	{ "ObsidianShards", function(n) return G.ObsidianSpire(n, 7, 8) end, "Rock" },
	{ "LavaPoolSmall", function(n) return G.LavaPool(n, 0.6, 2, false) end, "Lava" },
	{ "LavaPool", function(n) return G.LavaPool(n, 1, 5) end, "Lava" },
	{ "LavaPoolLarge", function(n) return G.LavaPool(n, 2, 9) end, "Lava" },
	{ "Vent", function(n) return G.Vent(n, 1, 3) end, "Lava" },
	{ "VentLarge", function(n) return G.Vent(n, 2, 6) end, "Lava" },
	{ "CrackedSlab", function(n) return G.CrackedSlab(n, 4) end, "Ground" },
	{ "Crystals", function(n) return G.Crystals(n, 1, 3) end, "Rock" },
	{ "CrystalsLarge", function(n) return G.Crystals(n, 2, 7, true) end, "Rock" },
	{ "AshDrift", function(n) return G.AshDrift(n, 3) end, "Ground" },
	{ "Pebbles", function(n) return G.Pebbles(n, 5) end, "Ground" },
	{ "CharredTree", function(n) return G.CharredTree(n, 16, 3) end, "Plant" },
	{ "CharredTreeTall", function(n) return G.CharredTree(n, 24, 8) end, "Plant" },
	{ "CharredSnag", function(n) return G.CharredTree(n, 10, 5, true) end, "Plant" },
	{ "CharredEdge", function(n) return G.CharredTree(n, 30, 11, true) end, "Plant" },
	{ "EmberBloom", function(n) return G.EmberBloom(n, 2) end, "Plant" },
	{ "AshShrub", function(n) return G.AshShrub(n, 4) end, "Plant" },
	{ "EmberGrass", function(n) return G.EmberGrass(n, 6) end, "Plant" },
	{ "LowWall", function(n) return G.LowWall(n, 3) end, "Fence" },
	{ "Planter", function(n) return G.Planter(n, 4) end, "Fence" },
	{ "Brazier", function(n) return G.Brazier(n) end, "Light" },
	{ "LanternPost", function(n) return G.LanternPost(n) end, "Light" },
	{ "FirePillar", function(n) return G.FirePillar(n) end, "Light" },
	{ "Shelter", function(n) return G.Shelter(n, 3, P.red) end, "Shelter" },
	{ "ShelterGold", function(n) return G.Shelter(n, 7, rgb(196, 132, 40)) end, "Shelter" },
	{ "Signpost", function(n) return G.Signpost(n) end, "Prop" },
	{ "Barrel", function(n) return G.Barrel(n) end, "Prop" },
	{ "Crate", function(n) return G.Crate(n) end, "Prop" },
	{ "OreCart", function(n) return G.OreCart(n, 2) end, "Prop" },
	{ "OrePile", function(n) return G.OrePile(n, 5) end, "Prop" },
	{ "Anvil", function(n) return G.Anvil(n) end, "Prop" },
	{ "SlagHeap", function(n) return G.SlagHeap(n, 6) end, "Prop" },
	{ "GreatForge", function(n) return G.GreatForge(n, 3) end, "Landmark" },
	{ "LavaFall", function(n) return G.LavaFall(n, 4) end, "Landmark" },
	{ "StoneBridge", function(n) return G.StoneBridge(n) end, "Forge" },
	{ "Smithy", function(n) return G.Smithy(n, 5) end, "Forge" },
	{ "Crane", function(n) return G.Crane(n) end, "Forge" },
	{ "CastingTrough", function(n) return G.CastingTrough(n) end, "Forge" },
	{ "Geyser", function(n) return G.Geyser(n) end, "Springs" },
	{ "Rimstone", function(n) return G.Rimstone(n, 3) end, "Springs" },
	{ "SulphurMound", function(n) return G.SulphurMound(n, 4) end, "Springs" },
	{ "MudPot", function(n) return G.MudPot(n, 5) end, "Springs" },
	{ "SteamVent", function(n) return G.SteamVent(n, 6) end, "Springs" },
	{ "FireTemple", function(n) return G.FireTemple(n) end, "Landmark" },
	{ "DragonStatue", function(n) return G.DragonStatue(n) end, "Temple" },
	{ "Obelisk", function(n) return G.Obelisk(n, 14, false, 1) end, "Temple" },
	{ "ObeliskBroken", function(n) return G.Obelisk(n, 14, true, 2) end, "Temple" },
	{ "Banner", function(n) return G.Banner(n) end, "Temple" },
	{ "DragonSkull", function(n) return G.DragonSkull(n) end, "Landmark" },
	{ "DragonRibs", function(n) return G.DragonRibs(n, 3) end, "Graveyard" },
	{ "Vertebrae", function(n) return G.Vertebrae(n, 4) end, "Graveyard" },
	{ "Bones", function(n) return G.Bones(n, 5) end, "Graveyard" },
	{ "Crag", function(n) return G.Crag(n, 3, 1) end, "Edge" },
	{ "Crag2", function(n) return G.Crag(n, 7, 2) end, "Edge" },
	{ "FarVolcano", function(n) return G.FarVolcano(n, 240, 150, 3) end, "Far" },
	{ "FarVolcanoGreat", function(n) return G.FarVolcano(n, 380, 240, 9) end, "Far" },
	{ "FarSpire", function(n) return G.FarSpire(n, 5) end, "Far" },
}

function G.Build()
	local root = SS:FindFirstChild("ArtKit") or Instance.new("Folder")
	root.Name = "ArtKit"
	root.Parent = SS
	local old = root:FindFirstChild("Volcano")
	if old then old:Destroy() end
	local f = Instance.new("Folder")
	f.Name = "Volcano"
	for _, d in ipairs(G.Defs) do
		local m = d[2](d[1])
		m:SetAttribute("Group", d[3])
		m.Parent = f
	end
	f.Parent = root
	return f
end

-- (re)builds only the named kit models in place; models already placed in the map are separate clones
function G.BuildOnly(names)
	local f = SS.ArtKit.Volcano
	for _, d in ipairs(G.Defs) do
		if table.find(names, d[1]) then
			local old = f:FindFirstChild(d[1])
			if old then old:Destroy() end
			local m = d[2](d[1])
			m:SetAttribute("Group", d[3])
			m.Parent = f
		end
	end
end

-- lays the kit out in rows on an ash slab far from the map (only one group when given; gap = extra spacing)
function G.Preview(origin, group, gap)
	gap = gap or 6
	origin = origin or Vector3.new(0, 300, 4000)
	local old = workspace:FindFirstChild("ArtKitPreview")
	if old then old:Destroy() end
	local pv = Instance.new("Model")
	pv.Name = "ArtKitPreview"
	local f = SS.ArtKit.Volcano
	part(pv, "Ground", CFrame.new(origin - Vector3.new(0, 1, 0)), Vector3.new(460, 2, 360), P.ashDark, SM)
	local x, z = -200, -150
	local rowH = 0
	for _, d in ipairs(G.Defs) do
		if d[3] ~= "Far" and d[3] ~= "Edge" and (not group or d[3] == group) then
			local m = f[d[1]]
			local r = m:GetAttribute("Radius")
			local w = math.max(r * 2 + gap, 10)
			if x + w > 220 then x = -200 z += rowH + gap rowH = 0 end
			local c = m:Clone()
			c:PivotTo(CFrame.new(origin + Vector3.new(x + w / 2, 0, z + w / 2)))
			c.Parent = pv
			x += w
			rowH = math.max(rowH, w)
		end
	end
	pv.Parent = workspace
	return pv
end

return G
