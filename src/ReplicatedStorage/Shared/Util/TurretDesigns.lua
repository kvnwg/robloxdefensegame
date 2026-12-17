-- TurretDesigns: signature models for the rare turrets (user request 2026-12-14: "higher rarity turrets should be
-- much bigger, and have very interesting designs. look at fantasy/scifi/steampunk ... and model after those").
-- Data.TurretDesigns picks a Design (+ Variant) per item; ItemModels calls TurretDesigns.Build for those items and
-- scales the finished model by the item's rarity (item.ModelScale). Plan: docs/design-review/turret-designs/PLAN.md.
--
-- Every builder works at scale 1 in the 4 x 5 x 4 turret hitbox (ground at y0 = -2.5) and follows the ItemModels
-- turret contract: a static base in the model, a Head model (yaw, K.newHead) holding a Barrel model (pitch). It
-- returns (muzzle tip position, head, opts { PitchBias, NoPitch }).
-- Moving parts: Models with attribute Spin (deg/s), Swing (deg, SwingSpeed) or Bob (studs, BobSpeed) about
-- SpinAxis (their PrimaryPart's space), animated by TurretAimController. Static base parts stay below the head
-- (or outside its sweep) so a turning head never cuts through them.
--
-- Shape language (PLAN.md): one dominant silhouette per weapon, visible mechanism, three material layers (dark
-- structure, warm/bright accent metal, one emissive focal point), chunky exaggerated proportions, secondary motion.
-- Glow colours go through neon() (saturated, so Neon keeps its hue instead of blooming to white); points, teeth,
-- spikes and crystals are real pyramids (four CornerWedgeParts), not turned boxes.

local TurretDesigns = {}

local MAT = Enum.Material
local SP, NEON, METAL = MAT.SmoothPlastic, MAT.Neon, MAT.Metal
local V3, CF, ANG, RAD = Vector3.new, CFrame.new, CFrame.Angles, math.rad
local TAU = math.pi * 2
local CYL = Enum.PartType.Cylinder
local WEDGE = Enum.PartType.Wedge

local function rgb(r, g, b) return Color3.fromRGB(r, g, b) end
local BRASS, BRASS_D, COPPER = rgb(214, 162, 72), rgb(150, 104, 44), rgb(194, 110, 64)
local IRON, IRON_D = rgb(64, 66, 78), rgb(38, 40, 50)
local GUN, CHROME = rgb(44, 50, 64), rgb(196, 204, 216)
local CERAMIC, BONE = rgb(236, 230, 214), rgb(232, 222, 196)
local WOODD, STONE, MARBLE = rgb(98, 64, 42), rgb(118, 114, 134), rgb(236, 234, 244)
local IVORY = rgb(246, 244, 252)
local GLASS, BLACK, WHITE = rgb(190, 226, 255), rgb(16, 16, 22), Color3.new(1, 1, 1)
local ICE = rgb(190, 232, 255)

local SOLID = { solid = true }
local SMALL = { shadow = false }
local HIDDEN = { transp = 1, shadow = false }
local SMOKE_TEX = "rbxasset://textures/particles/smoke_main.dds"
local SPARK_TEX = "rbxasset://textures/particles/sparkles_main.dds"

local K -- ItemModels helpers (part, cylY, ...), set by Build

local function P(m, n, size, cf, col, mat, o) return K.part(m, n, size, cf, col, mat, o) end
local function kp(t, v) return NumberSequenceKeypoint.new(t, v) end

-- a saturated version of c that Neon renders in colour (pale colours bloom to white)
local function neon(c, v)
	local h, s = c:ToHSV()
	if s < 0.12 then return c end
	return Color3.fromHSV(h, math.clamp(s * 1.2, 0.75, 1), v or 0.95)
end

---------------------------------------------------------------- shape helpers

-- ellipsoid filling the box
local function blob(m, n, size, cf, col, mat, o)
	local p = P(m, n, size, cf, col, mat or SP, o)
	local mesh = Instance.new("SpecialMesh")
	mesh.MeshType = Enum.MeshType.Sphere
	mesh.Parent = p
	return p
end

-- a CFrame at pos whose Y axis points along dir (for pyramids and gems)
local function aimY(pos, dir)
	dir = dir.Unit
	local up = math.abs(dir.Y) > 0.98 and Vector3.xAxis or Vector3.yAxis
	return CFrame.lookAt(pos, pos + dir, up) * ANG(-RAD(90), 0, 0)
end

-- box from point a to point b (w across, h up), e.g. struts, limbs, strings, feathers
local function bar(m, n, a, b, w, h, col, mat, o, up)
	local d = b - a
	if not up then up = math.abs(d.Unit.Y) > 0.98 and Vector3.zAxis or Vector3.yAxis end
	return P(m, n, V3(w, h, d.Magnitude), CFrame.lookAt((a + b) / 2, b, up), col, mat or METAL, o or SMALL)
end

local function cwedge(m, n, size, cf, col, mat, o)
	o = o or SMALL
	local p = Instance.new("CornerWedgePart")
	p.Name = n
	p.Size = size
	p.CFrame = cf
	p.Color = col
	p.Material = mat or SP
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.CastShadow = o.shadow ~= false and size.X * size.Y * size.Z > 4
	if o.transp then p.Transparency = o.transp end
	p.Parent = m
	return p
end

-- square pyramid: base w x w on cf, apex h along cf's Y (four corner wedges, apex corners meeting in the middle)
local QUAD = { { 1, 1, 90 }, { -1, 1, 0 }, { 1, -1, 180 }, { -1, -1, -90 } }
local function pyramid(m, n, w, h, cf, col, mat, o)
	local a = w / 2
	for _, q in ipairs(QUAD) do
		cwedge(m, n, V3(a, h, a), cf * CF(q[1] * a / 2, h / 2, q[2] * a / 2) * ANG(0, RAD(q[3]), 0), col, mat, o)
	end
end

-- crystal: square body turned 45 degrees with a pointed top and a shorter pointed foot; centred on cf, long axis Y
local function gem(m, n, w, h, cf, col, mat, o)
	mat = mat or NEON
	local tip = math.min(w * 0.95, h * 0.32)
	local foot = tip * 0.55
	local body = math.max(h - tip - foot, 0.05)
	local base = cf * CF(0, -h / 2 + foot, 0)
	P(m, n, V3(w, body, w), base * CF(0, body / 2, 0) * ANG(0, RAD(45), 0), col, mat, o or SMALL)
	pyramid(m, n, w, tip, base * CF(0, body, 0) * ANG(0, RAD(45), 0), col, mat, o)
	if not (o and o.foot == false) then pyramid(m, n, w, foot, base * ANG(math.pi, RAD(45), 0), col, mat, o) end
end

-- flat triangle in cf's XY plane: base w along X, apex h up cf's Y, t thick (two wedges)
local function blade(m, n, w, h, t, cf, col, mat, o)
	local wo = { shape = WEDGE, shadow = false, transp = o and o.transp }
	P(m, n, V3(t, h, w / 2), cf * CF(-w / 4, h / 2, 0) * ANG(0, RAD(90), 0), col, mat, wo)
	P(m, n, V3(t, h, w / 2), cf * CF(w / 4, h / 2, 0) * ANG(0, RAD(-90), 0), col, mat, wo)
end

-- five-pointed flat star facing cf's Z
local function star(m, n, r, cf, col, mat, o)
	mat = mat or NEON
	K.ball(m, n, r * 0.72, cf, col, mat, o or SMALL)
	for i = 0, 4 do
		blade(m, n, r * 0.62, r * 0.82, r * 0.24, cf * ANG(0, 0, i / 5 * TAU) * CF(0, r * 0.22, 0), col, mat, o)
	end
end

-- soft feather: an ellipsoid from a to b, w wide and t thick, its flat side facing `up`
local function feather(m, n, a, b, w, t, col, mat, up)
	local d = b - a
	return blob(m, n, V3(w, t, d.Magnitude), CFrame.lookAt((a + b) / 2, b, up or Vector3.zAxis), col, mat or SP, SMALL)
end

-- feathered wing facing Z: an arm bone from the shoulder S up and out (side sx), primary feathers hanging from it
-- (longest at the tip) and a row of coverts along the arm; s scales it
local function wing(m, S, sx, s, f1, f2, arm, armMat)
	local W = S + V3(sx * 1.05, 0.8, 0.2) * s
	local T = W + V3(sx * 0.8, 0.5, 0.15) * s
	local function along(u) return u < 0.55 and S:Lerp(W, u / 0.55) or W:Lerp(T, (u - 0.55) / 0.45) end
	bar(m, "WingArm", S, W, 0.22 * s, 0.22 * s, arm, armMat, SMALL, Vector3.zAxis)
	bar(m, "WingArm", W, T, 0.18 * s, 0.18 * s, arm, armMat, SMALL, Vector3.zAxis)
	K.ball(m, "WingWrist", 0.28 * s, CF(W), arm, armMat, SMALL)
	for i = 0, 8 do
		local u = i / 8
		local p = along(u)
		local dir = V3(sx * (0.15 + 0.6 * u), -1, 0.1).Unit
		feather(m, "Feather", p, p + dir * (0.6 + 1.25 * u) * s, 0.38 * s, 0.1 * s, i % 2 == 0 and f1 or f2, SP)
	end
	for i = 0, 5 do
		local p = along((i + 0.5) / 6) - V3(0, 0, 0.07 * s)
		feather(m, "Covert", p, p + V3(sx * 0.12, -0.55, -0.04) * s, 0.36 * s, 0.13 * s, arm, armMat)
	end
end

-- torus-like ring of box segments in the XZ plane of cf (normal = cf's Y axis); col can be a list of colours
local function ring(m, n, r, thick, width, cf, col, mat, segs, o, skip)
	segs = segs or math.clamp(math.floor(r * 11 + 0.5), 10, 30)
	local len = TAU * r / segs * 1.08
	for i = 0, segs - 1 do
		if not (skip and i % skip == skip - 1) then
			local c = typeof(col) == "table" and col[i % #col + 1] or col
			P(m, n, V3(len, width, thick), cf * ANG(0, i / segs * TAU, 0) * CF(0, 0, -r), c, mat, o or SMALL)
		end
	end
end

-- cog: disc along cf's X axis with teeth round the rim and a hub
local function gear(m, n, r, t, cf, col, mat, teeth, hub)
	mat = mat or METAL
	P(m, n, V3(t, r * 2, r * 2), cf, col, mat, { shape = CYL })
	teeth = teeth or math.clamp(math.floor(r * 9), 8, 20)
	for i = 0, teeth - 1 do
		P(m, n .. "Tooth", V3(t, r * 0.3, TAU * r / teeth * 0.5), cf * ANG(i / teeth * TAU, 0, 0) * CF(0, r * 1.1, 0), col, mat, SMALL)
	end
	P(m, n .. "Hub", V3(t + 0.08, r * 0.7, r * 0.7), cf, hub or BRASS, METAL, { shape = CYL, shadow = false })
end

local function pipe(m, pts, d, col, mat)
	for i = 1, #pts - 1 do
		bar(m, "Pipe", pts[i], pts[i + 1], d, d, col, mat or METAL)
		if i > 1 then K.ball(m, "PipeJoint", d * 1.3, CF(pts[i]), col, mat or METAL, SMALL) end
	end
end

-- rectangle frame round an axis (cf's Z), w x h
local function frame(m, n, cf, w, h, t, col, mat)
	P(m, n, V3(w + t, t, t * 1.5), cf * CF(0, h / 2, 0), col, mat, SMALL)
	P(m, n, V3(w + t, t, t * 1.5), cf * CF(0, -h / 2, 0), col, mat, SMALL)
	P(m, n, V3(t, h, t * 1.5), cf * CF(w / 2, 0, 0), col, mat, SMALL)
	P(m, n, V3(t, h, t * 1.5), cf * CF(-w / 2, 0, 0), col, mat, SMALL)
end

local function rivetRing(m, r, y, n, col)
	for i = 0, n - 1 do
		local a = i / n * TAU
		K.ball(m, "Rivet", 0.16, CF(math.cos(a) * r, y, math.sin(a) * r), col or BRASS, METAL, SMALL)
	end
end

local function rivetLine(m, a, b, n, col)
	for i = 0, n - 1 do
		K.ball(m, "Rivet", 0.15, CF(a:Lerp(b, n == 1 and 0.5 or i / (n - 1))), col or BRASS, METAL, SMALL)
	end
end

-- pressure gauge; cf's LookVector points out of the dial
local function gauge(m, cf, d)
	K.cylZ(m, "GaugeRim", d, 0.14, cf, BRASS, METAL, SMALL)
	K.cylZ(m, "GaugeFace", d * 0.78, 0.05, cf * CF(0, 0, -0.08), rgb(246, 240, 224), SP, SMALL)
	P(m, "GaugeNeedle", V3(0.05, d * 0.34, 0.03), cf * CF(0, 0, -0.12) * ANG(0, 0, RAD(-40)) * CF(0, d * 0.15, 0), rgb(210, 40, 40), SP, SMALL)
	K.ball(m, "GaugePin", 0.08, cf * CF(0, 0, -0.12), BRASS_D, METAL, SMALL)
end

-- glowing runes in a row along cf's X axis (bars, diamonds and dots, never a cross)
local function runes(m, cf, n, col, spacing)
	spacing = spacing or 0.32
	for i = 0, n - 1 do
		local at = cf * CF((i - (n - 1) / 2) * spacing, 0, 0)
		local k = i % 3
		if k == 0 then
			P(m, "Rune", V3(0.2, 0.2, 0.05), at * ANG(0, 0, RAD(45)), col, NEON, SMALL)
		elseif k == 1 then
			P(m, "Rune", V3(0.08, 0.32, 0.05), at * ANG(0, 0, RAD(18)), col, NEON, SMALL)
		else
			P(m, "Rune", V3(0.22, 0.08, 0.05), at * CF(0, 0.08, 0), col, NEON, SMALL)
			P(m, "Rune", V3(0.08, 0.08, 0.05), at * CF(0, -0.08, 0), col, NEON, SMALL)
		end
	end
end

-- an animated sub-model (Spin / Swing / Bob, see the header)
local function group(parent, name, pivot, attrs)
	local g = Instance.new("Model")
	g.Name = name
	g.Parent = parent
	g.PrimaryPart = P(g, "Pivot", V3(0.1, 0.1, 0.1), pivot, WHITE, SP, HIDDEN)
	for k, v in pairs(attrs or {}) do g:SetAttribute(k, v) end
	return g
end

-- an invisible point to hang emitters on
local function anchor(m, cf, size)
	return P(m, "FxPoint", size or V3(0.1, 0.1, 0.1), cf, WHITE, SP, HIDDEN)
end

---------------------------------------------------------------- particles

local function emitter(parent, props)
	local pe = Instance.new("ParticleEmitter")
	pe.Name = "DesignFx"
	pe.LightInfluence = 0
	for k, v in pairs(props) do pe[k] = v end
	pe.Parent = parent
	return pe
end

local function smoke(parent, col, rate, size)
	size = size or 0.45
	return emitter(parent, {
		Texture = SMOKE_TEX, Rate = rate or 2.5, Lifetime = NumberRange.new(1.4, 2.2), Speed = NumberRange.new(1.2, 2),
		SpreadAngle = Vector2.new(10, 10), Acceleration = V3(0.3, 0.5, 0), EmissionDirection = Enum.NormalId.Top,
		Size = NumberSequence.new({ kp(0, size * 0.6), kp(1, size * 2.6) }),
		Transparency = NumberSequence.new({ kp(0, 0.45), kp(1, 1) }), Color = ColorSequence.new(col or rgb(228, 228, 234)),
		RotSpeed = NumberRange.new(-40, 40), Rotation = NumberRange.new(0, 360), LightEmission = 0, LightInfluence = 1,
	})
end

local function sparks(parent, col, rate, size, speed)
	speed = speed or 3
	return emitter(parent, {
		Texture = SPARK_TEX, Rate = rate or 5, Lifetime = NumberRange.new(0.2, 0.45), Speed = NumberRange.new(speed, speed * 1.8),
		SpreadAngle = Vector2.new(180, 180), Size = NumberSequence.new({ kp(0, size or 0.35), kp(1, 0) }),
		Color = ColorSequence.new(col), LightEmission = 1,
	})
end

local function embers(parent, col, rate, up)
	return emitter(parent, {
		Texture = SPARK_TEX, Rate = rate or 4, Lifetime = NumberRange.new(1, 1.8), Speed = NumberRange.new(0.6, 1.4),
		SpreadAngle = Vector2.new(30, 30), Acceleration = V3(0, up or 1.5, 0), EmissionDirection = Enum.NormalId.Top,
		Size = NumberSequence.new({ kp(0, 0.22), kp(1, 0) }), Color = ColorSequence.new(col), LightEmission = 1,
	})
end

---------------------------------------------------------------- shared pieces

-- glowing tier band (Rare+), like the standard turrets' AccentRing
local function tierBand(b, d, y)
	if b.order >= 3 then K.cylY(b.m, "AccentRing", d, 0.12, CF(0, y, 0), b.L.Accent, b.L.AccentMat, SMALL) end
end

local function stack(m, base, d, h, col, smokeCol)
	K.cylY(m, "Stack", d, h, base * CF(0, h / 2, 0), col or IRON_D, METAL)
	K.cylY(m, "StackBand", d * 1.18, 0.12, base * CF(0, h * 0.35, 0), BRASS, METAL, SMALL)
	K.cylY(m, "StackCap", d * 1.5, 0.22, base * CF(0, h, 0), BRASS, METAL, SMALL)
	smoke(anchor(m, base * CF(0, h + 0.12, 0)), smokeCol, 2.5, d)
end

local function jar(m, cf, glow)
	K.cylY(m, "JarBase", 0.62, 0.14, cf * CF(0, 0.07, 0), BRASS, METAL, SMALL)
	K.cylY(m, "Jar", 0.5, 0.7, cf * CF(0, 0.5, 0), GLASS, MAT.Glass, { transp = 0.45, shadow = false })
	K.cylY(m, "JarCore", 0.24, 0.62, cf * CF(0, 0.5, 0), glow, NEON, SMALL)
	K.cylY(m, "JarCap", 0.58, 0.14, cf * CF(0, 0.92, 0), BRASS, METAL, SMALL)
	K.ball(m, "JarTerminal", 0.18, cf * CF(0, 1.06, 0), COPPER, METAL, SMALL)
end

local function orb(m, cf, d, col)
	K.ball(m, "Orb", d, cf, col, NEON, SMALL)
	K.ball(m, "OrbShell", d * 1.3, cf, GLASS, MAT.Glass, { transp = 0.62, shadow = false })
end

local function hexPrism(m, n, a, depth, cf, col, mat)
	for k = 0, 2 do
		P(m, n, V3(a, a * 1.732, depth), cf * ANG(0, 0, k * math.pi / 3), col, mat, SMALL)
	end
end

-- zig-zag lightning bolt through the points
local function bolt(m, pts, col, w)
	for i = 1, #pts - 1 do bar(m, "Bolt", pts[i], pts[i + 1], w or 0.09, w or 0.09, col, NEON) end
end

local Builders = {}
TurretDesigns.Builders = Builders

---------------------------------------------------------------- steampunk

-- SteamGatling: spinning six-barrel cluster, brass ammo drum, copper boiler with a smoking stack and a gauge.
-- Hive: the body is a big striped beehive with glowing entrances and buzzing glass wings.
Builders.SteamGatling = function(b)
	local m, y0, c, v = b.m, b.y0, b.c, b.v
	local hive = v == "Hive"
	K.cylY(m, "Foot", 3.7, 0.3, CF(0, y0 + 0.15, 0), IRON_D, METAL, SOLID)
	K.cylY(m, "Drum", 3.1, 0.95, CF(0, y0 + 0.77, 0), IRON, METAL, SOLID)
	K.cylY(m, "DrumBand", 3.18, 0.14, CF(0, y0 + 1.08, 0), b.tr, b.trm, SMALL)
	rivetRing(m, 1.56, y0 + 0.55, 14)
	K.cylY(m, "Turntable", 2.7, 0.2, CF(0, y0 + 1.34, 0), BRASS, METAL, SOLID)
	tierBand(b, 3.74, y0 + 0.32)

	local hy = y0 + 1.44
	local head, barrel, pivotAt = K.newHead(hy)
	if hive then
		local dark = rgb(52, 36, 24)
		local honey = rgb(255, 176, 30)
		for i, d in ipairs({ 2.2, 2.4, 2.36, 2.14, 1.78, 1.28, 0.7 }) do
			K.cylY(head, "Hive", d, 0.36, CF(0, hy + 0.18 + (i - 1) * 0.34, 0.4), i % 2 == 1 and c or dark, SP)
		end
		K.cylY(head, "HiveCap", 0.3, 0.26, CF(0, hy + 2.5, 0.4), dark, SP, SMALL)
		for _, a in ipairs({ 55, 125, 235, 305 }) do
			local r = RAD(a)
			local at = CF(math.cos(r) * 1.13, hy + 0.86, 0.4 + math.sin(r) * 1.13)
			P(head, "Entrance", V3(0.08, 0.32, 0.32), at * ANG(0, -r, 0), honey, NEON, { shape = CYL, shadow = false })
		end
		for i = 0, 2 do
			blob(head, "Honey", V3(0.24, 0.36 + i * 0.08, 0.2), CF(-0.5 + i * 0.5, hy + 0.12, -0.55 + math.abs(i - 1) * 0.12), honey, SP, SMALL)
		end
		for _, sx in ipairs({ -1, 1 }) do
			local wing = group(head, "Wing", CF(sx * 0.3, hy + 2.3, 0.75), { Swing = sx * 18, SwingSpeed = 24, SpinAxis = V3(0, 0, 1) })
			P(wing, "WingPane", V3(1.7, 0.05, 0.75), CF(sx * 1.1, hy + 2.42, 0.75) * ANG(0, sx * RAD(16), sx * RAD(14)),
				rgb(226, 244, 255), MAT.Glass, { transp = 0.3, shadow = false })
			P(wing, "WingVein", V3(1.5, 0.07, 0.06), CF(sx * 1.05, hy + 2.43, 0.75) * ANG(0, sx * RAD(16), sx * RAD(14)), dark, SP, SMALL)
		end
		sparks(anchor(head, CF(0, hy + 1.2, 0.4), V3(2, 1.5, 2)), honey, 3, 0.18, 1.5)
	else
		local paint = c:Lerp(IRON, 0.45)
		P(head, "Housing", V3(1.9, 1.3, 2.1), CF(0, hy + 0.7, -0.1), paint, METAL)
		P(head, "HousingLid", V3(1.62, 0.18, 1.82), CF(0, hy + 1.43, -0.1), b.tr, b.trm, SMALL)
		for _, sx in ipairs({ -1, 1 }) do
			for _, z in ipairs({ -0.92, 0.72 }) do
				P(head, "Strap", V3(0.08, 1.34, 0.24), CF(sx * 0.97, hy + 0.7, z), BRASS, METAL, SMALL)
			end
			rivetLine(head, V3(sx * 0.99, hy + 0.3, -0.5), V3(sx * 0.99, hy + 0.3, 0.3), 3)
			rivetLine(head, V3(sx * 0.99, hy + 1.1, -0.5), V3(sx * 0.99, hy + 1.1, 0.3), 3)
		end
		K.cylX(head, "AmmoDrum", 1.25, 0.66, CF(-1.3, hy + 0.72, -0.2), BRASS, METAL)
		K.cylX(head, "AmmoDrumFace", 0.95, 0.7, CF(-1.3, hy + 0.72, -0.2), BRASS_D, METAL, SMALL)
		K.cylX(head, "AmmoDrumHub", 0.34, 0.78, CF(-1.3, hy + 0.72, -0.2), IRON_D, METAL, SMALL)
		P(head, "Feed", V3(0.5, 0.3, 0.5), CF(-0.92, hy + 1.02, -0.55), IRON_D, METAL, SMALL)
		K.cylX(head, "Boiler", 1.4, 1.8, CF(0, hy + 0.85, 1.32), COPPER, METAL)
		for _, x in ipairs({ -0.55, 0.55 }) do K.cylX(head, "BoilerBand", 1.5, 0.12, CF(x, hy + 0.85, 1.32), BRASS, METAL, SMALL) end
		for _, sx in ipairs({ -1, 1 }) do K.cylX(head, "BoilerEnd", 1.2, 0.12, CF(sx * 0.94, hy + 0.85, 1.32), BRASS_D, METAL, SMALL) end
		stack(head, CF(0.45, hy + 1.45, 1.4), 0.4, 1.15)
		gauge(head, CF(-0.4, hy + 1.6, 0.95) * ANG(RAD(125), 0, 0), 0.62)
		pipe(head, { V3(0.5, hy + 1.4, 0.85), V3(0.5, hy + 1.62, 0.45), V3(0.5, hy + 1.52, -0.2) }, 0.16, COPPER)
	end

	local pv = pivotAt(0.75, -0.8)
	K.cylZ(barrel, "Breech", 1.2, 0.7, pv * CF(0, 0, -0.05), IRON, METAL)
	K.cylZ(barrel, "BreechRing", 1.34, 0.14, pv * CF(0, 0, -0.38), BRASS, METAL, SMALL)
	local rotor = group(barrel, "Rotor", pv * CF(0, 0, -1.4), { Spin = 140, SpinAxis = V3(0, 0, 1) })
	for i = 0, 5 do
		local a = i / 6 * TAU
		local x, y = math.cos(a) * 0.36, math.sin(a) * 0.36
		K.cylZ(rotor, "Gun", 0.28, 2.2, pv * CF(x, y, -1.55), IRON_D, METAL, SMALL)
		K.cylZ(rotor, "Bore", 0.17, 0.05, pv * CF(x, y, -2.66), BLACK, SP, SMALL)
	end
	K.cylZ(rotor, "Spindle", 0.3, 2.3, pv * CF(0, 0, -1.5), BRASS, METAL, SMALL)
	for _, z in ipairs({ -0.85, -2.05 }) do K.cylZ(rotor, "Clamp", 1.12, 0.16, pv * CF(0, 0, z), BRASS, METAL, SMALL) end
	ring(rotor, "MuzzleRing", 0.5, 0.14, 0.18, pv * CF(0, 0, -2.52) * ANG(RAD(90), 0, 0), b.tr, b.trm, 12)
	return (pv * CF(0, 0, -2.75)).Position, head
end

-- BoilerMortar: squat flared mortar (pre-tilted up) in riveted cheeks on a cog ring, boiler + stack behind.
-- Sand / Magma / Battery (three long splayed tubes) / Maw (teeth) / Mushroom (toadstool boiler) / Thumper (piston
-- hammer) / Seraph (azure, pearl and gold, a ruff of feathers round a golden bore, a marble altar flame under a
-- turning halo, two feathered wings, golden motes drifting down).
Builders.BoilerMortar = function(b)
	local m, y0, c, v = b.m, b.y0, b.c, b.v
	local magma = v == "Magma" or v == "Battery"
	local seraph = v == "Seraph"
	local body, bodyMat = IRON, METAL
	if magma then body, bodyMat = rgb(58, 46, 50), MAT.Basalt
	elseif v == "Sand" then body, bodyMat = rgb(214, 172, 112), SP
	elseif v == "Mushroom" then body, bodyMat = rgb(86, 76, 60), METAL
	elseif seraph then body, bodyMat = rgb(86, 120, 192), SP end -- azure: an ivory body washed out in full sun
	local glow = magma and rgb(255, 96, 20) or (seraph and rgb(255, 176, 64) or neon(c))
	local cog = magma and rgb(40, 32, 36) or (seraph and rgb(150, 178, 222) or IRON_D)

	K.cylY(m, "Cog", 3.5, 0.5, CF(0, y0 + 0.25, 0), cog, magma and MAT.Basalt or (seraph and SP or METAL), SOLID)
	for i = 0, 15 do
		P(m, "CogTooth", V3(0.5, 0.42, 0.42), CF(0, y0 + 0.25, 0) * ANG(0, i / 16 * TAU, 0) * CF(0, 0, -1.8),
			seraph and body or cog, seraph and SP or METAL, SMALL)
	end
	K.cylY(m, "CogRim", 3.0, 0.1, CF(0, y0 + 0.55, 0), b.tr, b.trm, SMALL)
	local pearl = rgb(232, 234, 244) -- Seraph: pearl drum and cheeks on the azure body
	K.cylY(m, "Drum", 2.4, 0.55, CF(0, y0 + 0.85, 0), seraph and pearl or body, bodyMat, SOLID)
	rivetRing(m, 1.21, y0 + 0.98, 10, seraph and b.tr or nil)
	tierBand(b, 2.44, y0 + 0.64)
	for i = 0, 3 do
		local a = i / 4 * TAU + TAU / 8
		local x, z = math.cos(a) * 1.5, math.sin(a) * 1.5
		K.cylY(m, "Piston", 0.42, 0.55, CF(x, y0 + 0.8, z), seraph and body or BRASS, seraph and SP or METAL)
		K.cylY(m, "PistonRod", 0.18, 0.3, CF(x, y0 + 1.2, z), seraph and b.tr or CHROME, seraph and b.trm or METAL, SMALL)
	end
	if magma then
		for i = 0, 5 do
			P(m, "LavaCrack", V3(0.07, 0.4, 0.07), CF(0, y0 + 0.85, 0) * ANG(0, i / 6 * TAU + 0.3, 0) * CF(0, 0, -1.21) * ANG(0, 0, RAD(20)), glow, NEON, SMALL)
		end
	end

	local hy = y0 + 1.2
	local head, barrel, pivotAt = K.newHead(hy)
	for _, sx in ipairs({ -1, 1 }) do
		P(head, "Cheek", V3(0.3, 1.3, 1.5), CF(sx * 1.08, hy + 0.7, -0.1), seraph and pearl or body, bodyMat)
		P(head, "CheekCap", V3(0.34, 0.14, 1.54), CF(sx * 1.08, hy + 1.4, -0.1), b.tr, b.trm, SMALL)
		rivetLine(head, V3(sx * 1.24, hy + 0.3, -0.65), V3(sx * 1.24, hy + 0.3, 0.45), 3, seraph and b.tr or nil)
		K.cylX(head, "Trunnion", 0.55, 0.2, CF(sx * 1.3, hy + 1.0, -0.1), seraph and IVORY or BRASS, seraph and SP or METAL, SMALL)
	end
	if v == "Thumper" then
		K.cylY(head, "RamCylinder", 1.0, 1.2, CF(0, hy + 0.6, 1.25), IRON, METAL)
		K.cylY(head, "RamCollar", 1.12, 0.14, CF(0, hy + 1.2, 1.25), BRASS, METAL, SMALL)
		local ram = group(head, "Ram", CF(0, hy + 1.75, 1.25), { Bob = 0.22, BobSpeed = 3 })
		K.cylY(ram, "RamRod", 0.36, 1.1, CF(0, hy + 1.75, 1.25), CHROME, METAL, SMALL)
		P(ram, "Hammer", V3(1.35, 0.55, 1.1), CF(0, hy + 2.5, 1.25), c:Lerp(IRON, 0.3), METAL)
		P(ram, "HammerFace", V3(1.42, 0.12, 1.16), CF(0, hy + 2.2, 1.25), b.tr, b.trm, SMALL)
		for i = 0, 3 do K.cylY(head, "Spring", 0.7, 0.07, CF(0, hy + 1.32 + i * 0.16, 1.25), COPPER, METAL, SMALL) end
	elseif v == "Mushroom" then
		K.cylY(head, "Stem", 0.8, 1.3, CF(0, hy + 0.65, 1.25), CERAMIC, SP)
		blob(head, "Cap", V3(2.1, 1.0, 2.1), CF(0, hy + 1.55, 1.15), c, SP)
		for i = 0, 5 do
			local a = i / 6 * TAU
			blob(head, "Spot", V3(0.36, 0.14, 0.36), CF(0, hy + 1.55, 1.15) * ANG(0, a, 0) * CF(0, 0.38, -0.62) * ANG(RAD(-28), 0, 0), WHITE, SP, SMALL)
		end
		embers(anchor(head, CF(0, hy + 1.9, 1.15), V3(1.4, 0.2, 1.4)), neon(c), 3, 0.6)
	elseif seraph then
		-- a marble altar with a flame behind the barrel, a dawn halo turning over it, two feathered wings
		K.cylY(head, "Altar", 1.05, 1.1, CF(0, hy + 0.55, 1.25), MARBLE, SP)
		for _, y in ipairs({ 0.1, 1.1 }) do K.cylY(head, "AltarBand", 1.2, 0.14, CF(0, hy + y, 1.25), b.tr, b.trm, SMALL) end
		K.ball(head, "AltarFlame", 0.55, CF(0, hy + 1.38, 1.25), glow, NEON, SMALL)
		embers(anchor(head, CF(0, hy + 1.5, 1.25)), glow, 3, 0.8)
		local hc = CF(0, hy + 2.05, 1.3) * ANG(RAD(90), 0, 0)
		local halo = group(head, "Halo", hc, { Spin = 18 })
		ring(halo, "Halo", 0.78, 0.11, 0.1, hc, glow, NEON, 18)
		for i = 0, 7 do
			local a = i / 8 * TAU
			pyramid(halo, "HaloRay", 0.18, 0.34, aimY(hc * V3(math.cos(a) * 0.86, 0, math.sin(a) * 0.86), hc:VectorToWorldSpace(V3(math.cos(a), 0, math.sin(a)))), b.tr, b.trm)
		end
		for _, sx in ipairs({ -1, 1 }) do
			local S = V3(sx * 1.05, hy + 1.3, 0.5)
			local g = group(head, "Wing", CF(S), { Swing = sx * 5, SwingSpeed = 1.0, SpinAxis = V3(0, 0, 1) })
			wing(g, S, sx, 0.88, rgb(228, 232, 246), rgb(246, 224, 168), b.tr, b.trm) -- a shade under white: pure ivory bloomed out in full sun
			K.ball(g, "Shoulder", 0.38, CF(S), b.tr, b.trm, SMALL)
		end
		-- golden motes drifting down like feathers
		emitter(anchor(head, CF(0, hy + 2.7, 0.4), V3(3.2, 0.2, 1.8)), {
			Texture = SPARK_TEX, Rate = 3, Lifetime = NumberRange.new(2.2, 3.2), Speed = NumberRange.new(0.2, 0.5),
			SpreadAngle = Vector2.new(50, 50), Acceleration = V3(0, -0.5, 0), EmissionDirection = Enum.NormalId.Bottom,
			Size = NumberSequence.new({ kp(0, 0), kp(0.2, 0.24), kp(1, 0.08) }), Color = ColorSequence.new(rgb(255, 236, 170)),
			LightEmission = 0.8, RotSpeed = NumberRange.new(-60, 60), Rotation = NumberRange.new(0, 360),
		})
	elseif v ~= "Battery" then
		local boilerCol, boilerMat = magma and body or COPPER, magma and bodyMat or METAL
		K.cylY(head, "Boiler", 1.25, 1.4, CF(0, hy + 0.7, 1.25), boilerCol, boilerMat)
		for _, y in ipairs({ 0.35, 1.05 }) do
			K.cylY(head, "BoilerBand", 1.35, 0.12, CF(0, hy + y, 1.25), magma and glow or BRASS, magma and NEON or METAL, SMALL)
		end
		K.ball(head, "BoilerDome", 1.25, CF(0, hy + 1.4, 1.25), boilerCol, boilerMat)
		stack(head, CF(0.32, hy + 1.65, 1.3), 0.3, 0.8, nil, magma and rgb(70, 60, 60) or nil)
		gauge(head, CF(-0.42, hy + 0.85, 1.85) * ANG(0, math.pi, 0), 0.5)
		if magma then embers(anchor(head, CF(0.32, hy + 2.5, 1.3)), glow, 4) end
	end

	local pv = pivotAt(1.0, -0.1)
	K.cylX(barrel, "Axle", 0.4, 2.1, pv, BRASS, METAL, SMALL)
	local tilt = pv * ANG(RAD(v == "Battery" and 28 or 40), 0, 0) -- mortars rest pointing up
	local tip
	if v == "Battery" then
		-- three long tubes splayed outward like a firework rack
		for i, x in ipairs({ -0.6, 0, 0.6 }) do
			local t = tilt * CF(x, 0, 0.1) * ANG(0, RAD(-x * 20), 0)
			local d = 0.74
			K.cylZ(barrel, "Tube", d, 2.0, t * CF(0, 0, -0.55), body, bodyMat)
			for _, z in ipairs({ -0.1, -1.0 }) do K.cylZ(barrel, "Band", d + 0.12, 0.14, t * CF(0, 0, z), glow, NEON, SMALL) end
			K.cylZ(barrel, "Mouth", d + 0.24, 0.26, t * CF(0, 0, -1.55), b.tr, b.trm, SMALL)
			K.cylZ(barrel, "Bore", d * 0.7, 0.05, t * CF(0, 0, -1.69), glow, NEON, SMALL)
			if i == 2 then tip = (t * CF(0, 0, -1.7)).Position end
		end
		embers(anchor(barrel, tilt * CF(0, 0, -1.6), V3(1.6, 0.3, 0.3)), glow, 6)
		return tip, head
	end
	local d = 1.5
	K.ball(barrel, "Breech", d * 1.05, tilt * CF(0, 0, 0.3), body, bodyMat)
	K.cylZ(barrel, "Tube", d, 1.4, tilt * CF(0, 0, -0.35), body, bodyMat)
	K.cylZ(barrel, "Band", d + 0.14, 0.16, tilt * CF(0, 0, -0.05), magma and glow or (seraph and b.tr or BRASS),
		magma and NEON or (seraph and b.trm or METAL), SMALL)
	if seraph then
		K.cylZ(barrel, "Mouth", d + 0.4, 0.36, tilt * CF(0, 0, -1.1), body, SP)
		K.cylZ(barrel, "MouthBand", d + 0.46, 0.1, tilt * CF(0, 0, -0.98), b.tr, b.trm, SMALL)
	else
		K.cylZ(barrel, "Mouth", d + 0.4, 0.36, tilt * CF(0, 0, -1.1), b.tr, b.trm)
	end
	local hot = magma or v == "Maw" or seraph
	if seraph then
		-- a ruff of feathers round the mouth
		local up = tilt.LookVector
		for i = 0, 9 do
			local a = i / 10 * TAU
			local at = (tilt * CF(math.cos(a) * 0.9, math.sin(a) * 0.9, -1.02)).Position
			local out = tilt:VectorToWorldSpace(V3(math.cos(a), math.sin(a), 0.35)).Unit
			feather(barrel, "Ruff", at, at + out * 0.62, 0.34, 0.08, i % 2 == 0 and rgb(232, 234, 244) or rgb(132, 168, 226), SP, up)
		end
	end
	K.cylZ(barrel, "Bore", d * 0.75, 0.05, tilt * CF(0, 0, -1.29), hot and (v == "Maw" and rgb(255, 50, 40) or glow) or BLACK, hot and NEON or SP, SMALL)
	if magma then
		for k = 0, 2 do
			P(barrel, "LavaCrack", V3(0.06, 0.06, 0.9), tilt * CF(0, 0, -0.4) * ANG(0, 0, k * TAU / 3 + 0.4) * CF(0, d / 2, 0), glow, NEON, SMALL)
		end
	end
	if v == "Maw" then
		for i = 0, 9 do
			local a = i / 10 * TAU
			local rim = tilt * CF(math.cos(a) * 0.72, math.sin(a) * 0.72, -1.3)
			pyramid(barrel, "Tooth", 0.22, 0.32, aimY(rim.Position, -(tilt:VectorToWorldSpace(V3(math.cos(a), math.sin(a), 0)))), BONE, SP)
		end
	end
	return (tilt * CF(0, 0, -1.3)).Position, head
end

-- ClockworkCannon: long brass cannon on a wooden carriage with big cog wheels, a gearbox with turning cogs and a
-- wind-up key on its back. Bog (verdigris, moss, slime) / Glacier (ice) / Meteor (molten rock) / Kraken (a kraken
-- clutching the barrel) / Nova (a dark violet howitzer with a dying star caged in its breech, gimbal rings turning
-- round it, a starburst muzzle with a white-hot bore and embers).
Builders.ClockworkCannon = function(b)
	local m, y0, c, v = b.m, b.y0, b.c, b.v
	local wood, deckMat = WOODD, MAT.WoodPlanks
	local tube, tubeMat = BRASS, METAL
	local wheel = BRASS
	if v == "Bog" then
		wood, tube, wheel = rgb(78, 66, 44), rgb(96, 128, 96), rgb(120, 140, 100)
	elseif v == "Glacier" then
		wood, deckMat, tube, tubeMat, wheel = rgb(110, 122, 146), MAT.Slate, rgb(150, 210, 245), MAT.Ice, CHROME
	elseif v == "Meteor" then
		wood, deckMat, tube, wheel = rgb(56, 46, 48), MAT.Basalt, rgb(58, 54, 62), rgb(90, 80, 84)
	elseif v == "Kraken" then
		wood = rgb(70, 52, 40)
	elseif v == "Nova" then
		wood, deckMat, tube, tubeMat, wheel = rgb(38, 30, 62), SP, rgb(52, 40, 82), SP, b.tr
	end
	local nova = v == "Nova"

	P(m, "Deck", V3(3.6, 0.45, 3.6), CF(0, y0 + 0.225, 0), wood, deckMat, SOLID)
	P(m, "DeckCap", V3(3.3, 0.12, 3.3), CF(0, y0 + 0.5, 0), K.lighter(wood, 0.15), deckMat, SOLID)
	for _, s in ipairs({ { 1, 1 }, { 1, -1 }, { -1, 1 }, { -1, -1 } }) do
		P(m, "Bracket", V3(0.5, 0.5, 0.5), CF(s[1] * 1.6, y0 + 0.25, s[2] * 1.6), IRON, METAL, SMALL)
	end
	K.cylY(m, "Pivot", 2.4, 0.5, CF(0, y0 + 0.8, 0), IRON, METAL, SOLID)
	K.cylY(m, "Turntable", 2.6, 0.16, CF(0, y0 + 1.06, 0), BRASS, METAL, SOLID)
	tierBand(b, 2.44, y0 + 0.72)

	local hy = y0 + 1.14
	local head, barrel, pivotAt = K.newHead(hy)
	for _, sx in ipairs({ -1, 1 }) do
		P(head, "Cheek", V3(0.34, 1.15, 2.3), CF(sx * 0.9, hy + 0.6, 0.15), wood, nova and SP or MAT.Wood)
		P(head, "CheekStrap", V3(0.38, 0.12, 2.34), CF(sx * 0.9, hy + 1.12, 0.15), IRON, METAL, SMALL)
		gear(head, "Wheel", 0.72, 0.26, CF(sx * 1.25, hy + 0.85, 0.35), wheel, METAL, 12, IRON)
	end
	P(head, "Gearbox", V3(1.4, 0.85, 0.7), CF(0, hy + 0.5, 1.45), IRON, METAL)
	P(head, "GearboxLid", V3(1.48, 0.12, 0.78), CF(0, hy + 0.98, 1.45), BRASS, METAL, SMALL)
	local g1 = group(head, "Cog", CF(-0.3, hy + 0.5, 1.86) * ANG(0, RAD(90), 0), { Spin = 40, SpinAxis = V3(1, 0, 0) })
	gear(g1, "Cog", 0.3, 0.1, CF(-0.3, hy + 0.5, 1.86) * ANG(0, RAD(90), 0), BRASS, METAL, 9, IRON)
	local g2 = group(head, "Cog", CF(0.22, hy + 0.62, 1.86) * ANG(0, RAD(90), 0), { Spin = -58, SpinAxis = V3(1, 0, 0) })
	gear(g2, "Cog", 0.21, 0.1, CF(0.22, hy + 0.62, 1.86) * ANG(0, RAD(90), 0), COPPER, METAL, 7, IRON)
	local key = group(head, "Key", CF(0, hy + 0.55, 1.8), { Spin = 30, SpinAxis = V3(0, 0, 1) })
	K.cylZ(key, "KeyShaft", 0.14, 0.55, CF(0, hy + 0.55, 2.05), BRASS, METAL, SMALL)
	for _, sx in ipairs({ -1, 1 }) do
		blob(key, "KeyBow", V3(0.5, 0.4, 0.1), CF(sx * 0.26, hy + 0.55, 2.34), BRASS, METAL, SMALL)
	end

	local pv = pivotAt(0.85, 0.05)
	K.cylX(barrel, "Trunnion", 0.36, 2.0, pv, BRASS, METAL, SMALL)
	if nova then
		-- a dying star caged in the breech, two gimbal rings turning round it
		local sc = pv * CF(0, 0, 0.55)
		K.ball(barrel, "NovaCore", 0.92, sc, rgb(255, 240, 210), NEON, SMALL)
		K.ball(barrel, "NovaCorona", 1.22, sc, rgb(255, 120, 50), NEON, { transp = 0.5, shadow = false })
		local r1 = sc * ANG(RAD(90), 0, 0)
		ring(group(barrel, "Gimbal", r1, { Spin = 70 }), "Gimbal", 0.64, 0.07, 0.1, r1, b.tr, b.trm, 16)
		local r2 = sc * ANG(RAD(90 - 35), 0, 0)
		ring(group(barrel, "Gimbal", r2, { Spin = -100 }), "Gimbal", 0.56, 0.06, 0.08, r2, { rgb(255, 150, 60), WHITE }, NEON, 14, nil, 2)
		embers(anchor(barrel, sc, V3(0.8, 0.8, 0.8)), rgb(255, 170, 80), 4, 0.8)
	else
		K.ball(barrel, "Breech", 1.2, pv * CF(0, 0, 0.55), tube, tubeMat)
		K.ball(barrel, "Knob", 0.42, pv * CF(0, 0, 1.22), b.tr, b.trm, SMALL)
	end
	K.cylZ(barrel, "Reinforce", 1.2, 1.5, pv * CF(0, 0, -0.15), tube, tubeMat)
	K.cylZ(barrel, "Chase", 0.98, 1.6, pv * CF(0, 0, -1.65), tube, tubeMat)
	K.cylZ(barrel, "Ring", 1.32, 0.16, pv * CF(0, 0, -0.9), b.tr, b.trm, SMALL)
	K.cylZ(barrel, "Ring", 1.1, 0.14, pv * CF(0, 0, -2.2), b.tr, b.trm, SMALL)
	K.cylZ(barrel, "Muzzle", 1.38, 0.38, pv * CF(0, 0, -2.6), b.tr, b.trm)
	K.cylZ(barrel, "Bore", 0.74, 0.05, pv * CF(0, 0, -2.8), nova and rgb(255, 230, 190) or BLACK, nova and NEON or SP, SMALL)
	P(barrel, "Sight", V3(0.12, 0.26, 0.12), pv * CF(0, 0.58, -2.3), b.tr, b.trm, SMALL)

	if v == "Bog" then
		for i, p in ipairs({ { 1.2, 0.9 }, { -1.3, -1.1 }, { -1.1, 1.3 }, { 1.4, -1.2 } }) do
			blob(m, "Moss", V3(0.9 - i * 0.08, 0.35, 0.8), CF(p[1], y0 + 0.6, p[2]), rgb(86, 140, 60), MAT.Grass, SMALL)
		end
		blob(barrel, "Moss", V3(0.7, 0.3, 0.9), pv * CF(0.2, 0.55, -0.4), rgb(86, 140, 60), MAT.Grass, SMALL)
		blob(barrel, "Slime", V3(0.36, 0.5, 0.3), pv * CF(0, -0.5, -2.65), rgb(120, 255, 60), NEON, SMALL)
		embers(anchor(barrel, pv * CF(0, 0, -2.85)), rgb(140, 255, 90), 2, 0.4)
	elseif v == "Glacier" then
		for i = 0, 5 do
			local a = i / 6 * TAU
			local at = pv * CF(math.cos(a) * 0.62, math.sin(a) * 0.62, -2.55)
			gem(barrel, "Ice", 0.24, 0.75, aimY(at.Position, pv:VectorToWorldSpace(V3(math.cos(a), math.sin(a), -0.6))) * CF(0, 0.3, 0), ICE, MAT.Ice, SMALL)
		end
		gem(barrel, "IceShot", 0.42, 0.75, aimY((pv * CF(0, 0, -2.8)).Position, pv.LookVector), rgb(80, 200, 255), NEON)
		for i = 0, 6 do
			pyramid(m, "Icicle", 0.2, 0.45, CF(-1.5 + i * 0.5, y0 + 0.02, -1.82) * ANG(math.pi, 0, 0), ICE, MAT.Ice)
		end
		embers(anchor(barrel, pv * CF(0, 0, -2.8)), rgb(220, 245, 255), 2, -0.4)
	elseif v == "Meteor" then
		K.ball(barrel, "Meteor", 0.66, pv * CF(0, 0, -2.72), rgb(255, 100, 20), NEON, SMALL)
		for k = 0, 3 do
			P(barrel, "Crack", V3(0.06, 0.06, 1.1), pv * CF(0, 0, -1.2) * ANG(0, 0, k * TAU / 4 + 0.5) * CF(0, 0.5, 0), rgb(255, 100, 20), NEON, SMALL)
		end
		embers(anchor(barrel, pv * CF(0, 0, -2.8)), rgb(255, 140, 50), 5)
	elseif nova then
		-- a starburst round the muzzle, glowing seams down the barrel
		for i = 0, 7 do
			local a = i / 8 * TAU + TAU / 16
			local at = (pv * CF(math.cos(a) * 0.62, math.sin(a) * 0.62, -2.72)).Position
			pyramid(barrel, "Burst", 0.22, i % 2 == 0 and 0.62 or 0.4, aimY(at, pv:VectorToWorldSpace(V3(math.cos(a), math.sin(a), -0.7))),
				i % 2 == 0 and rgb(255, 200, 110) or rgb(255, 120, 60), NEON)
		end
		for k = 0, 3 do
			P(barrel, "Seam", V3(0.06, 0.06, 1.3), pv * CF(0, 0, -1.6) * ANG(0, 0, k * TAU / 4 + TAU / 8) * CF(0, 0.49, 0), rgb(255, 140, 60), NEON, SMALL)
		end
		embers(anchor(barrel, pv * CF(0, 0, -2.85)), rgb(255, 160, 70), 6)
	elseif v == "Kraken" then
		-- a kraken squatting on the breech, two tentacles wound round the brass barrel
		local skin, dark, sucker = c, K.darker(c, 0.6), K.lighter(c, 0.55)
		blob(barrel, "Mantle", V3(1.5, 1.75, 1.55), pv * CF(0, 1.45, 0.75) * ANG(RAD(-28), 0, 0), skin, SP)
		blob(barrel, "KrakenHead", V3(1.75, 1.2, 1.5), pv * CF(0, 0.82, 0.2), skin, SP)
		for i = 0, 4 do
			blob(barrel, "Spot", V3(0.3, 0.3, 0.12), pv * CF(-0.45 + (i % 3) * 0.45, 1.3 + (i % 2) * 0.45, 0.5 + (i % 2) * 0.3) * ANG(RAD(-50), 0, 0), dark, SP, SMALL)
		end
		for _, sx in ipairs({ -1, 1 }) do
			blob(barrel, "Brow", V3(0.62, 0.3, 0.5), pv * CF(sx * 0.5, 1.2, -0.3) * ANG(0, 0, sx * RAD(-15)), dark, SP, SMALL)
			K.ball(barrel, "Eye", 0.5, pv * CF(sx * 0.5, 0.95, -0.42), rgb(255, 214, 60), NEON, SMALL)
			P(barrel, "Pupil", V3(0.34, 0.09, 0.06), pv * CF(sx * 0.5, 0.95, -0.68), BLACK, SP, SMALL)
		end
		for _, sx in ipairs({ -1, 1 }) do
			local a0 = sx == 1 and RAD(20) or RAD(160)
			for k = 0, 25 do
				local t = k / 25
				local a = a0 - sx * t * TAU * 1.1
				local d = 0.48 - t * 0.3
				local r = 0.58 + d * 0.35
				local at = pv * CF(math.cos(a) * r, math.sin(a) * r, -0.1 - t * 2.25)
				K.ball(barrel, "Tentacle", d, at, skin, SP, SMALL)
				if k % 3 == 1 then K.ball(barrel, "Sucker", d * 0.42, at * CF(0, -d * 0.36, 0), sucker, SP, SMALL) end
			end
		end
		for i, p in ipairs({ { 1.45, 1.2 }, { -1.45, -1.25 }, { 1.4, -1.3 }, { -1.35, 1.3 } }) do
			local out = V3(p[1], 0, p[2]).Unit
			for k = 0, 6 do
				local t = k / 6
				local curl = t * 2.6
				local pos = V3(p[1], y0 + 0.55, p[2]) + out * (math.sin(curl) * 0.35) + V3(0, (1 - math.cos(curl)) * 0.32, 0)
				K.ball(m, "Tentacle", 0.46 - t * 0.28, CF(pos), skin, SP, SMALL)
			end
		end
	end
	return (pv * CF(0, 0, -2.85)).Position, head, { PitchBias = 8 }
end

-- TeslaTower: stepped plinth with capacitor jars, ceramic insulators, copper coil, a spiked brass crown and a
-- crackling orb. Totem (painted thunderbird totem + storm cloud), Spire (twisted spire + orbiting rune rings), Eel
-- (a glowing eel coiled round a copper coil), Choir (marble column + ring of golden horns), Cyclone (a spinning
-- tornado funnel over clouds), Chime (gothic chime tower), Quasar (floating crystal spire + counter-rotating rings),
-- Starstorm (a night-violet coil banded in gold and light, a spiked star crown, three stars circling the orb with
-- lightning leaping between them, nebula haze at its foot).
Builders.TeslaTower = function(b)
	local m, y0, c, v = b.m, b.y0, b.c, b.v
	local glow = v == "Starstorm" and rgb(178, 168, 255) or neon(c) -- neon() turns a pale lavender hot pink
	local baseCol, baseMat = IRON, METAL
	if v == "Totem" then baseCol, baseMat = STONE, MAT.Slate
	elseif v == "Eel" then baseCol, baseMat = rgb(74, 80, 56), MAT.Slate
	elseif v == "Choir" or v == "Cyclone" then baseCol, baseMat = MARBLE, SP
	elseif v == "Chime" then baseCol, baseMat = rgb(62, 58, 78), MAT.Slate
	elseif v == "Quasar" then baseCol, baseMat = rgb(30, 26, 44), SP
	elseif v == "Spire" then baseCol, baseMat = rgb(52, 54, 72), METAL
	elseif v == "Starstorm" then baseCol, baseMat = rgb(28, 24, 50), SP end

	K.cylY(m, "Step1", 3.6, 0.4, CF(0, y0 + 0.2, 0), K.darker(baseCol, 0.75), baseMat, SOLID)
	K.cylY(m, "Step2", 2.8, 0.45, CF(0, y0 + 0.62, 0), baseCol, baseMat, SOLID)
	K.cylY(m, "StepTrim", 2.88, 0.12, CF(0, y0 + 0.84, 0), b.tr, b.trm, SMALL)
	tierBand(b, 3.64, y0 + 0.36)
	if v == nil or v == "Spire" or v == "Choir" then
		for i = 0, 3 do
			local a = i / 4 * TAU + TAU / 8
			jar(m, CF(math.cos(a) * 1.55, y0 + 0.4, math.sin(a) * 1.55), glow)
		end
	end

	local hy = y0 + 0.9
	local head, barrel, pivotAt = K.newHead(hy)
	local orbY, orbD = 2.7, 0.9

	if v == "Totem" then
		local wood, paint = rgb(160, 108, 66), c
		for k, y in ipairs({ 0.55, 1.6 }) do
			P(head, "TotemHead", V3(1.3, 1.0, 1.2), CF(0, hy + y, 0), k == 1 and K.darker(wood, 0.85) or wood, MAT.Wood)
			P(head, "PaintBand", V3(1.34, 0.16, 1.24), CF(0, hy + y - 0.4, 0), paint, SP, SMALL)
			P(head, "Brow", V3(1.42, 0.24, 0.34), CF(0, hy + y + 0.27, -0.52), paint, SP, SMALL)
			for _, sx in ipairs({ -1, 1 }) do
				P(head, "EyeWhite", V3(0.34, 0.24, 0.06), CF(sx * 0.3, hy + y + 0.05, -0.62), IVORY, SP, SMALL)
				P(head, "Eye", V3(0.14, 0.14, 0.06), CF(sx * 0.3, hy + y + 0.05, -0.66), glow, NEON, SMALL)
				P(head, "Ear", V3(0.2, 0.5, 0.4), CF(sx * 0.74, hy + y + 0.05, 0), paint, SP, SMALL)
			end
			pyramid(head, "Beak", 0.44, 0.6, CF(0, hy + y - 0.12, -0.6) * ANG(-RAD(105), 0, 0), b.tr, b.trm)
		end
		-- the thunderbird on top: spread wings
		P(head, "BirdBody", V3(0.8, 0.55, 0.9), CF(0, hy + 2.38, 0.05), paint, SP)
		P(head, "BirdHead", V3(0.56, 0.5, 0.56), CF(0, hy + 2.78, -0.35), wood, MAT.Wood)
		pyramid(head, "BirdBeak", 0.3, 0.45, CF(0, hy + 2.72, -0.62) * ANG(-RAD(100), 0, 0), b.tr, b.trm)
		for _, sx in ipairs({ -1, 1 }) do
			for f = 0, 3 do
				local root = V3(sx * 0.35, hy + 2.42, 0.05 + f * 0.04)
				local tip = V3(sx * (1.15 + f * 0.28), hy + 2.42 + 1.05 - f * 0.26, 0.12 + f * 0.06)
				feather(head, "Feather", root, tip, 0.46, 0.14, f == 0 and b.tr or (f % 2 == 1 and paint or wood), f == 0 and b.trm or SP)
			end
		end
		orbY, orbD = 3.45, 0.75
		for i = 0, 6 do
			local a = i / 7 * TAU
			K.ball(head, "Cloud", 0.62 + (i % 2) * 0.2, CF(math.cos(a) * 0.62, hy + orbY + 0.12 + (i % 3) * 0.08, math.sin(a) * 0.62), rgb(84, 90, 116), SP, SMALL)
		end
		bolt(head, { V3(0.55, hy + 3.3, 0.2), V3(0.82, hy + 2.98, 0.25), V3(0.6, hy + 2.8, 0.25), V3(0.95, hy + 2.42, 0.3) }, glow)
		bolt(head, { V3(-0.6, hy + 3.3, -0.1), V3(-0.85, hy + 3.0, -0.15), V3(-0.65, hy + 2.85, -0.15), V3(-1.0, hy + 2.5, -0.2) }, glow)
	elseif v == "Spire" then
		for i = 0, 5 do
			local s = 1.15 - i * 0.13
			P(head, "Spire", V3(s, 0.42, s), CF(0, hy + 0.21 + i * 0.42, 0) * ANG(0, i * RAD(15), 0), i % 2 == 0 and baseCol or K.darker(baseCol, 0.7), METAL)
			P(head, "SpireTrim", V3(s + 0.06, 0.07, s + 0.06), CF(0, hy + 0.42 + i * 0.42, 0) * ANG(0, i * RAD(15), 0), b.tr, b.trm, SMALL)
		end
		orbY = 2.95
		local r1 = CF(0, hy + 1.5, 0) * ANG(RAD(18), 0, 0)
		ring(group(head, "RuneRing", r1, { Spin = 50 }), "RuneRing", 1.35, 0.1, 0.16, r1, glow, NEON, 18, nil, 3)
		local r2 = CF(0, hy + 2.2, 0) * ANG(RAD(-14), 0, RAD(10))
		ring(group(head, "RuneRing", r2, { Spin = -35 }), "RuneRing", 1.05, 0.1, 0.14, r2, b.tr, b.trm, 14, nil, 4)
	elseif v == "Eel" then
		K.cylY(head, "CoilCore", 0.55, 2.6, CF(0, hy + 1.3, 0), IRON_D, METAL)
		for i = 0, 10 do K.cylY(head, "Coil", 0.82, 0.09, CF(0, hy + 0.25 + i * 0.22, 0), COPPER, METAL, SMALL) end
		K.cylY(head, "CoilCap", 1.0, 0.18, CF(0, hy + 2.62, 0), b.tr, b.trm, SMALL)
		local N = 34
		local pts = {}
		for k = 0, N do
			local t = k / N
			local a = t * TAU * 1.75
			pts[k] = V3(math.cos(a) * 0.74, hy + 0.3 + t * 2.15, math.sin(a) * 0.74)
		end
		local fin = K.lighter(c, 0.3)
		for k = 0, N - 1 do
			local t = k / N
			local d = 0.3 + 0.28 * math.sin(math.pi * (0.12 + 0.8 * t))
			local p = pts[k]
			K.ball(head, "Eel", d, CF(p), k % 5 == 0 and K.darker(c, 0.55) or c, SP, SMALL)
			if k % 3 == 1 then
				local out = V3(p.X, 0, p.Z).Unit
				K.ball(head, "EelGlow", d * 0.36, CF(p + out * d * 0.4), glow, NEON, SMALL)
			end
			if k % 4 == 2 then
				local fwd = (pts[k + 1] - p).Unit
				local at = p + V3(0, d * 0.42, 0)
				P(head, "Fin", V3(0.05, d * 0.6, d * 0.85), CFrame.lookAt(at, at + fwd), fin, SP, SMALL)
			end
		end
		local hp = pts[N]
		local hcf = CFrame.lookAt(hp, hp + (pts[N] - pts[N - 1]).Unit + V3(0, 0.2, 0))
		blob(head, "EelHead", V3(0.72, 0.56, 1.1), hcf * CF(0, 0, -0.2), c, SP)
		blob(head, "EelJaw", V3(0.56, 0.22, 0.8), hcf * CF(0, -0.2, -0.32), K.darker(c, 0.7), SP, SMALL)
		for _, sx in ipairs({ -1, 1 }) do
			K.ball(head, "EelEye", 0.2, hcf * CF(sx * 0.27, 0.14, -0.4), rgb(255, 240, 90), NEON, SMALL)
			bar(head, "Whisker", (hcf * CF(sx * 0.2, -0.08, -0.62)).Position, (hcf * CF(sx * 0.75, -0.3, -0.95)).Position, 0.05, 0.05, glow, NEON)
		end
		orbY = 2.98
	elseif v == "Choir" then
		K.cylY(head, "Column", 0.95, 2.0, CF(0, hy + 1.0, 0), MARBLE, SP)
		for i = 0, 7 do
			P(head, "Flute", V3(0.08, 1.7, 0.08), CF(0, hy + 1.0, 0) * ANG(0, i / 8 * TAU, 0) * CF(0, 0, -0.47), rgb(214, 212, 226), SP, SMALL)
		end
		for _, y in ipairs({ 0.12, 1.88 }) do K.cylY(head, "ColumnBand", 1.08, 0.14, CF(0, hy + y, 0), b.tr, b.trm, SMALL) end
		K.cylY(head, "Capital", 1.35, 0.24, CF(0, hy + 2.12, 0), b.tr, b.trm)
		ring(head, "Crown", 0.9, 0.22, 0.2, CF(0, hy + 2.32, 0), b.tr, b.trm, 16)
		for i = 0, 7 do
			local hcf = CF(0, hy + 2.36, 0) * ANG(0, i / 8 * TAU, 0) * CF(0, 0, -0.92) * ANG(RAD(32), 0, 0)
			K.cylZ(head, "Horn", 0.18, 0.62, hcf * CF(0, 0, -0.26), b.tr, b.trm, SMALL)
			K.cylZ(head, "Bell", 0.5, 0.14, hcf * CF(0, 0, -0.6), b.tr, b.trm, SMALL)
			K.cylZ(head, "BellGlow", 0.36, 0.05, hcf * CF(0, 0, -0.68), glow, NEON, SMALL)
		end
		orbY = 2.95
	elseif v == "Cyclone" then
		-- a tornado: rings widening upward, each spinning, with debris caught in it
		for k = 0, 6 do
			local y = 0.25 + k * 0.36
			local rc = CF(0, hy + y, 0) * ANG(0, k * 0.7, RAD((k % 2 == 0) and 4 or -4))
			local g = group(head, "Funnel", rc, { Spin = (k % 2 == 0) and 170 or 120 })
			ring(g, "Funnel", 0.24 + k * 0.18, 0.12, 0.16, rc, k % 2 == 0 and IVORY or glow, k % 2 == 0 and SP or NEON, 10 + k * 2,
				{ transp = 0.1, shadow = false }, 4)
		end
		local debris = group(head, "Debris", CF(0, hy + 1.6, 0), { Spin = 95 })
		for i = 0, 3 do
			local a = i / 4 * TAU
			P(debris, "Debris", V3(0.22, 0.16, 0.3), CF(math.cos(a) * 1.15, hy + 1.3 + i * 0.25, math.sin(a) * 1.15) * ANG(a, a * 2, 0), i % 2 == 0 and WOODD or STONE, SP, SMALL)
		end
		K.cylY(head, "Eye", 0.18, 2.4, CF(0, hy + 1.3, 0), glow, NEON, { transp = 0.35, shadow = false })
		for i = 0, 6 do
			local a = i / 7 * TAU + 0.3
			K.ball(m, "CloudPuff", 0.75 + (i % 2) * 0.22, CF(math.cos(a) * 1.45, y0 + 0.92, math.sin(a) * 1.45), IVORY, SP, SMALL)
		end
		orbY = 2.95
	elseif v == "Chime" then
		local iron = rgb(46, 44, 58)
		for _, s in ipairs({ { 1, 1 }, { 1, -1 }, { -1, 1 }, { -1, -1 } }) do
			P(head, "Post", V3(0.18, 2.25, 0.18), CF(s[1] * 0.62, hy + 1.12, s[2] * 0.62), iron, METAL)
			pyramid(head, "Finial", 0.22, 0.4, CF(s[1] * 0.62, hy + 2.6, s[2] * 0.62), b.tr, b.trm)
		end
		P(head, "RoofBase", V3(1.6, 0.2, 1.6), CF(0, hy + 2.3, 0), iron, MAT.Slate)
		pyramid(head, "Roof", 1.5, 1.3, CF(0, hy + 2.4, 0), iron, MAT.Slate)
		P(head, "Crossbar", V3(1.3, 0.12, 0.12), CF(0, hy + 2.05, 0), b.tr, b.trm, SMALL)
		local pale = rgb(206, 196, 255)
		for i, len in ipairs({ 1.3, 1.0, 0.85, 1.15, 0.95 }) do
			local a = i / 5 * TAU
			local top = CF(math.cos(a) * 0.32, hy + 2.0, math.sin(a) * 0.32)
			local g = group(head, "Chime", top, { Swing = 7, SwingSpeed = 1.4 + i * 0.2, SpinAxis = V3(1, 0, 0) })
			K.cylY(g, "ChimeTube", 0.16, len, top * CF(0, -len / 2, 0), pale, METAL, SMALL)
			K.ball(g, "ChimeTip", 0.2, top * CF(0, -len, 0), glow, NEON, SMALL)
		end
		smoke(anchor(m, CF(0, y0 + 0.9, 0), V3(2.4, 0.2, 2.4)), K.lighter(c, 0.3), 3, 0.5)
		orbY, orbD = 3.95, 0.6
	elseif v == "Quasar" then
		local shards = group(m, "Shards", CF(0, y0 + 1.0, 0), { Spin = 12 })
		for i = 0, 5 do
			local a = i / 6 * TAU
			gem(shards, "Shard", 0.32, 1.0, CF(math.cos(a) * 1.55, y0 + 1.15 + (i % 2) * 0.15, math.sin(a) * 1.55) * ANG(0, -a, RAD(14)), glow, NEON)
		end
		local f = group(head, "Spire", CF(0, hy + 1.45, 0), { Bob = 0.12, BobSpeed = 1.3 })
		gem(f, "Spire", 0.72, 2.4, CF(0, hy + 1.45, 0), glow, NEON)
		local r1 = CF(0, hy + 1.45, 0) * ANG(RAD(25), 0, 0)
		ring(group(head, "Ring", r1, { Spin = 60 }), "Ring", 1.2, 0.12, 0.1, r1, b.tr, b.trm, 18)
		local r2 = CF(0, hy + 1.45, 0) * ANG(RAD(-25), 0, RAD(15))
		ring(group(head, "Ring", r2, { Spin = -80 }), "Ring", 1.42, 0.08, 0.08, r2, glow, NEON, 20, nil, 4)
		P(head, "Jet", V3(0.12, 1.4, 0.12), CF(0, hy + 3.4, 0), WHITE:Lerp(glow, 0.5), NEON, { transp = 0.3, shadow = false })
		orbY, orbD = 2.7, 0.45
	elseif v == "Starstorm" then
		K.cylY(head, "CoilCore", 0.62, 2.3, CF(0, hy + 1.15, 0), rgb(40, 34, 74), SP)
		for i = 0, 8 do
			local gold = i % 2 == 0
			K.cylY(head, "Coil", 1.0 - i * 0.035, 0.09, CF(0, hy + 0.3 + i * 0.23, 0), gold and b.tr or glow, gold and b.trm or NEON, SMALL)
		end
		K.cylY(head, "CrownBase", 1.1, 0.18, CF(0, hy + 2.38, 0), b.tr, b.trm, SMALL)
		for i = 0, 4 do
			local a = i / 5 * TAU
			local base = V3(math.cos(a) * 0.45, hy + 2.45, math.sin(a) * 0.45)
			pyramid(head, "CrownPoint", 0.24, 0.4, aimY(base, V3(math.cos(a) * 0.5, 1, math.sin(a) * 0.5)), b.tr, b.trm)
		end
		orbY, orbD = 3.3, 0.78
		-- three stars circling the orb, lightning leaping from star to star
		local sc = CF(0, hy + 2.95, 0) -- clear of the crown points and the orb, also where the lightning chords pass
		local sg = group(head, "StarRing", sc, { Spin = 40 })
		local pts = {}
		for i = 0, 2 do
			local a = i / 3 * TAU
			pts[i] = sc * V3(math.cos(a) * 1.3, i == 0 and 0.18 or -0.08, math.sin(a) * 1.3)
			local out = V3(math.cos(a), 0, math.sin(a))
			star(sg, "Star", 0.36, CFrame.lookAt(pts[i], pts[i] + out), i == 0 and rgb(255, 236, 170) or WHITE)
		end
		for i = 0, 2 do
			local p0, p1 = pts[i], pts[(i + 1) % 3]
			local mid = p0:Lerp(p1, 0.5) + V3(0, 0.15, 0)
			bolt(sg, { p0, p0:Lerp(mid, 0.55) + V3(0.1, -0.12, 0), mid, mid:Lerp(p1, 0.45) + V3(-0.1, 0.12, 0), p1 }, WHITE:Lerp(glow, 0.4), 0.06)
		end
		smoke(anchor(m, CF(0, y0 + 0.9, 0), V3(2.4, 0.2, 2.4)), rgb(150, 110, 255), 3, 0.55)
	else
		-- Arc Reactor: insulators, copper coil, spiked brass crown, arcs to the orb
		for i = 0, 3 do
			K.cylY(head, "Insulator", 1.25 - i * 0.08, 0.22, CF(0, hy + 0.15 + i * 0.36, 0), CERAMIC, SP, SMALL)
		end
		K.cylY(head, "InsulatorCore", 0.6, 1.3, CF(0, hy + 0.7, 0), rgb(196, 188, 170), SP)
		K.cylY(head, "CoilCore", 0.62, 1.15, CF(0, hy + 1.9, 0), IRON_D, METAL)
		for i = 0, 6 do K.cylY(head, "Coil", 1.0, 0.08, CF(0, hy + 1.42 + i * 0.15, 0), COPPER, METAL, SMALL) end
		ring(head, "Crown", 0.78, 0.18, 0.24, CF(0, hy + 2.62, 0), BRASS, METAL, 14)
		for i = 0, 3 do
			local a = i / 4 * TAU
			bar(head, "Strut", V3(math.cos(a) * 0.3, hy + 2.4, math.sin(a) * 0.3), V3(math.cos(a) * 0.78, hy + 2.6, math.sin(a) * 0.78), 0.1, 0.1, BRASS)
		end
		orbY, orbD = 3.3, 1.0
		for i = 0, 5 do
			local a = i / 6 * TAU
			local base = V3(math.cos(a) * 0.78, hy + 2.7, math.sin(a) * 0.78)
			pyramid(head, "Prong", 0.2, 0.6, aimY(base, V3(math.cos(a) * 0.35, 1, math.sin(a) * 0.35)), BRASS, METAL)
			if i % 2 == 0 then
				local tip = base + V3(math.cos(a) * 0.2, 0.58, math.sin(a) * 0.2)
				local mid = tip:Lerp(V3(0, hy + orbY, 0), 0.5) + V3(0, 0.18, 0)
				bolt(head, { tip, mid, V3(0, hy + orbY, 0):Lerp(tip, 0.4) }, glow, 0.07)
			end
		end
	end

	local pv = pivotAt(orbY, 0)
	orb(barrel, pv, orbD, v == "Choir" and rgb(255, 230, 120) or glow)
	sparks(barrel.PrimaryPart, glow, v == "Quasar" and 3 or 6, 0.4, 3.5)
	return pv.Position, head, { NoPitch = true }
end

---------------------------------------------------------------- sci-fi

-- Railgun: armoured sci-fi block with a sloped glacis, light strips, capacitor cells and vents; twin dark rails with
-- coloured caps, a glowing charge line and coil collars. Scope / Long / DarkMatter (black + violet, floating rails,
-- spinning void rings, a void core) / LastShot (ivory and gold, rainbow charge, floating rails, halo and plate wings) /
-- Thunder (forged dark iron and bronze, a long barrel with lightning crackling between the rails, a storm cloud over
-- the breech striking it, lightning down the base).
Builders.Railgun = function(b)
	local m, y0, c, v = b.m, b.y0, b.c, b.v
	local dark, last, thunder = v == "DarkMatter", v == "LastShot", v == "Thunder"
	local body = dark and rgb(22, 18, 32) or (last and IVORY or (thunder and rgb(44, 42, 54) or GUN))
	local bodyMat = (last or dark or thunder) and SP or METAL -- dark metal mirrors the sky and turns blue
	local paint = dark and rgb(84, 50, 150) or (last and b.tr or (thunder and rgb(124, 90, 50) or c:Lerp(GUN, 0.2)))
	local paintMat = last and b.trm or METAL
	local glow = dark and rgb(160, 60, 255) or (last and WHITE or neon(c))
	local RB = K.C.RAINBOW

	P(m, "Base", V3(3.5, 0.7, 3.5), CF(0, y0 + 0.35, 0), body, bodyMat, SOLID)
	P(m, "BaseTop", V3(3.0, 0.28, 3.0), CF(0, y0 + 0.84, 0), paint, paintMat, SOLID)
	for k = 0, 3 do
		local side = ANG(0, k * math.pi / 2, 0)
		P(m, "Strip", V3(2.7, 0.1, 0.05), CF(0, y0 + 0.5, 0) * side * CF(0, 0, -1.76), last and RB[k + 1] or glow, NEON, SMALL)
		for _, x in ipairs({ -1.1, 1.1 }) do
			P(m, "Seam", V3(0.05, 0.55, 0.04), CF(0, y0 + 0.35, 0) * side * CF(x, 0, -1.76), BLACK, SP, SMALL)
		end
	end
	K.cylY(m, "Turntable", 2.5, 0.2, CF(0, y0 + 1.08, 0), body, bodyMat, SOLID)
	K.cylY(m, "TurntableRing", 2.56, 0.06, CF(0, y0 + 1.19, 0), glow, NEON, SMALL)
	if thunder then
		-- a lightning bolt down each side of the base
		for k = 0, 3 do
			local f = CF(0, y0 + 0.35, 0) * ANG(0, k * math.pi / 2, 0)
			local function at(x, y) return (f * CF(x, y, -1.78)).Position end
			bolt(m, { at(-0.75, 0.26), at(-0.2, 0.02), at(0.05, 0.16), at(0.7, -0.24) }, WHITE:Lerp(glow, 0.4), 0.08)
		end
	end
	if dark or last then
		local base = group(m, "Shards", CF(0, y0 + 0.9, 0), { Spin = 10 })
		for i = 0, 3 do
			local a = i / 4 * TAU + TAU / 8
			gem(base, "Shard", 0.3, 0.9, CF(math.cos(a) * 1.9, y0 + 1.25, math.sin(a) * 1.9), last and RB[i * 2 + 1] or glow, NEON)
		end
	end

	local hy = y0 + 1.18
	local head, barrel, pivotAt = K.newHead(hy)
	P(head, "Body", V3(1.8, 1.0, 2.2), CF(0, hy + 0.55, 0.25), body, bodyMat)
	P(head, "Glacis", V3(1.8, 0.4, 1.0), CF(0, hy + 1.25, -0.35), paint, paintMat, { shape = WEDGE })
	for _, sx in ipairs({ -1, 1 }) do
		P(head, "Armor", V3(0.22, 1.05, 2.0), CF(sx * 1.0, hy + 0.6, 0.2) * ANG(0, 0, sx * RAD(-12)), paint, paintMat)
		P(head, "ArmorLight", V3(0.05, 0.1, 1.4), CF(sx * 1.1, hy + 0.78, 0.2) * ANG(0, 0, sx * RAD(-12)), glow, NEON, SMALL)
		K.cylZ(head, "Cell", 0.5, 1.0, CF(sx * 0.48, hy + 0.55, 1.62), GLASS, MAT.Glass, { transp = 0.45, shadow = false })
		K.cylZ(head, "CellCore", 0.24, 0.9, CF(sx * 0.48, hy + 0.55, 1.62), glow, NEON, SMALL)
		K.cylZ(head, "CellCap", 0.56, 0.12, CF(sx * 0.48, hy + 0.55, 2.12), paint, paintMat, SMALL)
	end
	for i = 0, 2 do P(head, "Vent", V3(1.1, 0.06, 0.14), CF(0, hy + 1.07, 0.75 + i * 0.3), BLACK, SP, SMALL) end
	if thunder then
		-- a small storm cloud over the breech, striking it
		local cloud = group(head, "StormCloud", CF(0, hy + 2.3, 1.2), { Bob = 0.08, BobSpeed = 1.3 })
		local grey, light = rgb(52, 56, 70), rgb(84, 90, 108)
		for _, q in ipairs({ { 0, 0, 0, 1.6, 0.9 }, { -0.8, -0.12, 0.05, 1.12, 0.72 }, { 0.82, -0.08, -0.05, 1.2, 0.76 },
			{ 0.18, 0.36, 0.1, 1.02, 0.66 }, { -0.4, 0.3, -0.12, 0.9, 0.6 } }) do
			blob(cloud, "Cloud", V3(q[4], q[5], q[4] * 0.8), CF(q[1], hy + 2.3 + q[2], 1.2 + q[3]), q[2] > 0.1 and light or grey, SP, SMALL)
		end
		K.ball(cloud, "CloudFlash", 0.5, CF(0.25, hy + 2.22, 1.0), rgb(255, 236, 170), NEON, { transp = 0.35, shadow = false })
		bolt(cloud, { V3(0.1, hy + 1.98, 1.2), V3(-0.15, hy + 1.72, 1.16), V3(0.1, hy + 1.5, 1.22), V3(-0.06, hy + 1.1, 1.18) },
			WHITE:Lerp(glow, 0.35), 0.08)
		sparks(anchor(cloud, CF(0, hy + 1.15, 1.18)), glow, 4, 0.3, 2)
	end

	local pv = pivotAt(1.05, -0.35)
	local L = v == "Long" and 3.9 or (last and 4.2 or (thunder and 3.7 or 3.1))
	P(barrel, "Breech", V3(1.2, 0.9, 1.2), pv * CF(0, 0, 0.1), body, bodyMat)
	P(barrel, "BreechCap", V3(1.26, 0.14, 1.0), pv * CF(0, 0.5, 0.1), paint, paintMat, SMALL)
	local gap = (dark or last) and 0.52 or 0.42
	local zc = -L / 2 - 0.5
	for _, sx in ipairs({ -1, 1 }) do
		local par = barrel
		if dark or last then par = group(barrel, "RailFloat", pv * CF(sx * gap, 0, zc), { Bob = 0.06, BobSpeed = 2.2 }) end
		P(par, "Rail", V3(0.28, 0.56, L), pv * CF(sx * gap, 0, zc), body, bodyMat)
		P(par, "RailCap", V3(0.32, 0.12, L - 0.2), pv * CF(sx * gap, 0.32, zc), paint, paintMat, SMALL)
		P(par, "RailGlow", V3(0.05, 0.3, L - 0.4), pv * CF(sx * (gap - 0.16), 0, zc), glow, NEON, SMALL)
		P(par, "RailTip", V3(0.34, 0.7, 0.36), pv * CF(sx * gap, 0, -L - 0.38), paint, paintMat, SMALL)
	end
	if last then
		for i = 0, 6 do
			P(barrel, "Charge", V3(0.16, 0.16, (L - 0.6) / 7), pv * CF(0, 0, -0.8 - (i + 0.5) * (L - 0.6) / 7), RB[i % #RB + 1], NEON, SMALL)
		end
	else
		P(barrel, "Charge", V3(0.16, 0.16, L - 0.6), pv * CF(0, 0, zc), glow, NEON, SMALL)
	end
	if dark then
		for k = 0, 1 do
			local rc = pv * CF(0, 0, -1.3 - k * (L - 1.4) * 0.6) * ANG(RAD(90), 0, 0)
			ring(group(barrel, "VoidRing", rc, { Spin = k == 0 and 120 or -90 }), "VoidRing", 0.88, 0.09, 0.11, rc, { glow, rgb(46, 14, 80) }, NEON, 18)
		end
		K.ball(barrel, "Void", 0.7, pv * CF(0, 0, -0.65), BLACK, SP, SMALL)
		ring(barrel, "VoidRim", 0.42, 0.06, 0.06, pv * CF(0, 0, -0.65) * ANG(RAD(90), 0, 0), glow, NEON, 12)
		local mz = pv * CF(0, 0, -L - 0.3)
		K.ball(barrel, "VoidCharge", 0.46, mz, BLACK, SP, SMALL)
		ring(group(barrel, "ChargeRing", mz * ANG(RAD(90), 0, 0), { Spin = 200 }), "ChargeRing", 0.34, 0.06, 0.06, mz * ANG(RAD(90), 0, 0), { glow, WHITE }, NEON, 10)
	elseif last then
		for k = 0, 2 do
			ring(barrel, "Coil", 0.92, 0.16, 0.2, pv * CF(0, 0, -1.0 - k * (L - 1.2) / 2.5) * ANG(RAD(90), 0, 0), b.tr, b.trm, 18)
		end
	else
		for k = 0, 2 do
			frame(barrel, "Coil", pv * CF(0, 0, -1.0 - k * (L - 1.2) / 2.5), gap * 2 + 0.55, 0.9, 0.16, b.tr, b.trm)
		end
	end
	if thunder then
		-- lightning crackling between the rails, sparks at the muzzle
		for i = 0, 3 do
			local z = -0.95 - i * (L - 1.3) / 3.6
			local function at(x, y, dz) return (pv * CF(x, y, z + dz)).Position end
			bolt(barrel, { at(-gap + 0.1, 0.34, 0), at(-0.1, 0.5, -0.16), at(0.08, 0.4, -0.08), at(gap - 0.1, 0.56, -0.24) },
				rgb(255, 246, 210), 0.06)
		end
		sparks(anchor(barrel, pv * CF(0, 0, -L - 0.5)), glow, 6, 0.35, 3)
	end
	if v == "Scope" then
		K.cylZ(barrel, "Scope", 0.38, 1.3, pv * CF(0, 0.78, -0.2), body, bodyMat)
		K.cylZ(barrel, "ScopeHood", 0.48, 0.3, pv * CF(0, 0.78, -0.85), paint, paintMat, SMALL)
		K.cylZ(barrel, "ScopeLens", 0.3, 0.06, pv * CF(0, 0.78, -1.0), rgb(255, 40, 40), NEON, SMALL)
		for _, z in ipairs({ 0.1, -0.5 }) do P(barrel, "ScopeMount", V3(0.14, 0.3, 0.14), pv * CF(0, 0.55, z), paint, paintMat, SMALL) end
	elseif last then
		local hc = CF(0, hy + 1.45, 1.55) * ANG(RAD(90), 0, 0)
		local halo = group(head, "Halo", hc, { Spin = 25 })
		ring(halo, "Halo", 1.4, 0.16, 0.14, hc, RB, NEON, 24)
		for i = 0, 5 do
			local a = i / 6 * TAU
			pyramid(halo, "HaloRay", 0.2, 0.42, aimY(hc * V3(math.cos(a) * 1.5, 0, math.sin(a) * 1.5), hc:VectorToWorldSpace(V3(math.cos(a), 0, math.sin(a)))), b.tr, b.trm)
		end
		for _, sx in ipairs({ -1, 1 }) do
			local S = V3(sx * 0.95, hy + 0.95, 0.75)
			wing(group(head, "Wing", CF(S), { Swing = sx * 4, SwingSpeed = 1.2, SpinAxis = V3(0, 0, 1) }), S, sx, 0.85, IVORY, rgb(222, 226, 242), b.tr, b.trm)
		end
	end
	return (pv * CF(0, 0, -L - 0.6)).Position, head
end

-- PrismEmitter: rune plinth, three heavy claws cradling a floating crystal with spinning focusing rings.
-- Pinwheel (spinning plasma fan) / Lance (long crystal) / Aurora (waving aurora ribbons) / Lava (molten crystal in
-- basalt claws) / Needles (a bundle of nebula needles) / Comet (night-sky plinth with a glowing rim, a comet circling
-- the crystal with a tail of fading stars and a sparkling wake).
Builders.PrismEmitter = function(b)
	local m, y0, c, v = b.m, b.y0, b.c, b.v
	local lava = v == "Lava"
	local base, baseMat = rgb(72, 76, 100), MAT.Slate
	if lava then base, baseMat = rgb(52, 42, 46), MAT.Basalt
	elseif v == "Pinwheel" then base, baseMat = GUN, METAL
	elseif v == "Aurora" then base, baseMat = rgb(206, 214, 236), SP
	elseif v == "Needles" then base, baseMat = rgb(42, 34, 72), SP
	elseif v == "Comet" then base, baseMat = rgb(30, 36, 80), SP end
	local glow = lava and rgb(255, 90, 16) or neon(c)
	local claw, clawMat = b.tr, b.trm
	if lava then claw, clawMat = rgb(40, 32, 36), MAT.Basalt elseif v == "Pinwheel" then claw, clawMat = rgb(200, 206, 220), METAL end

	K.cylY(m, "Foot", 3.5, 0.35, CF(0, y0 + 0.175, 0), K.darker(base, 0.75), baseMat, SOLID)
	K.cylY(m, "Plinth", 2.6, 0.75, CF(0, y0 + 0.72, 0), base, baseMat, SOLID)
	K.cylY(m, "PlinthCap", 2.3, 0.12, CF(0, y0 + 1.15, 0), K.lighter(base, 0.2), baseMat, SOLID)
	for i = 0, 5 do
		P(m, "Rune", V3(0.22, 0.22, 0.06), CF(0, y0 + 0.72, 0) * ANG(0, i / 6 * TAU, 0) * CF(0, 0, -1.31) * ANG(0, 0, RAD(45)), glow, NEON, SMALL)
	end
	tierBand(b, 3.54, y0 + 0.38)

	local hy = y0 + 1.2
	local head, barrel, pivotAt = K.newHead(hy)
	K.cylY(head, "Hub", 1.5, 0.4, CF(0, hy + 0.2, 0), K.darker(base, 0.8), baseMat)
	for i = 0, 2 do
		local a = RAD(60 + i * 120)
		local root = CF(0, hy, 0) * ANG(0, a, 0)
		P(head, "Claw", V3(0.44, 1.25, 0.5), root * CF(0, 0.8, -0.86) * ANG(RAD(-10), 0, 0), claw, clawMat)
		P(head, "ClawTip", V3(0.38, 0.8, 0.42), root * CF(0, 1.62, -0.74) * ANG(RAD(32), 0, 0), claw, clawMat)
		pyramid(head, "ClawPoint", 0.36, 0.4, root * CF(0, 1.62, -0.74) * ANG(RAD(32), 0, 0) * CF(0, 0.4, 0), claw, clawMat)
		P(head, "ClawGem", V3(0.24, 0.24, 0.08), root * CF(0, 0.9, -1.13) * ANG(RAD(-10), 0, RAD(45)), glow, NEON, SMALL)
	end
	if v == "Comet" then
		-- a comet circling the crystal (outside the claws and the pitching crystal), its tail of fading stars behind it
		local oc = CF(0, hy + 1.6, 0)
		local cg = group(head, "Comet", oc, { Spin = 70 })
		local R = 1.72
		local cols = { WHITE, rgb(200, 244, 255), glow, glow, rgb(120, 160, 255), rgb(150, 120, 255), rgb(170, 110, 255) }
		for i = 0, 6 do
			local a = i * 0.19 -- a positive Spin turns towards smaller angles, so the tail sits at larger ones
			K.ball(cg, i == 0 and "CometHead" or "CometTail", 0.48 - i * 0.056, oc * CF(math.cos(a) * R, -i * 0.035, math.sin(a) * R),
				cols[i + 1], NEON, { transp = i * 0.1, shadow = false })
		end
		emitter(anchor(cg, oc * CF(R, 0, 0)), {
			Texture = SPARK_TEX, Rate = 16, Lifetime = NumberRange.new(0.5, 0.8), Speed = NumberRange.new(0, 0.2),
			Size = NumberSequence.new({ kp(0, 0.3), kp(1, 0) }), Color = ColorSequence.new(WHITE, rgb(150, 120, 255)), LightEmission = 1,
		})
		ring(m, "SkyRim", 1.74, 0.06, 0.1, CF(0, y0 + 0.39, 0), glow, NEON, 26)
	end

	local pv = pivotAt(1.5, 0)
	local tipZ = -1.3
	local fwd = pv.LookVector
	if v == "Pinwheel" then
		K.cylZ(barrel, "Hub", 0.95, 0.55, pv * CF(0, 0, -0.35), GUN, METAL)
		K.cylZ(barrel, "HubRing", 1.05, 0.12, pv * CF(0, 0, -0.62), b.tr, b.trm, SMALL)
		local wc = pv * CF(0, 0, -0.85)
		local wheel = group(barrel, "Pinwheel", wc, { Spin = 200, SpinAxis = V3(0, 0, 1) })
		for i = 0, 3 do
			local bl = wc * ANG(0, 0, i * TAU / 4)
			P(wheel, "Blade", V3(0.72, 1.05, 0.12), bl * CF(0.12, 0.66, 0) * ANG(0, RAD(22), 0), c, METAL, SMALL)
			P(wheel, "BladeEdge", V3(0.1, 1.05, 0.16), bl * CF(0.48, 0.66, 0) * ANG(0, RAD(22), 0), glow, NEON, SMALL)
			K.ball(wheel, "Plasma", 0.42, bl * CF(0.2, 1.25, 0), glow, NEON, SMALL)
		end
		K.cylZ(wheel, "WheelHub", 0.55, 0.22, wc, b.tr, b.trm, SMALL)
		K.cylZ(barrel, "Lens", 0.42, 0.06, pv * CF(0, 0, -0.98), WHITE, NEON, SMALL)
		tipZ = -1.15
	elseif v == "Needles" then
		local cols = { rgb(255, 60, 200), rgb(150, 70, 255), rgb(50, 170, 255) }
		for i = 0, 6 do
			local a = i / 6 * TAU
			local r = i == 0 and 0 or 0.3
			local len = 1.6 + (i % 3) * 0.25
			local at = pv * CF(math.cos(a) * r, math.sin(a) * r, -0.4 - len / 2 + 0.6)
			P(barrel, "Needle", V3(0.18, 0.18, len), at * ANG(0, 0, RAD(45)), cols[i % 3 + 1], NEON, SMALL)
			pyramid(barrel, "NeedleTip", 0.18, 0.35, aimY((at * CF(0, 0, -len / 2)).Position, fwd), cols[i % 3 + 1], NEON)
		end
		K.cylZ(barrel, "Binding", 0.9, 0.22, pv * CF(0, 0, 0.1), b.tr, b.trm, SMALL)
		emitter(anchor(barrel, pv * CF(0, 0, -0.5), V3(1.2, 1.2, 1.6)), {
			Texture = SPARK_TEX, Rate = 6, Lifetime = NumberRange.new(1, 1.6), Speed = NumberRange.new(0.2, 0.6),
			SpreadAngle = Vector2.new(180, 180), Size = NumberSequence.new({ kp(0, 0), kp(0.4, 0.22), kp(1, 0) }),
			Color = ColorSequence.new(cols[1], cols[3]), LightEmission = 1,
		})
		tipZ = -1.6
	else
		local len = v == "Lance" and 3.0 or 2.0
		local w = v == "Lance" and 0.62 or 0.8
		local col = lava and rgb(255, 96, 20) or glow
		gem(barrel, "Crystal", w, len, aimY((pv * CF(0, 0, -0.2)).Position, fwd), col, NEON)
		tipZ = -0.2 - len / 2 - 0.2
		local rings = v == "Lance" and { -0.9, -1.45, -2.0 } or { -0.8, -1.25 }
		for k, z in ipairs(rings) do
			local rc = pv * CF(0, 0, z) * ANG(RAD(90), 0, 0)
			ring(group(barrel, "Focus", rc, { Spin = k % 2 == 1 and 70 or -95 }), "Focus", 0.62 - k * 0.06, 0.12, 0.14, rc, b.tr, b.trm, 12)
		end
		if lava then
			for i = 0, 2 do blob(barrel, "Drip", V3(0.18, 0.32, 0.18), pv * CF(-0.3 + i * 0.3, -0.5 - (i % 2) * 0.1, -0.3), col, NEON, SMALL) end
			embers(anchor(barrel, pv * CF(0, 0.2, -0.2), V3(0.6, 0.2, 1.4)), rgb(255, 140, 40), 5)
		end
	end
	if v == "Aurora" then
		local cols = { rgb(40, 255, 140), rgb(40, 200, 255), rgb(170, 80, 255) }
		for i = 0, 2 do
			local a = RAD(140 + i * 40)
			local rc = CF(0, hy + 1.2, 0) * ANG(0, a, 0) * CF(0, 0, -1.3)
			local g = group(head, "Ribbon", rc, { Swing = 9, SwingSpeed = 1.1 + i * 0.25, SpinAxis = V3(0, 1, 0) })
			P(g, "Ribbon", V3(0.7, 2.0, 0.05), rc * CF(0, 0.8, 0), cols[i + 1], NEON, { transp = 0.35, shadow = false })
		end
	end
	return (pv * CF(0, 0, tipZ)).Position, head
end

-- MissileBattery: hazard-striped armoured base, yoke and a launcher. Default / Cluster / Gravity: a hooded pod with
-- protruding tubes and nose-cone warheads, radar or gravity core on top. Solar: a golden dish focusing a little sun.
-- Constellation: a star-gazing telescope cannon with orbiting stars. Starfall: three star-tipped rockets on a rack.
Builders.MissileBattery = function(b)
	local m, y0, c, v = b.m, b.y0, b.c, b.v
	local solar, constel, star_ = v == "Solar", v == "Constellation", v == "Starfall"
	local fancy = solar or constel or star_
	local body = solar and IVORY or (constel and rgb(30, 36, 86) or (star_ and rgb(44, 36, 84) or GUN))
	local bodyMat = solar and SP or METAL
	local paint = solar and b.tr or (constel and rgb(58, 72, 150) or (star_ and rgb(84, 64, 150) or c))
	local paintMat = solar and b.trm or METAL
	local glow = neon(c)

	P(m, "Base", V3(3.5, 0.6, 3.5), CF(0, y0 + 0.3, 0), body, bodyMat, SOLID)
	P(m, "BaseTop", V3(3.1, 0.25, 3.1), CF(0, y0 + 0.72, 0), fancy and K.lighter(body, 0.12) or rgb(190, 196, 208), bodyMat, SOLID)
	if not fancy then
		for _, z in ipairs({ -1.76, 1.76 }) do
			for i = 0, 7 do
				P(m, "Hazard", V3(0.2, 0.42, 0.05), CF(-1.4 + i * 0.4, y0 + 0.3, z) * ANG(0, 0, RAD(35)), i % 2 == 0 and rgb(255, 200, 40) or BLACK, SP, SMALL)
			end
		end
	else
		local pts = { V3(-1.2, 0, -1.0), V3(-0.4, 0, -1.3), V3(0.5, 0, -0.9), V3(1.25, 0, -1.25), V3(1.1, 0, 0.6), V3(1.3, 0, 1.3), V3(-1.25, 0, 1.1) }
		for i, p in ipairs(pts) do
			local w = p + V3(0, y0 + 0.86, 0)
			if i == 2 or i == 5 then
				star(m, "StarNode", 0.2, CF(w) * ANG(RAD(-90), 0, 0), WHITE:Lerp(b.tr, 0.3))
			else
				K.ball(m, "StarNode", 0.16, CF(w), WHITE, NEON, SMALL)
			end
			if i > 1 and i ~= 6 then bar(m, "StarLine", pts[i - 1] + V3(0, y0 + 0.86, 0), w, 0.04, 0.03, b.tr, NEON) end
		end
	end
	K.cylY(m, "Turntable", 2.5, 0.2, CF(0, y0 + 0.95, 0), body, bodyMat, SOLID)
	tierBand(b, 2.56, y0 + 0.88)

	local hy = y0 + 1.05
	local head, barrel, pivotAt = K.newHead(hy)
	P(head, "Yoke", V3(2.9, 0.25, 1.2), CF(0, hy + 0.12, 0), body, bodyMat)
	for _, sx in ipairs({ -1, 1 }) do
		P(head, "Arm", V3(0.3, 1.3, 1.0), CF(sx * 1.28, hy + 0.7, 0), body, bodyMat)
		P(head, "ArmPlate", V3(0.08, 0.8, 0.6), CF(sx * 1.45, hy + 0.75, 0), paint, paintMat, SMALL)
	end
	if v == "Gravity" then
		P(head, "Antenna", V3(0.1, 1.1, 0.1), CF(0.95, hy + 1.6, 0.4), body, bodyMat, SMALL)
		K.ball(head, "AntennaTip", 0.2, CF(0.95, hy + 2.18, 0.4), glow, NEON, SMALL)
	elseif star_ then
		local sc = CF(0, hy + 2.3, 0)
		local g = group(head, "Orbit", sc, { Spin = 70 })
		for k = 0, 5 do
			local a = -k * 0.16
			K.ball(g, "Comet", 0.44 - k * 0.06, sc * CF(math.cos(a) * 1.4, 0, math.sin(a) * 1.4), k == 0 and WHITE or glow, NEON, { transp = k * 0.12, shadow = false })
		end
	elseif not fancy then
		K.cylY(head, "Mast", 0.16, 1.2, CF(0.95, hy + 0.9, 0.85), body, bodyMat)
		local rc = CF(0.95, hy + 1.55, 0.85)
		local g = group(head, "Radar", rc, { Spin = 70 })
		P(g, "Dish", V3(0.1, 0.95, 0.95), rc * ANG(RAD(25), 0, 0) * ANG(0, RAD(90), 0), rgb(214, 220, 232), METAL, { shape = CYL })
		bar(g, "Feed", rc.Position, rc * ANG(RAD(25), 0, 0) * V3(0, 0, -0.45), 0.06, 0.06, body)
		K.ball(g, "FeedTip", 0.14, rc * ANG(RAD(25), 0, 0) * CF(0, 0, -0.45), glow, NEON, SMALL)
	end

	local pv = pivotAt(0.95, 0.05)
	local fwd = pv.LookVector
	if solar then
		-- stepped golden dish facing forward, a sun held at its focus
		K.cylZ(barrel, "DishBack", 1.0, 0.35, pv * CF(0, 0, 0.55), body, bodyMat)
		K.cylZ(barrel, "DishHub", 0.62, 0.3, pv * CF(0, 0, 0.35), b.tr, b.trm)
		for k = 1, 5 do
			local r = 0.25 + k * 0.27
			ring(barrel, "Dish", r, 0.3, 0.12, pv * CF(0, 0, 0.4 - r * r * 0.26) * ANG(RAD(90), 0, 0), k % 2 == 1 and b.tr or IVORY, k % 2 == 1 and b.trm or SP, 8 + k * 2)
		end
		local sun = pv * CF(0, 0, -1.35)
		for i = 0, 2 do
			local a = RAD(90 + i * 120)
			bar(barrel, "Strut", (pv * CF(math.cos(a) * 1.5, math.sin(a) * 1.5, -0.2)).Position, sun.Position, 0.08, 0.08, b.tr, b.trm)
		end
		K.ball(barrel, "Sun", 0.8, sun, rgb(255, 196, 40), NEON, SMALL)
		local corona = group(barrel, "Corona", sun, { Spin = 40, SpinAxis = V3(0, 0, 1) })
		for i = 0, 7 do
			blade(corona, "Flare", 0.26, i % 2 == 0 and 0.55 or 0.38, 0.1, sun * ANG(0, 0, i / 8 * TAU) * CF(0, 0.34, 0), rgb(255, 110, 20), NEON)
		end
		embers(anchor(barrel, sun), rgb(255, 200, 80), 4, 0.5)
		return sun.Position, head, { PitchBias = 6 }
	elseif constel then
		-- telescope cannon
		K.ball(barrel, "Breech", 1.15, pv * CF(0, 0, 0.75), body, bodyMat)
		K.cylZ(barrel, "Tube", 1.15, 2.9, pv * CF(0, 0, -0.7), body, bodyMat)
		for _, z in ipairs({ 0.45, -0.55, -1.55 }) do K.cylZ(barrel, "Ring", 1.32, 0.16, pv * CF(0, 0, z), b.tr, b.trm, SMALL) end
		K.cylZ(barrel, "Hood", 1.55, 0.8, pv * CF(0, 0, -2.45), paint, paintMat)
		K.cylZ(barrel, "HoodRim", 1.72, 0.16, pv * CF(0, 0, -2.85), b.tr, b.trm, SMALL)
		K.cylZ(barrel, "Lens", 1.35, 0.06, pv * CF(0, 0, -2.83), glow, NEON, SMALL)
		star(barrel, "LensStar", 0.36, pv * CF(0, 0, -2.9), WHITE)
		K.cylZ(barrel, "Finder", 0.32, 1.2, pv * CF(0, 0.8, -0.5), b.tr, b.trm, SMALL)
		for _, z in ipairs({ -0.1, -0.9 }) do P(barrel, "FinderMount", V3(0.14, 0.3, 0.14), pv * CF(0, 0.6, z), b.tr, b.trm, SMALL) end
		local oc = pv * CF(0, 0, -1.0) * ANG(RAD(90), 0, 0)
		local orbit = group(barrel, "Stars", oc, { Spin = 35 })
		local prev
		for i = 0, 4 do
			local a = i / 5 * TAU
			local p = pv * V3(math.cos(a) * 1.05, math.sin(a) * 1.05, -0.2 - i * 0.4)
			star(orbit, "Star", 0.22, CF(p) * (pv - pv.Position), i % 2 == 0 and WHITE or b.tr)
			if prev then bar(orbit, "StarLine", prev, p, 0.04, 0.04, WHITE:Lerp(b.tr, 0.4), NEON) end
			prev = p
		end
		return (pv * CF(0, 0, -2.95)).Position, head, { PitchBias = 6 }
	elseif star_ then
		P(barrel, "Rack", V3(2.4, 0.3, 2.2), pv * CF(0, -0.52, -0.3), body, bodyMat)
		for _, sx in ipairs({ -1, 1 }) do P(barrel, "RackSide", V3(0.18, 0.62, 2.2), pv * CF(sx * 1.2, -0.3, -0.3), b.tr, b.trm, SMALL) end
		local tip
		for i, x in ipairs({ -0.72, 0, 0.72 }) do
			local r = pv * CF(x, x == 0 and 0.15 or -0.04, 0)
			K.cylZ(barrel, "Rocket", 0.5, 2.0, r * CF(0, 0, -0.3), IVORY, SP)
			K.cylZ(barrel, "RocketBand", 0.54, 0.16, r * CF(0, 0, -0.95), paint, paintMat, SMALL)
			K.cylZ(barrel, "RocketBand", 0.54, 0.1, r * CF(0, 0, 0.3), b.tr, b.trm, SMALL)
			for k = 0, 3 do
				P(barrel, "Fin", V3(0.06, 0.36, 0.5), r * CF(0, 0, 0.5) * ANG(0, 0, k * TAU / 4 + TAU / 8) * CF(0, 0.32, 0), paint, paintMat, SMALL)
			end
			K.cylZ(barrel, "Exhaust", 0.36, 0.08, r * CF(0, 0, 0.72), glow, NEON, SMALL)
			star(barrel, "StarHead", 0.44, r * CF(0, 0, -1.5), i == 2 and WHITE or rgb(255, 210, 70))
			if i == 2 then tip = (r * CF(0, 0, -1.6)).Position end
		end
		return tip, head, { PitchBias = 6 }
	elseif v == "Gravity" then
		-- gravity gun: a capacitor body, a ringed emitter tube and three prongs holding a black core
		P(barrel, "Body", V3(1.6, 1.15, 1.9), pv * CF(0, 0, 0.15), body, bodyMat)
		P(barrel, "BodyTop", V3(1.3, 0.16, 1.6), pv * CF(0, 0.64, 0.15), paint, paintMat, SMALL)
		for _, sx in ipairs({ -1, 1 }) do
			P(barrel, "BodyStripe", V3(0.05, 0.14, 1.6), pv * CF(sx * 0.82, 0.2, 0.15), glow, NEON, SMALL)
			K.cylZ(barrel, "Cell", 0.42, 1.3, pv * CF(sx * 0.6, -0.42, 0.25), GLASS, MAT.Glass, { transp = 0.45, shadow = false })
			K.cylZ(barrel, "CellCore", 0.2, 1.2, pv * CF(sx * 0.6, -0.42, 0.25), glow, NEON, SMALL)
		end
		K.cylZ(barrel, "Tube", 0.95, 1.1, pv * CF(0, 0, -1.3), body, bodyMat)
		for _, z in ipairs({ -1.0, -1.55 }) do K.cylZ(barrel, "TubeRing", 1.05, 0.1, pv * CF(0, 0, z), glow, NEON, SMALL) end
		K.cylZ(barrel, "Collar", 1.4, 0.3, pv * CF(0, 0, -1.95), b.tr, b.trm)
		for i = 0, 2 do
			local a = RAD(90 + i * 120)
			local cs, sn = math.cos(a), math.sin(a)
			local root, mid, tip = pv * V3(cs * 0.55, sn * 0.55, -2.0), pv * V3(cs * 0.98, sn * 0.98, -2.55), pv * V3(cs * 0.52, sn * 0.52, -3.1)
			bar(barrel, "Prong", root, mid, 0.26, 0.22, paint, paintMat)
			bar(barrel, "Prong", mid, tip, 0.22, 0.18, paint, paintMat)
			K.ball(barrel, "ProngJoint", 0.32, CF(mid), b.tr, b.trm, SMALL)
			K.ball(barrel, "ProngTip", 0.22, CF(tip), glow, NEON, SMALL)
		end
		local core = pv * CF(0, 0, -2.6)
		K.ball(barrel, "Core", 0.62, core, BLACK, SP, SMALL)
		local r1 = core * ANG(RAD(70), 0, 0)
		ring(group(barrel, "GravityRing", r1, { Spin = 150 }), "GravityRing", 0.5, 0.06, 0.06, r1, { glow, rgb(60, 20, 110) }, NEON, 12)
		local r2 = core * ANG(RAD(10), 0, RAD(60))
		ring(group(barrel, "GravityRing", r2, { Spin = -120 }), "GravityRing", 0.62, 0.06, 0.06, r2, { rgb(170, 90, 255), WHITE }, NEON, 14)
		sparks(anchor(barrel, core), glow, 4, 0.3, 1.2)
		return core.Position, head, { PitchBias = 4 }
	end
	-- hooded pod
	P(barrel, "Pod", V3(1.95, 1.45, 2.0), pv * CF(0, 0, -0.1), paint, paintMat)
	P(barrel, "PodTop", V3(2.05, 0.16, 1.2), pv * CF(0, 0.8, 0.3), body, bodyMat, SMALL)
	P(barrel, "PodNose", V3(1.95, 0.45, 0.9), pv * CF(0, 0.95, -0.66), body, bodyMat, { shape = WEDGE, shadow = false })
	for _, sx in ipairs({ -1, 1 }) do
		P(barrel, "PodArmor", V3(0.12, 1.25, 1.7), pv * CF(sx * 1.02, 0, -0.1), body, bodyMat, SMALL)
		P(barrel, "PodStripe", V3(0.05, 0.14, 1.5), pv * CF(sx * 1.09, 0.35, -0.1), glow, NEON, SMALL)
	end
	P(barrel, "Face", V3(1.8, 1.3, 0.08), pv * CF(0, 0, -1.12), K.darker(paint, 0.5), METAL, SMALL)
	for i = 0, 3 do P(barrel, "Vent", V3(1.5, 0.08, 0.06), pv * CF(0, -0.45 + i * 0.3, 0.92), BLACK, SP, SMALL) end
	local cols, rows, d = 3, 2, 0.46
	if v == "Cluster" then cols, rows, d = 3, 3, 0.34 elseif v == "Gravity" then cols, rows, d = 2, 1, 0.74 end
	for ci = 0, cols - 1 do
		for ri = 0, rows - 1 do
			local x = (ci - (cols - 1) / 2) * (v == "Gravity" and 0.86 or 0.56)
			local y = (ri - (rows - 1) / 2) * (rows == 3 and 0.42 or 0.58)
			local t = pv * CF(x, y, 0)
			K.cylZ(barrel, "Tube", d + 0.12, 0.55, t * CF(0, 0, -1.38), IRON_D, METAL, SMALL)
			K.cylZ(barrel, "TubeRim", d + 0.2, 0.1, t * CF(0, 0, -1.64), b.tr, b.trm, SMALL)
			if v == "Gravity" then
				K.ball(barrel, "Warhead", d * 0.9, t * CF(0, 0, -1.66), rgb(36, 26, 56), SP, SMALL)
				ring(barrel, "WarheadGlow", d * 0.44, 0.06, 0.06, t * CF(0, 0, -1.9) * ANG(RAD(90), 0, 0), glow, NEON, 10)
			else
				pyramid(barrel, "Warhead", d * 0.72, d * 0.8, aimY((t * CF(0, 0, -1.68)).Position, fwd), v == "Cluster" and c or rgb(230, 56, 50), SP)
			end
		end
	end
	return (pv * CF(0, 0, -2.2)).Position, head, { PitchBias = 6 }
end

---------------------------------------------------------------- fantasy

-- ArcaneBallista: rune stone plinth, carved cheeks, rope winch with a cog and crank, a waving banner; gold recurve
-- limbs swept back to a drawn string and a glowing hex bolt. Harpoon (barbed harpoon, coral) / Gale (feathered wing
-- limbs, clouds, wind swirl) / Star (night-blue stone and lacquer, a string of light, stars on the limb tips and the
-- bolt, a turning crown of stars joined by constellation lines over the winch).
Builders.ArcaneBallista = function(b)
	local m, y0, c, v = b.m, b.y0, b.c, b.v
	local harpoon, gale, starv = v == "Harpoon", v == "Gale", v == "Star"
	local stone, stoneMat = STONE, MAT.Slate
	if harpoon then stone, stoneMat = rgb(204, 184, 150), SP
	elseif gale then stone, stoneMat = MARBLE, SP
	elseif starv then stone, stoneMat = rgb(34, 38, 84), SP end
	local wood, woodMat = WOODD, MAT.Wood
	if gale then wood, woodMat = rgb(236, 232, 244), SP
	elseif harpoon then wood = rgb(124, 88, 56)
	elseif starv then wood, woodMat = rgb(58, 64, 124), SP end
	local glow = neon(c)

	P(m, "Plinth", V3(3.4, 0.8, 3.4), CF(0, y0 + 0.4, 0), stone, stoneMat, SOLID)
	P(m, "PlinthCap", V3(3.05, 0.2, 3.05), CF(0, y0 + 0.9, 0), K.lighter(stone, 0.15), stoneMat, SOLID)
	for k = 0, 3 do
		runes(m, CF(0, y0 + 0.45, 0) * ANG(0, k * math.pi / 2, 0) * CF(0, 0, -1.71), 5, glow)
	end
	K.cylY(m, "Turntable", 2.4, 0.2, CF(0, y0 + 1.1, 0), b.tr, b.trm, SOLID)
	if harpoon then
		for i, p in ipairs({ { 1.4, 1.3 }, { -1.45, 1.2 }, { -1.3, -1.4 } }) do
			local col = i % 2 == 0 and rgb(255, 110, 140) or rgb(255, 150, 80)
			for k = 0, 2 do
				gem(m, "Coral", 0.2, 0.75 - k * 0.12, CF(p[1] + (k - 1) * 0.18, y0 + 1.3, p[2]) * ANG(0, k, RAD((k - 1) * 22)), col, SP)
			end
		end
	elseif gale then
		for i = 0, 5 do
			local a = i / 6 * TAU + 0.4
			K.ball(m, "CloudPuff", 0.75 + (i % 2) * 0.2, CF(math.cos(a) * 1.65, y0 + 0.5, math.sin(a) * 1.65), WHITE, SP, SMALL)
		end
	end

	local hy = y0 + 1.2
	local head, barrel, pivotAt = K.newHead(hy)
	for _, sx in ipairs({ -1, 1 }) do
		P(head, "Cheek", V3(0.32, 1.1, 1.8), CF(sx * 0.62, hy + 0.6, 0.2), wood, woodMat)
		P(head, "CheekCap", V3(0.36, 0.12, 1.84), CF(sx * 0.62, hy + 1.18, 0.2), b.tr, b.trm, SMALL)
	end
	K.cylX(head, "Winch", 0.75, 1.0, CF(0, hy + 0.55, 1.0), wood, woodMat)
	for _, x in ipairs({ -0.3, 0, 0.3 }) do
		K.cylX(head, "Rope", 0.82, 0.14, CF(x, hy + 0.55, 1.0), rgb(206, 176, 124), MAT.Fabric, SMALL)
	end
	gear(head, "WinchCog", 0.42, 0.1, CF(0.58, hy + 0.55, 1.0), BRASS, METAL, 10, IRON)
	bar(head, "Crank", V3(0.66, hy + 0.55, 1.0), V3(0.72, hy + 0.15, 1.25), 0.08, 0.08, IRON)
	if starv then
		-- a crown of stars turning over the winch, joined by constellation lines
		local cc = CF(0, hy + 2.65, 0.45)
		local crown = group(head, "StarCrown", cc, { Spin = 22 })
		local pts = {}
		for i = 0, 5 do
			local a = i / 6 * TAU
			pts[i] = cc * V3(math.cos(a) * 0.82, (i % 2) * 0.22 - 0.1, math.sin(a) * 0.82)
			local out = cc:VectorToWorldSpace(V3(math.cos(a), 0, math.sin(a)))
			star(crown, "CrownStar", i % 2 == 0 and 0.26 or 0.19, CFrame.lookAt(pts[i], pts[i] + out), i % 3 == 0 and WHITE or glow)
		end
		for i = 0, 5 do
			bar(crown, "StarLine", pts[i], pts[(i + 1) % 6], 0.035, 0.035, WHITE:Lerp(glow, 0.5), NEON)
		end
		local north = group(head, "NorthStar", cc, { Bob = 0.1, BobSpeed = 1.6 })
		star(north, "NorthStar", 0.36, cc * CF(0, 0.05, 0), WHITE:Lerp(glow, 0.25))
		sparks(anchor(north, cc), glow, 3, 0.3, 1.5)
	elseif not gale then
		K.cylY(head, "Pole", 0.14, 2.4, CF(-0.95, hy + 1.2, 1.05), K.darker(wood, 0.7), MAT.Wood, SMALL)
		pyramid(head, "Finial", 0.24, 0.4, CF(-0.95, hy + 2.4, 1.05), b.tr, b.trm)
		local flag = group(head, "Banner", CF(-0.95, hy + 1.9, 1.05), { Swing = 10, SwingSpeed = 1.3, SpinAxis = V3(0, 1, 0) })
		P(flag, "Flag", V3(0.06, 1.0, 0.8), CF(-0.95, hy + 1.75, 1.47), harpoon and rgb(30, 110, 160) or c, MAT.Fabric, SMALL)
		P(flag, "FlagTrim", V3(0.07, 0.12, 0.82), CF(-0.95, hy + 1.2, 1.47), b.tr, b.trm, SMALL)
		P(flag, "Emblem", V3(0.08, 0.3, 0.3), CF(-0.95, hy + 1.85, 1.47) * ANG(RAD(45), 0, 0), glow, NEON, SMALL)
	end

	local pv = pivotAt(1.05, 0)
	local up = pv.UpVector
	P(barrel, "Stock", V3(0.55, 0.42, 3.3), pv * CF(0, 0, -0.4), wood, woodMat)
	for _, z in ipairs({ 0.6, -0.5, -1.5 }) do P(barrel, "Band", V3(0.62, 0.48, 0.14), pv * CF(0, 0, z), b.tr, b.trm, SMALL) end
	P(barrel, "Nose", V3(0.95, 0.66, 0.5), pv * CF(0, 0.15, -1.95), b.tr, b.trm)
	local by = 0.32 -- bow, string and bolt height
	local tips = {}
	for _, sx in ipairs({ -1, 1 }) do
		local root = pv * V3(sx * 0.45, by, -1.95)
		if gale then
			for f = 0, 3 do
				local r = pv * V3(sx * 0.45, by + 0.05 * f, -1.95 + f * 0.1)
				local out = pv * V3(sx * (2.0 - f * 0.24), by + 0.2 + f * 0.12, -1.2 + f * 0.36)
				feather(barrel, "Feather", r, out, 0.44, 0.12, f == 0 and b.tr or (f % 2 == 1 and WHITE or rgb(214, 232, 255)), f == 0 and b.trm or SP, up)
			end
			tips[sx] = pv * V3(sx * 1.95, by + 0.2, -1.2)
		else
			local mid, tip = pv * V3(sx * 1.28, by, -1.68), pv * V3(sx * 1.78, by, -1.0)
			tips[sx] = tip
			bar(barrel, "Limb", root, mid, 0.32, 0.28, b.tr, b.trm, nil, up)
			bar(barrel, "Limb", mid, tip, 0.26, 0.22, b.tr, b.trm, nil, up)
			bar(barrel, "LimbRune", root + up * 0.15, mid + up * 0.15, 0.08, 0.04, glow, NEON, nil, up)
			if starv then
				star(barrel, "LimbStar", 0.24, CFrame.lookAt(tip, tip + pv.LookVector, up), WHITE:Lerp(glow, 0.3))
			else
				K.ball(barrel, "LimbTip", 0.3, CF(tip), b.tr, b.trm, SMALL)
			end
		end
	end
	local nock = pv * V3(0, by, 0.35)
	local stringCol, stringMat = rgb(245, 238, 220), SP
	if starv then stringCol, stringMat = WHITE:Lerp(glow, 0.45), NEON end
	bar(barrel, "String", tips[-1], nock, 0.05, 0.05, stringCol, stringMat)
	bar(barrel, "String", tips[1], nock, 0.05, 0.05, stringCol, stringMat)
	P(barrel, "Bolt", V3(0.16, 0.16, 2.9), pv * CF(0, by, -1.1), starv and rgb(214, 222, 246) or rgb(222, 200, 160), starv and METAL or MAT.Wood, SMALL)
	for _, sx in ipairs({ -1, 1 }) do
		P(barrel, "Fletch", V3(0.04, 0.28, 0.45), pv * CF(sx * 0.08, by + 0.1, 0.15) * ANG(0, 0, sx * RAD(30)), starv and glow or c, starv and NEON or SP, SMALL)
	end
	local tipZ = -2.8
	if harpoon then
		P(barrel, "HarpoonShaft", V3(0.24, 0.24, 0.5), pv * CF(0, by, -2.6), BRASS, METAL, SMALL)
		pyramid(barrel, "HarpoonHead", 0.42, 0.55, aimY((pv * CF(0, by, -2.85)).Position, pv.LookVector), CHROME, METAL)
		for _, sx in ipairs({ -1, 1 }) do
			bar(barrel, "Barb", pv * V3(sx * 0.05, by, -2.95), pv * V3(sx * 0.34, by, -2.6), 0.08, 0.08, CHROME)
		end
		bar(barrel, "HarpoonRope", pv * V3(0, by - 0.02, -0.2), pv * V3(0.15, 0.1, 0.9), 0.05, 0.05, rgb(206, 176, 124), MAT.Fabric)
		tipZ = -3.4
	elseif gale then
		pyramid(barrel, "BoltTip", 0.36, 0.5, aimY((pv * CF(0, by, -2.6)).Position, pv.LookVector), glow, NEON)
		local sw = pv * CF(0, by, -2.35) * ANG(RAD(90), 0, 0)
		ring(group(barrel, "Swirl", sw, { Spin = 180 }), "Swirl", 0.42, 0.07, 0.07, sw, { WHITE, rgb(120, 220, 255) }, NEON, 10, { transp = 0.15, shadow = false }, 3)
		tipZ = -3.1
	elseif starv then
		-- the bolt carries a star on its point, trailing starlight
		local sc = pv * CF(0, by, -2.55)
		star(barrel, "BoltStar", 0.34, sc, WHITE:Lerp(glow, 0.3))
		pyramid(barrel, "BoltTip", 0.26, 0.42, aimY((pv * CF(0, by, -2.7)).Position, pv.LookVector), WHITE, NEON)
		emitter(anchor(barrel, pv * CF(0, by, -1.4), V3(0.2, 0.2, 2.2)), {
			Texture = SPARK_TEX, Rate = 7, Lifetime = NumberRange.new(0.8, 1.3), Speed = NumberRange.new(0.1, 0.4),
			SpreadAngle = Vector2.new(180, 180), Size = NumberSequence.new({ kp(0, 0), kp(0.3, 0.2), kp(1, 0) }),
			Color = ColorSequence.new(WHITE, glow), LightEmission = 1,
		})
		tipZ = -3.15
	else
		hexPrism(barrel, "BoltHead", 0.24, 0.32, pv * CF(0, by, -2.5), glow, NEON)
		pyramid(barrel, "BoltTip", 0.32, 0.45, aimY((pv * CF(0, by, -2.65)).Position, pv.LookVector), WHITE:Lerp(glow, 0.4), NEON)
		tipZ = -3.1
	end
	return (pv * CF(0, by, tipZ)).Position, head
end

-- CrystalSpire: rune obelisk stump with ice clusters, a floating crystal cluster and orbiting rune rings.
-- Aurora (aurora ribbons) / Orbit (chunky ice rings with ice moons).
Builders.CrystalSpire = function(b)
	local m, y0, c, v = b.m, b.y0, b.c, b.v
	local orbit = v == "Orbit"
	local glow = neon(c)
	K.cylY(m, "Foot", 3.4, 0.35, CF(0, y0 + 0.175, 0), rgb(96, 104, 132), MAT.Slate, SOLID)
	P(m, "Stump", V3(2.0, 1.0, 2.0), CF(0, y0 + 0.85, 0) * ANG(0, RAD(45), 0), rgb(122, 130, 160), MAT.Slate, SOLID)
	P(m, "StumpCap", V3(1.75, 0.2, 1.75), CF(0, y0 + 1.45, 0) * ANG(0, RAD(45), 0), rgb(150, 158, 188), MAT.Slate, SOLID)
	for k = 0, 3 do
		local face = CF(0, y0 + 0.85, 0) * ANG(0, RAD(45) + k * math.pi / 2, 0) * CF(0, 0, -1.01)
		P(m, "Rune", V3(0.34, 0.34, 0.05), face * ANG(0, 0, RAD(45)), glow, NEON, SMALL)
		P(m, "RuneDot", V3(0.12, 0.12, 0.07), face, rgb(122, 130, 160), SP, SMALL)
	end
	for k = 0, 3 do
		local a = k / 4 * TAU
		local at = V3(math.cos(a) * 1.5, y0 + 0.35, math.sin(a) * 1.5)
		for j = 0, 2 do
			local tilt = V3(math.cos(a + (j - 1) * 0.5) * 0.5, 1, math.sin(a + (j - 1) * 0.5) * 0.5)
			local h = 0.9 - j * 0.18
			gem(m, "IceCluster", 0.26, h, aimY(at, tilt) * CF(0, h / 2, 0), ICE, MAT.Ice, { foot = false })
		end
	end
	tierBand(b, 3.44, y0 + 0.36)

	local hy = y0 + 1.55
	local head, barrel, pivotAt = K.newHead(hy)
	local r1 = CF(0, hy + 1.45, 0) * ANG(RAD(22), 0, RAD(8))
	local g1 = group(head, "Orbit", r1, { Spin = 40 })
	local r2 = CF(0, hy + 1.6, 0) * ANG(RAD(-18), 0, RAD(-12))
	local g2 = group(head, "Orbit", r2, { Spin = -55 })
	if orbit then
		ring(g1, "IceRing", 1.45, 0.26, 0.3, r1, ICE, MAT.Ice, 18)
		ring(g2, "IceRing", 1.15, 0.2, 0.24, r2, rgb(150, 210, 255), MAT.Glacier, 15)
		K.ball(g1, "Moon", 0.42, r1 * CF(1.45, 0, 0), WHITE, MAT.Ice, SMALL)
		K.ball(g2, "Moon", 0.32, r2 * CF(-1.15, 0, 0), glow, NEON, SMALL)
	else
		ring(g1, "RuneRing", 1.4, 0.08, 0.14, r1, glow, NEON, 18, nil, 3)
		ring(g2, "RuneRing", 1.1, 0.1, 0.1, r2, b.tr, b.trm, 14)
	end
	if v == "Aurora" then
		local cols = { rgb(40, 255, 140), rgb(40, 200, 255), rgb(170, 80, 255) }
		for i = 0, 2 do
			local rc = CF(0, hy + 1.0, 0) * ANG(0, RAD(150 + i * 30), 0) * CF(0, 0, -1.05)
			local g = group(head, "Ribbon", rc, { Swing = 10, SwingSpeed = 1.0 + i * 0.3, SpinAxis = V3(0, 1, 0) })
			P(g, "Ribbon", V3(0.7, 2.2, 0.05), rc * CF(0, 1.0, 0), cols[i + 1], NEON, { transp = 0.38, shadow = false })
		end
	end
	local pv = pivotAt(1.5, 0)
	local f = group(barrel, "Float", pv, { Bob = 0.15, BobSpeed = 1.4 })
	gem(f, "Crystal", 0.85, 2.5, pv, glow, NEON)
	for i = 0, 3 do
		local a = i / 4 * TAU + 0.4
		local at = pv * CF(math.cos(a) * 0.5, -0.35, math.sin(a) * 0.5)
		gem(f, "Shard", 0.36, 1.1, aimY(at.Position, V3(math.cos(a) * 0.45, 1, math.sin(a) * 0.45)), ICE, MAT.Glass, { transp = 0.1, shadow = false })
	end
	emitter(anchor(f, pv), {
		Texture = SPARK_TEX, Rate = 4, Lifetime = NumberRange.new(1.2, 2), Speed = NumberRange.new(0.3, 0.8),
		SpreadAngle = Vector2.new(180, 180), Size = NumberSequence.new({ kp(0, 0), kp(0.4, 0.2), kp(1, 0) }),
		Color = ColorSequence.new(WHITE, glow), LightEmission = 1, Acceleration = V3(0, -0.4, 0),
	})
	return (pv * CF(0, 1.2, 0)).Position, head, { NoPitch = true }
end

-- TimeClock: a frozen clock tower that turns to face the enemy: ticking hands, turning side cogs, stepped roof with
-- an ice spire, icicles and falling snow.
Builders.TimeClock = function(b)
	local m, y0, c = b.m, b.y0, b.c
	local glow = neon(c)
	local case = rgb(44, 60, 98)
	P(m, "Tower", V3(2.8, 1.3, 2.8), CF(0, y0 + 0.65, 0), rgb(152, 166, 192), MAT.Slate, SOLID)
	P(m, "TowerCap", V3(3.1, 0.22, 3.1), CF(0, y0 + 1.36, 0), b.tr, b.trm, SOLID)
	for _, z in ipairs({ -1.5, 1.5 }) do
		for i = 0, 6 do
			pyramid(m, "Icicle", 0.2, 0.42 + (i % 3) * 0.14, CF(-1.35 + i * 0.45, y0 + 1.25, z) * ANG(math.pi, 0, 0), ICE, MAT.Ice)
		end
	end
	K.cylY(m, "Turntable", 2.3, 0.14, CF(0, y0 + 1.54, 0), b.tr, b.trm, SOLID)
	tierBand(b, 2.84, y0 + 1.15)

	local hy = y0 + 1.6
	local head, barrel, pivotAt = K.newHead(hy)
	P(head, "Case", V3(2.3, 2.3, 1.2), CF(0, hy + 1.2, 0.15), case, MAT.Wood)
	for _, y in ipairs({ 0.1, 2.32 }) do P(head, "CaseTrim", V3(2.45, 0.16, 1.3), CF(0, hy + y, 0.15), b.tr, b.trm, SMALL) end
	for _, sx in ipairs({ -1, 1 }) do K.cylY(head, "Pillar", 0.28, 2.2, CF(sx * 1.13, hy + 1.2, -0.42), b.tr, b.trm, SMALL) end
	for i, w in ipairs({ 2.6, 1.9, 1.2 }) do
		P(head, "Roof", V3(w, 0.3, w * 0.58), CF(0, hy + 2.2 + i * 0.3, 0.15), K.darker(case, 0.75), MAT.Slate)
	end
	gem(head, "Spire", 0.5, 1.4, CF(0, hy + 3.7, 0.15), glow, NEON)
	-- face
	local fc = CF(0, hy + 1.3, -0.47)
	K.cylZ(head, "FaceRim", 2.0, 0.14, fc, b.tr, b.trm)
	K.cylZ(head, "Face", 1.75, 0.06, fc * CF(0, 0, -0.08), rgb(246, 242, 228), SP, SMALL)
	for i = 0, 11 do
		P(head, "Tick", V3(0.08, i % 3 == 0 and 0.26 or 0.13, 0.03), fc * CF(0, 0, -0.12) * ANG(0, 0, i / 12 * TAU) * CF(0, 0.7, 0), rgb(40, 44, 62), SP, SMALL)
	end
	local hour = group(head, "HourHand", fc * CF(0, 0, -0.14), { Spin = 8, SpinAxis = V3(0, 0, 1) })
	P(hour, "Hand", V3(0.1, 0.46, 0.03), fc * CF(0, 0.2, -0.14), rgb(34, 38, 56), SP, SMALL)
	local minute = group(head, "MinuteHand", fc * CF(0, 0, -0.16), { Spin = 48, SpinAxis = V3(0, 0, 1) })
	P(minute, "Hand", V3(0.07, 0.66, 0.03), fc * CF(0, 0.3, -0.16), rgb(34, 38, 56), SP, SMALL)
	K.ball(head, "HandCap", 0.2, fc * CF(0, 0, -0.18), b.tr, b.trm, SMALL)
	gem(head, "FrostShard", 0.2, 0.62, fc * CF(0.78, 0.74, -0.1) * ANG(0, 0, RAD(-35)), ICE, MAT.Ice)
	gem(head, "FrostShard", 0.16, 0.48, fc * CF(-0.82, -0.72, -0.1) * ANG(0, 0, RAD(140)), ICE, MAT.Ice)
	for _, sx in ipairs({ -1, 1 }) do
		local a = CF(sx * 1.2, hy + 0.75, 0.35)
		gear(group(head, "SideCog", a, { Spin = sx * 30, SpinAxis = V3(1, 0, 0) }), "SideCog", 0.5, 0.12, a, BRASS, METAL, 12, IRON)
		local a2 = CF(sx * 1.2, hy + 1.5, 0.62)
		gear(group(head, "SideCog", a2, { Spin = -sx * 47, SpinAxis = V3(1, 0, 0) }), "SideCog", 0.32, 0.12, a2, COPPER, METAL, 9, IRON)
	end
	emitter(anchor(head, CF(0, hy + 2.6, 0), V3(3, 0.2, 3)), {
		Texture = SPARK_TEX, Rate = 4, Lifetime = NumberRange.new(2, 3), Speed = NumberRange.new(0.2, 0.5),
		SpreadAngle = Vector2.new(30, 30), Acceleration = V3(0, -0.8, 0), EmissionDirection = Enum.NormalId.Bottom,
		Size = NumberSequence.new({ kp(0, 0.2), kp(1, 0) }), Color = ColorSequence.new(WHITE, ICE), LightEmission = 0.6,
	})
	local pv = pivotAt(1.3, -0.62)
	return (pv * CF(0, 0, -0.1)).Position, head, { NoPitch = true }
end

-- BeastMaw: a sea serpent rising from a pool, finned neck, open jaws with teeth, glowing eyes and a lit throat.
Builders.BeastMaw = function(b)
	local m, y0, c = b.m, b.y0, b.c
	local skin, belly, dark = c, K.lighter(c, 0.45), K.darker(c, 0.55)
	K.cylY(m, "Rim", 3.7, 0.5, CF(0, y0 + 0.25, 0), rgb(96, 100, 112), MAT.Slate, SOLID)
	K.cylY(m, "Water", 3.2, 0.12, CF(0, y0 + 0.5, 0), rgb(40, 150, 190), MAT.Glass, { transp = 0.15, solid = true })
	for i = 0, 7 do
		local a = i / 8 * TAU + 0.2
		blob(m, "Rock", V3(0.75, 0.5 + (i % 3) * 0.12, 0.6), CF(math.cos(a) * 1.72, y0 + 0.55, math.sin(a) * 1.72) * ANG(0, a, 0), rgb(110, 114, 128), MAT.Slate, SMALL)
	end
	tierBand(b, 3.74, y0 + 0.12)
	emitter(anchor(m, CF(0, y0 + 0.6, 0), V3(2.6, 0.1, 2.6)), {
		Texture = SPARK_TEX, Rate = 3, Lifetime = NumberRange.new(0.6, 1.0), Speed = NumberRange.new(0.5, 1),
		Size = NumberSequence.new({ kp(0, 0.15), kp(1, 0) }), Color = ColorSequence.new(rgb(200, 245, 255)), LightEmission = 0.5,
		EmissionDirection = Enum.NormalId.Top,
	})

	local hy = y0 + 0.5
	local head, barrel, pivotAt = K.newHead(hy)
	for k = 0, 6 do
		local t = k / 6
		local d = 1.25 - t * 0.35
		local y, z = hy + 0.3 + t * 2.0, 0.6 - t * 0.75
		blob(head, "Neck", V3(d, d * 0.9, d), CF(0, y, z), skin, SP)
		blob(head, "Belly", V3(d * 0.68, d * 0.55, 0.3), CF(0, y, z - d * 0.42), belly, SP, SMALL)
		pyramid(head, "Fin", 0.28, 0.5 - t * 0.2, aimY(V3(0, y + d * 0.3, z + d * 0.35), V3(0, 0.6, 1)), dark, SP)
	end
	local pv = pivotAt(2.45, -0.25)
	blob(barrel, "Skull", V3(1.3, 0.85, 1.7), pv * CF(0, 0.15, -0.35), skin, SP)
	blob(barrel, "Snout", V3(1.0, 0.5, 1.1), pv * CF(0, 0.05, -1.05), skin, SP)
	local jaw = pv * CF(0, -0.25, -0.2) * ANG(RAD(-28), 0, 0)
	blob(barrel, "Jaw", V3(0.95, 0.35, 1.5), jaw * CF(0, 0, -0.65), K.darker(skin, 0.85), SP)
	for i = -2, 2 do
		pyramid(barrel, "Tooth", 0.16, 0.26, pv * CF(i * 0.17, -0.14, -1.42 + math.abs(i) * 0.12) * ANG(math.pi, 0, 0), BONE, SP)
		pyramid(barrel, "Tooth", 0.14, 0.22, jaw * CF(i * 0.15, 0.12, -1.2 + math.abs(i) * 0.12), BONE, SP)
	end
	K.ball(barrel, "Throat", 0.5, pv * CF(0, -0.12, -0.85), neon(c), NEON, SMALL)
	for _, sx in ipairs({ -1, 1 }) do
		K.ball(barrel, "Eye", 0.28, pv * CF(sx * 0.5, 0.42, -0.75), rgb(255, 220, 60), NEON, SMALL)
		P(barrel, "Pupil", V3(0.05, 0.2, 0.05), pv * CF(sx * 0.63, 0.42, -0.78), BLACK, SP, SMALL)
		pyramid(barrel, "Horn", 0.2, 0.95, aimY((pv * CF(sx * 0.42, 0.5, -0.1)).Position, pv:VectorToWorldSpace(V3(sx * 0.4, 0.5, 0.75))), dark, SP)
		P(barrel, "Frill", V3(0.05, 0.7, 0.8), pv * CF(sx * 0.72, 0.25, 0.2) * ANG(0, sx * RAD(25), sx * RAD(-20)), K.lighter(c, 0.2), SP, { transp = 0.1, shadow = false })
	end
	return (pv * CF(0, -0.12, -1.5)).Position, head
end

-- SpiritBrazier: an iron bowl with skulls on three clawed legs and a flickering ghost flame (Variant "Brazier"; the
-- hanging ghost-lantern variant was removed with the lanterns on 2026-12-16).
Builders.SpiritBrazier = function(b)
	local m, y0, c = b.m, b.y0, b.c
	local ghost = neon(c)
	local iron = rgb(44, 42, 54)
	K.cylY(m, "Slab", 3.4, 0.35, CF(0, y0 + 0.175, 0), rgb(70, 66, 86), MAT.Slate, SOLID)
	tierBand(b, 3.44, y0 + 0.3)
	smoke(anchor(m, CF(0, y0 + 0.4, 0), V3(2.6, 0.1, 2.6)), K.lighter(c, 0.2), 2.5, 0.5)

	for i = 0, 2 do
		local a = i / 3 * TAU + RAD(90)
		local cs, sn = math.cos(a), math.sin(a)
		local foot, knee, top = V3(cs * 1.4, y0 + 0.4, sn * 1.4), V3(cs * 1.15, y0 + 1.15, sn * 1.15), V3(cs * 0.55, y0 + 1.58, sn * 0.55)
		bar(m, "Leg", foot, knee, 0.24, 0.24, iron, METAL, SOLID)
		bar(m, "Leg", knee, top, 0.2, 0.2, iron, METAL, SOLID)
		K.ball(m, "Knee", 0.3, CF(knee), b.tr, b.trm, SMALL)
		for t = -1, 1 do
			local ta = a + t * 0.5
			pyramid(m, "Talon", 0.14, 0.42, aimY(foot + V3(math.cos(ta) * 0.1, -0.08, math.sin(ta) * 0.1), V3(math.cos(ta), -0.35, math.sin(ta))), b.tr, b.trm)
		end
	end

	local hy = y0 + 1.6
	local head, barrel, pivotAt = K.newHead(hy)
	K.cylY(head, "BowlBase", 0.8, 0.3, CF(0, hy + 0.15, 0), iron, METAL)
	K.cylY(head, "Bowl", 1.9, 0.55, CF(0, hy + 0.55, 0), iron, METAL)
	K.cylY(head, "BowlRim", 2.25, 0.16, CF(0, hy + 0.86, 0), b.tr, b.trm)
	K.cylY(head, "Coals", 1.7, 0.1, CF(0, hy + 0.84, 0), rgb(32, 24, 44), SP, SMALL)
	for i = 0, 5 do
		local a = i / 6 * TAU
		pyramid(head, "RimSpike", 0.16, 0.36, CF(math.cos(a) * 1.08, hy + 0.94, math.sin(a) * 1.08), b.tr, b.trm)
	end
	for i = 0, 3 do
		local a = i / 4 * TAU
		local s = CF(0, hy + 0.55, 0) * ANG(0, a, 0) * CF(0, 0, -0.98)
		K.ball(head, "Skull", 0.42, s, BONE, SP, SMALL)
		for _, sx in ipairs({ -1, 1 }) do K.ball(head, "SkullEye", 0.1, s * CF(sx * 0.09, 0.04, -0.17), ghost, NEON, SMALL) end
	end
	for i = 0, 2 do
		local a = i / 3 * TAU + RAD(30)
		for k = 0, 3 do
			P(head, "Chain", V3(0.1, 0.22, k % 2 == 0 and 0.16 or 0.05), CF(math.cos(a) * 1.1, hy + 0.7 - k * 0.2, math.sin(a) * 1.1) * ANG(0, a + (k % 2) * math.pi / 2, 0), iron, METAL, SMALL)
		end
	end
	local pv = pivotAt(1.55, 0)
	local fl = group(barrel, "Flame", pv, { Bob = 0.08, BobSpeed = 5 })
	blob(fl, "Flame", V3(1.2, 1.5, 1.2), pv * CF(0, -0.15, 0), ghost, NEON, { transp = 0.3, shadow = false })
	blob(fl, "FlameCore", V3(0.65, 1.1, 0.65), pv * CF(0, -0.2, 0), WHITE:Lerp(ghost, 0.35), NEON, SMALL)
	pyramid(fl, "FlameTip", 0.5, 1.0, pv * CF(0, 0.45, 0) * ANG(0, RAD(45), 0), ghost, NEON, { transp = 0.25, shadow = false })
	local fire = Instance.new("Fire")
	fire.Color, fire.SecondaryColor = ghost, K.darker(c, 0.5)
	fire.Size, fire.Heat = 4, 7
	fire.Parent = barrel.PrimaryPart
	return pv.Position, head, { NoPitch = true }
end

-- AngelLance: marble steps, a column with spread feathered wings (gently beating) and a turning sun halo; a golden
-- lance with a stepped vamplate and a dawn-light blade. Halo: an aurora halo (green, cyan and violet) with a
-- counter-turning inner ring and aurora ribbons hanging behind it, mint silver in place of gold, night-blue steps
-- and column, bigger mint and ice-blue wings, a mint blade trailing light.
Builders.AngelLance = function(b)
	local m, y0 = b.m, b.y0
	local aur = b.v == "Halo"
	local gold, goldMat = b.tr, b.trm
	if aur then gold, goldMat = rgb(150, 228, 212), METAL end -- Halo: mint silver, so it doesn't read as the gold lance
	local dawn = aur and neon(b.c) or rgb(255, 214, 90)
	local AUR = { rgb(60, 255, 170), rgb(60, 205, 255), rgb(170, 110, 255) }
	-- Halo: a night-sky base, so the aurora colours read in full sun (white marble bloomed out on phones)
	local stone, stone2 = rgb(222, 220, 232), MARBLE
	if aur then stone, stone2 = rgb(30, 44, 72), rgb(50, 74, 108) end
	K.cylY(m, "Step1", 3.6, 0.4, CF(0, y0 + 0.2, 0), stone, SP, SOLID)
	K.cylY(m, "Step1Trim", 3.66, 0.1, CF(0, y0 + 0.38, 0), gold, goldMat, SMALL)
	K.cylY(m, "Step2", 2.8, 0.45, CF(0, y0 + 0.62, 0), stone2, SP, SOLID)
	K.cylY(m, "Step2Trim", 2.86, 0.1, CF(0, y0 + 0.84, 0), gold, goldMat, SMALL)
	tierBand(b, 3.64, y0 + 0.12)

	local hy = y0 + 0.9
	local head, barrel, pivotAt = K.newHead(hy)
	K.cylY(head, "Column", 1.0, 0.9, CF(0, hy + 0.45, 0.2), stone2, SP)
	K.cylY(head, "Capital", 1.4, 0.22, CF(0, hy + 0.98, 0.2), gold, goldMat)
	local hc = CF(0, hy + 1.65, 0.85) * ANG(RAD(90), 0, 0)
	local halo = group(head, "Halo", hc, { Spin = 20 })
	local hr = aur and 1.2 or 1.05
	ring(halo, "Halo", hr, 0.12, 0.1, hc, aur and AUR or dawn, NEON, aur and 24 or 20)
	for i = 0, 7 do
		local a = i / 8 * TAU
		pyramid(halo, "HaloRay", 0.2, 0.4, aimY(hc * V3(math.cos(a) * (hr + 0.07), 0, math.sin(a) * (hr + 0.07)), hc:VectorToWorldSpace(V3(math.cos(a), 0, math.sin(a)))), gold, goldMat)
	end
	if aur then
		ring(group(head, "HaloInner", hc, { Spin = -34 }), "HaloInner", 0.86, 0.07, 0.07, hc, { WHITE, AUR[2], AUR[1] }, NEON, 18, nil, 3)
		-- aurora ribbons hanging behind the halo, swaying
		for i = 0, 2 do
			local rc = CF((i - 1) * 0.58, hy + 2.0, 1.3)
			local g = group(head, "Ribbon", rc, { Swing = 8, SwingSpeed = 0.9 + i * 0.3, SpinAxis = V3(1, 0, 0) })
			P(g, "Ribbon", V3(0.44, 1.6, 0.05), rc * CF(0, -0.8, 0), AUR[i + 1], NEON, { transp = 0.4, shadow = false })
		end
	end
	for _, sx in ipairs({ -1, 1 }) do
		local S = V3(sx * 0.55, hy + 1.15, 0.5)
		local g = group(head, "Wing", CF(S), { Swing = sx * 5, SwingSpeed = 1.1, SpinAxis = V3(0, 0, 1) })
		wing(g, S, sx, aur and 1.1 or 1.0, aur and rgb(150, 232, 206) or IVORY, aur and rgb(140, 196, 246) or rgb(224, 228, 244), gold, goldMat)
		K.ball(g, "Shoulder", 0.42, CF(S), gold, goldMat, SMALL)
	end

	local pv = pivotAt(1.3, -0.2)
	K.cylZ(barrel, "Grip", 0.36, 0.9, pv * CF(0, 0, 0.55), rgb(150, 30, 44), MAT.Fabric)
	K.ball(barrel, "Pommel", 0.44, pv * CF(0, 0, 1.05), gold, goldMat, SMALL)
	for i, d in ipairs({ 1.1, 0.82, 0.56 }) do
		K.cylZ(barrel, "Vamplate", d, 0.18, pv * CF(0, 0, -0.05 - i * 0.17), gold, goldMat)
	end
	K.cylZ(barrel, "Shaft", 0.3, 2.4, pv * CF(0, 0, -1.5), gold, goldMat)
	K.cylZ(barrel, "BladeCollar", 0.52, 0.18, pv * CF(0, 0, -2.75), gold, goldMat, SMALL)
	gem(barrel, "Blade", 0.46, 1.7, aimY((pv * CF(0, 0, -3.65)).Position, pv.LookVector), dawn, NEON)
	if aur then
		emitter(anchor(barrel, pv * CF(0, 0, -3.65), V3(0.3, 0.3, 1.4)), {
			Texture = SPARK_TEX, Rate = 8, Lifetime = NumberRange.new(0.7, 1.2), Speed = NumberRange.new(0.1, 0.4),
			SpreadAngle = Vector2.new(180, 180), Size = NumberSequence.new({ kp(0, 0), kp(0.3, 0.22), kp(1, 0) }),
			Color = ColorSequence.new({ ColorSequenceKeypoint.new(0, AUR[1]), ColorSequenceKeypoint.new(0.5, AUR[2]), ColorSequenceKeypoint.new(1, AUR[3]) }),
			LightEmission = 1,
		})
	end
	return (pv * CF(0, 0, -4.4)).Position, head
end

---------------------------------------------------------------- cosmic

-- Singularity: obsidian disc with floating shards and a glowing rim. Horizon (black hole, photon ring, spinning
-- accretion disk, jet) / Zephyr (a flared wind horn with a spinning swirl and a halo; it aims) / Prism (a floating
-- glass prism splitting a white beam into a rainbow, counter-rotating rings) / Paradox (three-axis rainbow
-- gyroscope round a white core, a turning impossible triangle).
Builders.Singularity = function(b)
	local m, y0, c, v = b.m, b.y0, b.c, b.v
	local zephyr = v == "Zephyr"
	local RB = K.C.RAINBOW
	local rainbow = v == "Prism" or v == "Paradox"
	local glow = neon(c)
	local baseCol, baseMat = rgb(26, 22, 36), SP
	if zephyr then baseCol = MARBLE end
	K.cylY(m, "Disc", 3.5, 0.4, CF(0, y0 + 0.2, 0), baseCol, baseMat, SOLID)
	K.cylY(m, "DiscTop", 3.0, 0.12, CF(0, y0 + 0.44, 0), K.lighter(baseCol, 0.12), baseMat, SOLID)
	ring(m, "DiscGlow", 1.72, 0.08, 0.1, CF(0, y0 + 0.42, 0), rainbow and RB or (zephyr and rgb(90, 210, 255) or glow), NEON, 24)
	if zephyr then
		for i = 0, 7 do
			local a = i / 8 * TAU
			K.ball(m, "CloudPuff", 0.72 + (i % 2) * 0.25, CF(math.cos(a) * 1.5, y0 + 0.65, math.sin(a) * 1.5), WHITE, SP, SMALL)
		end
	else
		local sh = group(m, "Shards", CF(0, y0 + 1.0, 0), { Spin = 12 })
		for i = 0, 5 do
			local a = i / 6 * TAU
			local at = CF(math.cos(a) * 1.55, y0 + 1.15 + (i % 2) * 0.2, math.sin(a) * 1.55) * ANG(0, -a, RAD(16))
			gem(sh, "Shard", 0.34, 1.0, at, rainbow and RB[i % #RB + 1] or rgb(40, 32, 60), rainbow and NEON or SP)
			if not rainbow then P(sh, "ShardEdge", V3(0.06, 0.7, 0.06), at * CF(0, 0, -0.17), glow, NEON, SMALL) end
		end
	end

	local hy = y0 + 0.9
	local head, barrel, pivotAt = K.newHead(hy)

	if zephyr then
		local pv = pivotAt(1.55, 0.25)
		local soft = IVORY
		local secs = { { 0.85, 0.45 }, { 1.0, -0.2 }, { 1.22, -0.85 }, { 1.5, -1.45 }, { 1.85, -1.95 } }
		for i, s in ipairs(secs) do
			K.cylZ(barrel, "Horn", s[1], 0.7, pv * CF(0, 0, s[2]), soft, SP)
			if i < #secs then K.cylZ(barrel, "HornBand", s[1] + 0.1, 0.12, pv * CF(0, 0, s[2] - 0.35), i % 2 == 1 and b.tr or glow, i % 2 == 1 and b.trm or NEON, SMALL) end
		end
		K.cylZ(barrel, "Bell", 2.2, 0.2, pv * CF(0, 0, -2.35), b.tr, b.trm)
		K.cylZ(barrel, "BellGlow", 1.7, 0.05, pv * CF(0, 0, -2.3), rgb(120, 220, 255), NEON, { transp = 0.2, shadow = false })
		local sc = pv * CF(0, 0, -2.4) * ANG(RAD(90), 0, 0)
		local swirl = group(barrel, "Swirl", sc, { Spin = 220 })
		for i = 0, 2 do
			local a = i / 3 * TAU
			bar(swirl, "SwirlArm", sc * V3(0, 0, 0), sc * V3(math.cos(a) * 0.8, 0, math.sin(a) * 0.8), 0.16, 0.12, WHITE, NEON)
			K.ball(swirl, "SwirlTip", 0.26, sc * CF(math.cos(a + 0.4) * 0.8, 0, math.sin(a + 0.4) * 0.8), WHITE, NEON, SMALL)
		end
		local hc = CF(0, hy + 1.6, 1.25) * ANG(RAD(90), 0, 0)
		local halo = group(head, "Halo", hc, { Spin = -40 })
		ring(halo, "Halo", 1.25, 0.12, 0.16, hc, { WHITE, rgb(120, 220, 255) }, NEON, 22, { transp = 0.1, shadow = false }, 4)
		K.cylY(head, "Neck", 0.7, 1.2, CF(0, hy + 0.6, 0.25), soft, SP)
		K.cylY(head, "NeckBand", 0.8, 0.12, CF(0, hy + 1.1, 0.25), b.tr, b.trm, SMALL)
		emitter(anchor(barrel, pv * CF(0, 0, -2.45)), {
			Texture = SMOKE_TEX, Rate = 4, Lifetime = NumberRange.new(0.8, 1.3), Speed = NumberRange.new(1.5, 2.5),
			SpreadAngle = Vector2.new(25, 25), EmissionDirection = Enum.NormalId.Front,
			Size = NumberSequence.new({ kp(0, 0.4), kp(1, 1.4) }), Transparency = NumberSequence.new({ kp(0, 0.55), kp(1, 1) }),
			Color = ColorSequence.new(WHITE), LightEmission = 0.3, RotSpeed = NumberRange.new(-120, 120),
		})
		return (pv * CF(0, 0, -2.45)).Position, head, { PitchBias = 4 }
	end

	local C = pivotAt(1.75, 0)
	if v == "Horizon" then
		K.ball(barrel, "Core", 1.25, C, BLACK, SP, SMALL)
		ring(barrel, "Photon", 0.7, 0.06, 0.08, C * ANG(RAD(90), 0, 0), rgb(255, 232, 196), NEON, 20)
		local dc = C * ANG(RAD(14), 0, RAD(6))
		local disk = group(head, "Disk", dc, { Spin = 45 })
		ring(disk, "Disk", 0.98, 0.28, 0.05, dc, rgb(255, 236, 190), NEON, 18)
		ring(disk, "Disk", 1.28, 0.3, 0.05, dc, rgb(255, 150, 40), NEON, 22)
		ring(disk, "Disk", 1.6, 0.3, 0.05, dc, rgb(230, 60, 30), NEON, 26, { transp = 0.2, shadow = false })
		P(head, "Jet", V3(0.12, 1.6, 0.12), CF(0, hy + 1.75 + 1.45, 0), rgb(150, 190, 255), NEON, { transp = 0.3, shadow = false })
	elseif v == "Prism" then
		K.cylY(head, "Void", 2.0, 0.06, CF(0, hy + 0.35, 0), BLACK, SP, SMALL)
		ring(head, "VoidRim", 1.0, 0.08, 0.08, CF(0, hy + 0.37, 0), RB, NEON, 20)
		local f = group(barrel, "Float", C, { Bob = 0.14, BobSpeed = 1.3 })
		-- lying across the beam, so its triangle shows from the side: white light in at the back, rainbow out the front
		local pc = C
		for _, sz in ipairs({ -1, 1 }) do
			P(f, "Prism", V3(1.7, 1.05, 0.62), pc * CF(0, 0, sz * 0.31) * ANG(0, sz == 1 and math.pi or 0, 0), rgb(200, 226, 255), MAT.Glass,
				{ shape = WEDGE, transp = 0.28, shadow = false })
		end
		for i, e in ipairs({ { 0.525, 0.62 }, { 0.525, -0.62 }, { -0.525, 0 } }) do
			P(f, "PrismEdge", V3(1.72, 0.08, 0.08), pc * CF(0, -e[1], e[2]), RB[i * 2 - 1], NEON, SMALL)
		end
		P(barrel, "Beam", V3(0.12, 0.12, 1.6), C * CF(0, 0.05, 1.05), WHITE, NEON, { transp = 0.2, shadow = false })
		for i = 1, 6 do
			local x = (i - 3.5) / 2.5 * 0.9
			bar(barrel, "Spectrum", C * V3(0, -0.05, -0.25), C * V3(x, -0.25 - i * 0.04, -2.3), 0.16, 0.05, RB[(i - 1) % #RB + 1], NEON, { transp = 0.1, shadow = false })
		end
		local r1 = C * ANG(RAD(30), 0, 0)
		ring(group(head, "Ring", r1, { Spin = 60 }), "Ring", 1.25, 0.1, 0.1, r1, RB, NEON, 20)
		local r2 = C * ANG(RAD(-30), 0, RAD(20))
		ring(group(head, "Ring", r2, { Spin = -75 }), "Ring", 1.5, 0.08, 0.08, r2, RB, NEON, 24, nil, 4)
		sparks(anchor(barrel, C), WHITE, 2, 0.3, 1.5)
		return (C * CF(0, -0.3, -2.3)).Position, head, { NoPitch = true }
	else
		K.ball(barrel, "Core", 0.72, C, WHITE, NEON, SMALL)
		K.ball(barrel, "CoreShell", 0.98, C, rgb(230, 220, 255), MAT.Glass, { transp = 0.55, shadow = false })
		local axes = { ANG(0, 0, RAD(90)), ANG(RAD(90), 0, 0), CFrame.identity }
		for i, r in ipairs({ 1.55, 1.3, 1.05 }) do
			local rc = C * axes[i]
			ring(group(head, "Gyro", rc, { Spin = ({ 40, -55, 70 })[i] }), "Gyro", r, 0.12, 0.14, rc, RB, NEON, 18 + i * 2)
		end
		local tc = C * ANG(RAD(70), 0, 0)
		local tri = group(head, "Triangle", tc, { Spin = 25 })
		local pts = {}
		for i = 0, 2 do
			local a = i / 3 * TAU
			pts[i + 1] = tc * V3(math.cos(a) * 0.62, 0, math.sin(a) * 0.62)
		end
		for i = 1, 3 do bar(tri, "Edge", pts[i], pts[i % 3 + 1], 0.12, 0.12, b.tr, b.trm) end
	end
	sparks(anchor(barrel, C), rainbow and WHITE or glow, 2, 0.3, 1.5)
	return C.Position, head, { NoPitch = true }
end

---------------------------------------------------------------- build

-- design = Data.TurretDesigns entry { Design, Variant }; ctx = { Model, Item, L (ItemModels look), Y0, Size, K }
function TurretDesigns.Build(design, ctx)
	K = ctx.K
	local L = ctx.L
	local t = L.Tier
	local b = {
		m = ctx.Model, y0 = ctx.Y0, L = L, item = ctx.Item, v = design.Variant, c = ctx.Item.Color or WHITE,
		tr = L.Trim, trm = L.TrimMat, order = t.Order, rainbow = t.Rainbow,
	}
	local tip, head, opts = Builders[design.Design](b)
	opts = opts or {}
	local yaw = head.PrimaryPart
	local muzzle = Instance.new("Attachment")
	muzzle.Name = "Muzzle"
	muzzle.Position = yaw.CFrame:PointToObjectSpace(tip)
	muzzle.Parent = yaw
	head:SetAttribute("PitchBias", opts.PitchBias or 0)
	if opts.NoPitch then head:SetAttribute("NoPitch", true) end
	head.Parent = b.m
	if t.Light then K.glowLight(yaw, L.Accent, 12) end
	if t.Particles then
		K.sparkles(anchor(b.m, CF(0, b.y0 + 1.2, 0), V3(3, 0.3, 3)), L, 2 + t.Order * 0.5, 0.35)
	end
end

return TurretDesigns
