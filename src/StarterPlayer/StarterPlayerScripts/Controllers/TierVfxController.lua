-- TierVfxController: client-only rarity eye candy for placed turrets and structures (Data.Fx.TierVfx).
--  * Tier VFX: built locally for items in workspace.Placed within Radius of the camera (removed past
--    DropRadius), so the server and ViewportFrames never carry them. They grow with rarity: rim glow
--    (Uncommon), rising motes (Rare), spinning base ring (Epic), gold aura column + orbiting orbs + light
--    (Legendary), crimson flame + rune circle + crystal ring (Mythic), holy light pillar + halo + feathers
--    (Divine), starfield + nebula (Celestial), galaxy disc + planets + space dust (Cosmic), rainbow
--    everything + glitch flicker + reality cracks (Infinite). Structures get a scaled-down set.
--    ItemModels' static tier decor (TierFx sparkles, TierLight, TierCrystal, Halo) is hidden locally on
--    placed items while the live VFX is shown; a mutated item gets a spinning rim in its mutation colour
--    on top (its MutationFx particles stay).
--  * Barrel glint: a star flashes on the muzzle of Legendary+ turrets now and then.
--  * Place flash: expanding ring, particle burst and light (+ a light beam for Legendary+) when a new
--    item is placed nearby, scaled by tier.
--  * Gate surge: enemy gate portals flare and swirl when a wave starts (red on boss waves).
-- Player attribute LowFx = true: no particles, beams or lights (rings stay).
-- All VFX parts live in workspace.ClientFx.TierVfx; animation is one shared Heartbeat loop.

local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local Fx = require(RS.Shared.Data.Fx)
local Rarities = require(RS.Shared.Data.Rarities)
local Mutations = require(RS.Shared.Data.Mutations)
local ItemCatalog = require(RS.Shared.Util.ItemCatalog)
local PlaceAssembly = require(script.Parent.PlaceAssemblyController)

local CFG = Fx.TierVfx
local TEX = CFG.Textures
local V3, CF, ANG = Vector3.new, CFrame.new, CFrame.Angles
local TAU = math.pi * 2
local WHITE = Color3.new(1, 1, 1)
local NEON = Enum.Material.Neon
local CYL = Enum.PartType.Cylinder
local BALL = Enum.PartType.Ball
local rng = Random.new()

local player = Players.LocalPlayer
local TierVfxController = {}

local states = {} -- [model] = state
local placedFolder
local root

local function getRoot()
	if root and root.Parent then return root end
	local cfx = workspace:FindFirstChild("ClientFx")
	if not cfx then
		cfx = Instance.new("Folder")
		cfx.Name = "ClientFx"
		cfx.Parent = workspace
	end
	root = cfx:FindFirstChild("TierVfx")
	if not root then
		root = Instance.new("Folder")
		root.Name = "TierVfx"
		root.Parent = cfx
	end
	return root
end

local function lowFx()
	return player ~= nil and player:GetAttribute("LowFx") == true
end

------------------------------------------------------------------ helpers

local function colorsOf(spec, tierColor)
	if spec.Colors then return spec.Colors[1], spec.Colors[2] or spec.Colors[1] end
	local c = spec.Color or tierColor
	return c, c
end

local function seq(a, b)
	if a == b then return ColorSequence.new(a) end
	return ColorSequence.new(a, b)
end

local function vpart(st, size, color, shape, transp)
	local p = Instance.new("Part")
	p.Name = "Vfx"
	if shape then p.Shape = shape end
	p.Size = size
	p.Color = color
	p.Material = NEON
	p.Transparency = transp or 0
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.CastShadow = false
	p.Massless = true
	p.Parent = st.Folder
	return p
end

-- register an animated part: cf = base * spin(t) * bob(t) * rel * selfSpin(t)
local function anim(st, p, rel, o)
	o = o or {}
	table.insert(st.Parts, {
		Part = p, Rel = rel, Spin = o.Spin or 0, Phase = o.Phase or 0, Bob = o.Bob or 0,
		BobSpeed = o.BobSpeed or 2, SelfSpin = o.SelfSpin or 0, Hue = o.Hue,
	})
	if o.Hue and st.Rainbow then table.insert(st.RainbowParts, { Part = p, Hue = o.Hue }) end
	return p
end

local function emitter(st, parent, props)
	local pe = Instance.new("ParticleEmitter")
	pe.LightEmission = 1
	pe.LightInfluence = 0
	pe.Texture = TEX.Sparkle
	for k, v in pairs(props) do pe[k] = v end
	pe.Parent = parent
	table.insert(st.Emitters, pe)
	return pe
end

local function rainbowSeq()
	local kp = {}
	for i = 0, 5 do kp[#kp + 1] = ColorSequenceKeypoint.new(i / 5, Color3.fromHSV(i / 6, 0.75, 1)) end
	return ColorSequence.new(kp)
end

-- a horizontal ring of `n` neon segments at height y
local function ring(st, n, radius, y, width, colA, colB, spin, o)
	o = o or {}
	local segLen = TAU * radius / n * (o.Fill or 0.62)
	for i = 1, n do
		local a = (i / n) * TAU
		local col = colA:Lerp(colB, (i % 2 == 0) and 1 or 0)
		local p = vpart(st, V3(segLen, o.Thick or 0.08, width), col, nil, o.Transp)
		anim(st, p, CF(math.cos(a) * radius, y, math.sin(a) * radius) * ANG(0, -a + math.pi / 2, 0),
			{ Spin = spin, Bob = o.Bob, Phase = 0, Hue = i / n })
	end
end

------------------------------------------------------------------ features

local F = {}

F.Rim = function(st, s, S, tc)
	local c = colorsOf(s, tc)
	local d = s.Radius * 2 * st.RingScale
	local p = vpart(st, V3(0.08, d, d), c, CYL, s.Transparency)
	anim(st, p, CF(0, s.Y or 0.05, 0) * ANG(0, 0, math.pi / 2), { Hue = 0 })
end

F.Motes = function(st, s, S, tc)
	local a, b = colorsOf(s, tc)
	emitter(st, st.Anchor, {
		Rate = s.Rate * st.RateMult, Lifetime = NumberRange.new(s.Life[1], s.Life[2]),
		Speed = NumberRange.new(0.2, 0.8), SpreadAngle = Vector2.new(25, 25),
		Acceleration = V3(0, s.Rise, 0), Drag = 0.5,
		Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(0.3, s.Size * S ^ 0.5), NumberSequenceKeypoint.new(1, 0) }),
		Color = st.Rainbow and rainbowSeq() or seq(a, b),
		Rotation = NumberRange.new(0, 360), RotSpeed = NumberRange.new(-90, 90),
	})
end

F.BaseRing = function(st, s, S, tc)
	local a, b = colorsOf(s, tc)
	ring(st, s.Segments, s.Radius * st.RingScale, s.Y or 0.12, s.Width, a, b, s.Spin, { Thick = s.Thick })
end

F.Aura = function(st, s, S, tc)
	local a, b = colorsOf(s, tc)
	emitter(st, st.Anchor, {
		Texture = TEX.Smoke, Rate = s.Rate * st.RateMult, Lifetime = NumberRange.new(1.2, 1.8),
		Speed = NumberRange.new(s.Height * st.HS / 1.6 * 0.6, s.Height * st.HS / 1.6), SpreadAngle = Vector2.new(6, 6),
		EmissionDirection = Enum.NormalId.Top, LightEmission = 0.9,
		Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.6 * S), NumberSequenceKeypoint.new(1, s.Size * 1.6 * S) }),
		Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.2, 0.55), NumberSequenceKeypoint.new(1, 1) }),
		Color = st.Rainbow and rainbowSeq() or seq(a, b),
	})
end

local function beam(st, height, w0, w1, color, transp, colB)
	local a0 = Instance.new("Attachment")
	a0.Position = V3(0, -0.1, 0)
	a0.Parent = st.Anchor
	local a1 = Instance.new("Attachment")
	a1.Position = V3(0, height, 0)
	a1.Parent = st.Anchor
	local b = Instance.new("Beam")
	b.Attachment0, b.Attachment1 = a0, a1
	b.FaceCamera = true
	b.Segments = 1
	b.Width0, b.Width1 = w0, w1
	b.LightEmission = 1
	b.LightInfluence = 0
	b.Brightness = 2
	b.Color = st.Rainbow and rainbowSeq() or seq(color, colB or color)
	b.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, transp), NumberSequenceKeypoint.new(0.6, transp + (1 - transp) * 0.5), NumberSequenceKeypoint.new(1, 1),
	})
	b.Parent = st.Anchor
	table.insert(st.Beams, b)
	return b
end

F.Column = function(st, s, S, tc)
	local c = colorsOf(s, tc)
	beam(st, s.Height * st.HS, s.Width * S, s.Width * 0.7 * S, c, s.Transparency)
end

F.Pillar = function(st, s, S, tc)
	local a, b = colorsOf(s, tc)
	beam(st, s.Height * st.HS, s.Width * S, s.Width * 0.35 * S, a, s.Transparency, b)
	beam(st, s.Height * st.HS * 0.8, s.Width * 0.35 * S, 0.1, WHITE, math.max(s.Transparency - 0.2, 0))
end

F.Orbs = function(st, s, S, tc)
	local a, b = colorsOf(s, tc)
	for i = 1, s.Count do
		local ph = (i / s.Count) * TAU
		local p = vpart(st, V3(s.Size, s.Size, s.Size), a:Lerp(b, (i - 1) / math.max(s.Count - 1, 1)), BALL)
		anim(st, p, CF(s.Radius * S, s.Height * st.HS, 0), { Spin = s.Spin, Phase = ph, Bob = s.Bob, BobSpeed = 2.2, Hue = i / s.Count })
	end
end

F.Light = function(st, s, S, tc)
	local l = Instance.new("PointLight")
	l.Color = s.Color or tc
	l.Range = s.Range * math.min(S, 1.5)
	l.Brightness = s.Brightness
	l.Shadows = false
	l.Enabled = false
	local at = Instance.new("Attachment")
	at.Position = V3(0, 3, 0)
	at.Parent = st.Anchor
	l.Parent = at
	st.Light = l
end

F.Flame = function(st, s, S, tc)
	local a, b = colorsOf(s, tc)
	emitter(st, st.Anchor, {
		Texture = TEX.Fire, Rate = s.Rate * st.RateMult, Lifetime = NumberRange.new(s.Life[1], s.Life[2]),
		Speed = NumberRange.new(1.5, 3.5), SpreadAngle = Vector2.new(10, 10), EmissionDirection = Enum.NormalId.Top,
		Acceleration = V3(0, 2, 0), LightEmission = 1,
		Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, s.Size * S ^ 0.5), NumberSequenceKeypoint.new(1, 0) }),
		Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.4), NumberSequenceKeypoint.new(1, 1) }),
		Color = st.Rainbow and rainbowSeq() or seq(a, b),
		Rotation = NumberRange.new(-20, 20),
	})
end

F.Rune = function(st, s, S, tc)
	local a, b = colorsOf(s, tc)
	ring(st, s.Segments, s.Radius * st.RingScale, s.Y or 0.1, s.Width, a, b, s.Spin, { Fill = 0.5, Thick = s.Thick })
	-- inner counter-rotating diamonds
	local r2 = s.Inner * st.RingScale
	for i = 1, s.InnerCount do
		local ang = (i / s.InnerCount) * TAU
		local p = vpart(st, V3(0.5, 0.06, 0.5), b:Lerp(a, (i % 2)), nil)
		anim(st, p, CF(math.cos(ang) * r2, s.Y or 0.1, math.sin(ang) * r2) * ANG(0, -ang + math.pi / 4, 0), { Spin = -s.Spin * 1.6, Hue = i / s.InnerCount })
	end
end

F.CrystalRing = function(st, s, S, tc)
	local a, b = colorsOf(s, tc)
	for i = 1, s.Count do
		local ph = (i / s.Count) * TAU
		local p = vpart(st, V3(s.Size, s.Size * 2.2, s.Size), a:Lerp(b, (i % 2)), nil)
		anim(st, p, CF(s.Radius * S, s.Height * st.HS + (i % 2) * 0.3, 0) * ANG(0, math.pi / 4, 0),
			{ Spin = s.Spin, Phase = ph, Bob = s.Bob, BobSpeed = 1.7, SelfSpin = 2, Hue = i / s.Count })
	end
end

F.Halo = function(st, s, S, tc)
	local a, b = colorsOf(s, tc)
	ring(st, s.Segments, s.Radius * st.HS, s.Height * st.HS, s.Width, a, b, s.Spin, { Fill = 0.85, Bob = s.Bob, Thick = 0.12 })
end

F.Feathers = function(st, s, S, tc)
	local c = colorsOf(s, tc)
	local at = Instance.new("Attachment")
	at.Position = V3(0, 6.5, 0)
	at.Parent = st.Anchor
	emitter(st, at, {
		Rate = s.Rate * st.RateMult, Lifetime = NumberRange.new(2.5, 3.5), Speed = NumberRange.new(0.3, 1),
		SpreadAngle = Vector2.new(180, 180), Acceleration = V3(0, -0.9, 0), Drag = 1.2,
		Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(0.2, s.Size), NumberSequenceKeypoint.new(1, 0) }),
		Color = ColorSequence.new(c), Rotation = NumberRange.new(0, 360), RotSpeed = NumberRange.new(-60, 60),
	})
end

F.Stars = function(st, s, S, tc)
	local a, b = colorsOf(s, tc)
	local at = Instance.new("Attachment")
	at.Position = V3(0, 3, 0)
	at.Parent = st.Anchor
	local pe = emitter(st, at, {
		Rate = s.Rate * st.RateMult, Lifetime = NumberRange.new(0.8, 1.6), Speed = NumberRange.new(s.Radius * 0.6 * S, s.Radius * S),
		SpreadAngle = Vector2.new(180, 180), Drag = 6,
		Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(0.15, s.Size), NumberSequenceKeypoint.new(0.5, s.Size * 0.4),
			NumberSequenceKeypoint.new(0.7, s.Size), NumberSequenceKeypoint.new(1, 0) }),
		Color = st.Rainbow and rainbowSeq() or seq(a, b),
	})
	return pe
end

F.Nebula = function(st, s, S, tc)
	local a, b = colorsOf(s, tc)
	emitter(st, st.Anchor, {
		Texture = TEX.Smoke, Rate = s.Rate * st.RateMult, Lifetime = NumberRange.new(2.5, 3.5),
		Speed = NumberRange.new(0.3, 0.8), SpreadAngle = Vector2.new(180, 30), Acceleration = V3(0, 0.6, 0),
		LightEmission = 0.8, RotSpeed = NumberRange.new(-20, 20), Rotation = NumberRange.new(0, 360),
		Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, s.Size * 0.5 * S), NumberSequenceKeypoint.new(1, s.Size * S) }),
		Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.4, 0.7), NumberSequenceKeypoint.new(1, 1) }),
		Color = seq(a, b),
	})
end

F.GalaxyDisc = function(st, s, S, tc)
	local a, b = colorsOf(s, tc)
	local R = s.Radius * S
	local disc = vpart(st, V3(0.06, R * 2, R * 2), s.Disc or tc, CYL, s.DiscTransparency)
	anim(st, disc, CF(0, s.Y or 0.06, 0) * ANG(0, 0, math.pi / 2), { Hue = 0 })
	for arm = 1, s.Arms do
		for k = 1, s.Dots do
			local f = k / s.Dots
			local ang = (arm / s.Arms) * TAU + f * 2.4
			local r = R * (0.15 + 0.82 * f)
			local sz = s.Size * (1.25 - f * 0.6)
			local p = vpart(st, V3(sz, 0.08, sz), a:Lerp(b, f), nil)
			anim(st, p, CF(math.cos(ang) * r, (s.Y or 0.06) + 0.06, math.sin(ang) * r) * ANG(0, ang, 0), { Spin = s.Spin, Hue = f })
		end
	end
end

F.Planets = function(st, list, S, tc)
	for i, s in ipairs(list) do
		local p = vpart(st, V3(s.Size, s.Size, s.Size), s.Color or tc, BALL)
		anim(st, p, CF(s.Radius * S, s.Height * st.HS, 0), { Spin = s.Spin, Phase = i * 2.1, Bob = 0.15, BobSpeed = 1.5, Hue = i / #list })
	end
end

F.Dust = function(st, s, S, tc)
	local a, b = colorsOf(s, tc)
	local at = Instance.new("Attachment")
	at.Position = V3(0, 2.5, 0)
	at.Parent = st.Anchor
	emitter(st, at, {
		Rate = s.Rate * st.RateMult, Lifetime = NumberRange.new(1.5, 2.5), Speed = NumberRange.new(s.Radius * 0.4, s.Radius * 0.8),
		SpreadAngle = Vector2.new(180, 20), Drag = 2, RotSpeed = NumberRange.new(-120, 120),
		Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(0.3, s.Size), NumberSequenceKeypoint.new(1, 0) }),
		Color = seq(a, b), LightEmission = 0.7,
	})
end

F.CrackRing = function(st, s, S, tc)
	local R = s.Radius * S
	local dark = vpart(st, V3(0.05, R * 2.1, R * 2.1), Color3.fromRGB(12, 6, 24), CYL, 0.25)
	dark.Material = Enum.Material.SmoothPlastic
	anim(st, dark, CF(0, s.Y or 0.04, 0) * ANG(0, 0, math.pi / 2))
	for i = 1, s.Cracks do
		local ang = (i / s.Cracks) * TAU + rng:NextNumber(-0.2, 0.2)
		local len = rng:NextNumber(s.Length[1], s.Length[2])
		local r = R * rng:NextNumber(0.55, 0.95)
		local p = vpart(st, V3(len, 0.07, s.Width), WHITE, nil)
		anim(st, p, CF(math.cos(ang) * r, (s.Y or 0.04) + 0.05, math.sin(ang) * r) * ANG(0, -ang + rng:NextNumber(-0.6, 0.6), 0), { Hue = i / s.Cracks })
	end
end

local ORDER = { "Rim", "CrackRing", "GalaxyDisc", "BaseRing", "Rune", "Motes", "Aura", "Flame", "Column", "Pillar",
	"Orbs", "CrystalRing", "Halo", "Planets", "Feathers", "Stars", "Nebula", "Dust", "Light" }

------------------------------------------------------------------ build / drop

local function setBaked(model, hide, list)
	for _, d in ipairs(model:GetDescendants()) do
		if list[d.Name] then
			if d:IsA("ParticleEmitter") or d:IsA("Light") then
				if hide then
					if d:GetAttribute("VfxWas") == nil then d:SetAttribute("VfxWas", d.Enabled) end
					d.Enabled = false
				elseif d:GetAttribute("VfxWas") ~= nil then
					d.Enabled = d:GetAttribute("VfxWas")
					d:SetAttribute("VfxWas", nil)
				end
			elseif d:IsA("BasePart") then
				d.LocalTransparencyModifier = hide and 1 or 0
			end
		end
	end
end

local function tierInfo(model)
	local item = ItemCatalog.Get(model:GetAttribute("ItemId") or "")
	if not item then return nil end
	local r = Rarities.ById[item.Rarity]
	return item, (r and r.Order) or 1, (r and r.Color) or WHITE
end

local function drop(st)
	if st.Folder then st.Folder:Destroy() end
	st.Folder, st.Built = nil, false
	table.clear(st.Parts)
	table.clear(st.RainbowParts)
	table.clear(st.Emitters)
	table.clear(st.Beams)
	st.Light = nil
	if st.Model.Parent then setBaked(st.Model, false, st.HideList) end
end

local function build(st)
	local model, hb = st.Model, st.Hitbox
	local recipe = CFG.Tiers[st.Order] or {}
	local mut = Mutations.ById[model:GetAttribute("Mutation") or ""]
	if next(recipe) == nil and not mut then
		st.Built = true
		return
	end
	local folder = Instance.new("Model")
	folder.Name = model.Name
	st.Folder = folder
	st.Rainbow = recipe.Rainbow ~= nil
	local isTurret = st.IsTurret
	local S
	if isTurret then
		S = math.max(1, hb.Size.X / 4) -- rarer turrets are bigger (Data.TurretDesigns.Scale)
	else
		S = math.clamp(math.max(hb.Size.X, hb.Size.Z) / 4, 1, CFG.StructureScaleMax)
	end
	st.Scale = S
	st.HS = isTurret and S or 1 -- heights above a turret's base grow with it
	-- ground rings hug a structure's outline (and grow with a turret); walls/barricades get none
	st.RingScale = isTurret and S or math.max(1, (math.max(hb.Size.X, hb.Size.Z) / 2 + 0.8) / 2.6)
	local noRings = not isTurret and CFG.StructureNoRings[st.Model:GetAttribute("Kind") or ""]
	st.RateMult = isTurret and 1 or CFG.StructureRate
	-- emitters/beams/light hang off the Anchor: at the base of a turret, on top of a structure
	local anchorSize = isTurret and V3(2.4 * S, 0.3, 2.4 * S) or V3(math.max(hb.Size.X * 0.8, 1), 0.3, math.max(hb.Size.Z * 0.8, 1))
	local anchor = vpart(st, anchorSize, WHITE, nil, 1)
	anchor.Name = "Anchor"
	st.Anchor = anchor
	anim(st, anchor, CF(0, isTurret and 0.2 or hb.Size.Y + 0.2, 0))
	for _, key in ipairs(ORDER) do
		local spec = recipe[key]
		if spec and not (not isTurret and CFG.StructureSkip[key]) and not (noRings and CFG.RingFeatures[key]) then
			F[key](st, spec, S, st.TierColor)
		end
	end
	if mut and not noRings then
		local m = CFG.Mutation
		local c = mut.Color or WHITE
		ring(st, m.Segments, m.Radius * st.RingScale, m.Y or 0.16, m.Width, c, c:Lerp(WHITE, 0.4), m.Spin, { Transp = m.Transparency, Fill = 0.55 })
		if mut.Id == "Rainbow" then
			for i = #st.Parts - m.Segments + 1, #st.Parts do
				table.insert(st.RainbowParts, { Part = st.Parts[i].Part, Hue = i / m.Segments })
			end
		end
	end
	if recipe.Glitch then
		st.Glitch = recipe.Glitch
		st.NextGlitch = os.clock() + rng:NextNumber(recipe.Glitch.Every[1], recipe.Glitch.Every[2])
	end
	if isTurret and st.Order >= CFG.Glint.MinTier then
		local head = model:FindFirstChild("Head")
		local yaw = head and head.PrimaryPart
		st.Muzzle = yaw and yaw:FindFirstChild("Muzzle")
		st.NextGlint = os.clock() + rng:NextNumber(CFG.Glint.Every[1], CFG.Glint.Every[2])
	end
	if lowFx() then
		for _, e in ipairs(st.Emitters) do e.Enabled = false end
		for _, b in ipairs(st.Beams) do b.Enabled = false end
	end
	setBaked(model, true, st.HideList)
	folder.Parent = getRoot()
	st.Built = true
end

local function track(model)
	if states[model] or not model:IsA("Model") then return end
	local cat = model:GetAttribute("Category")
	if cat ~= "Turret" and cat ~= "Structure" then return end
	if model:GetAttribute("Act") then return end -- a new turret shows its rarity by itself (TurretKit:Trim): no crystals, no halo
	local hb = model.PrimaryPart
	if not hb then return end
	local item, order, color = tierInfo(model)
	if not item then return end
	local st = {
		Model = model, Hitbox = hb, Order = order, TierColor = color, IsTurret = cat == "Turret",
		HideList = cat == "Turret" and CFG.HideBakedTurret or CFG.HideBakedStructure,
		Parts = {}, RainbowParts = {}, Emitters = {}, Beams = {}, Acc = 0, Built = false,
	}
	states[model] = st
	-- a fortress room built again (cut down under a stacked piece, or grown back): its baked decor hides too
	if model:GetAttribute("Fortress") then
		st.CellConn = model.ChildAdded:Connect(function(ch)
			if st.Built and st.Folder and ch:IsA("Folder") and string.match(ch.Name, "^Cell_%d+$") then setBaked(ch, true, st.HideList) end
		end)
	end
end

local function untrack(model)
	local st = states[model]
	if st then
		if st.CellConn then st.CellConn:Disconnect() end
		drop(st)
		states[model] = nil
	end
end

------------------------------------------------------------------ glint (shared emitter)

local glintPart, glintEmitter
local function glint(pos, color)
	if not glintPart or not glintPart.Parent then
		glintPart = Instance.new("Part")
		glintPart.Name = "Glint"
		glintPart.Size = V3(0.2, 0.2, 0.2)
		glintPart.Transparency = 1
		glintPart.Anchored, glintPart.CanCollide, glintPart.CanQuery, glintPart.CanTouch = true, false, false, false
		local g = CFG.Glint
		glintEmitter = Instance.new("ParticleEmitter")
		glintEmitter.Texture = TEX.Sparkle
		glintEmitter.Rate = 0
		glintEmitter.Speed = NumberRange.new(0)
		glintEmitter.Lifetime = NumberRange.new(g.Life)
		glintEmitter.LightEmission = 1
		glintEmitter.LightInfluence = 0
		glintEmitter.ZOffset = 1
		glintEmitter.Rotation = NumberRange.new(0, 90)
		glintEmitter.RotSpeed = NumberRange.new(180)
		glintEmitter.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(0.35, g.Size), NumberSequenceKeypoint.new(1, 0) })
		glintEmitter.Parent = glintPart
		glintPart.Parent = getRoot()
	end
	glintPart.CFrame = CF(pos)
	glintEmitter.Color = ColorSequence.new(WHITE, color)
	glintEmitter:Emit(1)
end

------------------------------------------------------------------ place flash

local function lerpRange(r, f) return r[1] + (r[2] - r[1]) * f end

local function placeFlash(model)
	local st = states[model]
	if not st then return end
	local cam = workspace.CurrentCamera
	local hb = st.Hitbox
	if not cam or (hb.Position - cam.CFrame.Position).Magnitude > CFG.Radius then return end
	local P = CFG.PlaceFlash
	local f = (st.Order - 1) / 9
	local color = st.Order >= 10 and Color3.fromHSV(rng:NextNumber(), 0.6, 1) or st.TierColor
	local base = hb.CFrame * CF(0, -hb.Size.Y / 2 + 0.1, 0)
	local fold = getRoot()
	local low = lowFx()

	local ringPart = Instance.new("Part")
	ringPart.Name = "PlaceRing"
	ringPart.Shape = CYL
	ringPart.Material = NEON
	ringPart.Color = color
	ringPart.Anchored, ringPart.CanCollide, ringPart.CanQuery, ringPart.CanTouch, ringPart.CastShadow = true, false, false, false, false
	ringPart.Size = V3(0.1, 1, 1)
	ringPart.Transparency = 0.15
	ringPart.CFrame = base * ANG(0, 0, math.pi / 2)
	ringPart.Parent = fold
	local R = lerpRange(P.Ring, f) * 2
	TweenService:Create(ringPart, TweenInfo.new(P.Time, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
		{ Size = V3(0.1, R, R), Transparency = 1 }):Play()
	task.delay(P.Time + 0.1, function() ringPart:Destroy() end)

	if low then return end
	local holder = Instance.new("Part")
	holder.Name = "PlaceBurst"
	holder.Size = V3(hb.Size.X, 0.3, hb.Size.Z)
	holder.Transparency = 1
	holder.Anchored, holder.CanCollide, holder.CanQuery, holder.CanTouch = true, false, false, false
	holder.CFrame = base
	local pe = Instance.new("ParticleEmitter")
	pe.Texture = TEX.Sparkle
	pe.Rate = 0
	pe.Speed = NumberRange.new(4, 10 + 8 * f)
	pe.SpreadAngle = Vector2.new(35, 35)
	pe.EmissionDirection = Enum.NormalId.Top
	pe.Acceleration = V3(0, -6, 0)
	pe.Drag = 2
	pe.Lifetime = NumberRange.new(0.6, 1.2)
	pe.LightEmission = 1
	pe.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.5), NumberSequenceKeypoint.new(1, 0) })
	pe.Color = st.Order >= 10 and rainbowSeq() or ColorSequence.new(WHITE, color)
	pe.Parent = holder
	local light = Instance.new("PointLight")
	light.Color = color
	light.Range = lerpRange(P.LightRange, f)
	light.Brightness = lerpRange(P.LightBrightness, f)
	light.Shadows = false
	light.Parent = holder
	holder.Parent = fold
	pe:Emit(math.floor(lerpRange(P.Burst, f)))
	TweenService:Create(light, TweenInfo.new(P.Time), { Brightness = 0 }):Play()
	if st.Order >= P.BeamMinTier then
		local a0 = Instance.new("Attachment")
		a0.Parent = holder
		local a1 = Instance.new("Attachment")
		a1.Position = V3(0, P.BeamHeight, 0)
		a1.Parent = holder
		local b = Instance.new("Beam")
		b.Attachment0, b.Attachment1 = a0, a1
		b.FaceCamera = true
		b.Width0, b.Width1 = P.BeamWidth, P.BeamWidth * 0.2
		b.LightEmission, b.LightInfluence, b.Brightness = 1, 0, 3
		b.Color = ColorSequence.new(WHITE, color)
		b.Parent = holder
		local t0 = os.clock()
		local conn
		conn = RunService.Heartbeat:Connect(function()
			local k = (os.clock() - t0) / P.BeamTime
			if k >= 1 or not b.Parent then
				conn:Disconnect()
				return
			end
			b.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, k), NumberSequenceKeypoint.new(1, 1) })
			b.Width0 = P.BeamWidth * (1 - k * 0.7)
		end)
	end
	task.delay(math.max(P.Time, P.BeamTime) + 1.3, function() holder:Destroy() end)
end

------------------------------------------------------------------ gate surge

local function gateSurge(isBoss)
	local map = workspace:FindFirstChild("Map")
	local gates = map and map:FindFirstChild("Gates")
	if not gates then return end
	local G = CFG.GateSurge
	local low = lowFx()
	for _, gate in ipairs(gates:GetChildren()) do
		local portal = gate:FindFirstChild("Portal", true)
		if portal and portal:IsA("BasePart") and not gate:GetAttribute("Closed") then -- (dark: a side that isn't open yet)
			local color = isBoss and G.BossColor or portal.Color
			local em = portal:FindFirstChildOfClass("ParticleEmitter")
			local light = portal:FindFirstChildOfClass("PointLight")
			if em and not low then
				local base = em:GetAttribute("SurgeBase") or em.Rate
				em:SetAttribute("SurgeBase", base)
				em.Rate = base * G.RateMult
				task.delay(G.Seconds, function() em.Rate = base end)
			end
			if light then
				local base = light:GetAttribute("SurgeBase") or light.Brightness
				light:SetAttribute("SurgeBase", base)
				light.Brightness = base * G.LightMult
				TweenService:Create(light, TweenInfo.new(G.Seconds, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { Brightness = base }):Play()
				task.delay(G.Seconds + 0.2, function() light.Brightness = base end)
			end
			-- swirling rings in the portal plane (local XY), expanding and fading
			local segs = {}
			local maxR = math.min(portal.Size.X, portal.Size.Y) / 2
			for r = 1, G.Rings do
				for i = 1, G.Segments do
					local p = Instance.new("Part")
					p.Name = "GateSwirl"
					p.Material = NEON
					p.Color = color:Lerp(WHITE, r == 1 and 0.35 or 0)
					p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = true, false, false, false, false
					p.Size = V3(1.6, 0.25, 0.25)
					p.Parent = getRoot()
					table.insert(segs, { Part = p, Ring = r, A = (i / G.Segments) * TAU })
				end
			end
			local t0 = os.clock()
			local cf0 = portal.CFrame
			local conn
			conn = RunService.Heartbeat:Connect(function()
				local k = (os.clock() - t0) / G.Seconds
				if k >= 1 then
					conn:Disconnect()
					for _, s in ipairs(segs) do s.Part:Destroy() end
					return
				end
				local parts, cfs = {}, {}
				for _, s in ipairs(segs) do
					local dir = s.Ring % 2 == 0 and -1 or 1
					local r = math.min(lerpRange(G.Radius, (k + (s.Ring - 1) * 0.25) % 1), maxR)
					local a = s.A + dir * G.Spin * (os.clock() - t0)
					parts[#parts + 1] = s.Part
					cfs[#cfs + 1] = cf0 * CF(0, 0, -0.4 * dir) * ANG(0, 0, a) * CF(0, r, 0)
					s.Part.Transparency = 0.1 + 0.9 * k
				end
				workspace:BulkMoveTo(parts, cfs, Enum.BulkMoveMode.FireCFrameChanged)
			end)
		end
	end
end

------------------------------------------------------------------ main loop

local bulkParts, bulkCFs = {}, {}

local function step(st, now)
	local hb = st.Hitbox
	local base = hb.CFrame * CF(0, -hb.Size.Y / 2, 0)
	if st.Glitch then
		local g = st.Glitch
		if now >= st.NextGlitch then
			st.GlitchUntil = now + g.Duration
			st.NextGlitch = now + rng:NextNumber(g.Every[1], g.Every[2])
		end
		if st.GlitchUntil and now < st.GlitchUntil then
			base = base * CF(rng:NextNumber(-g.Jitter, g.Jitter), rng:NextNumber(-g.Jitter, g.Jitter) * 0.5, rng:NextNumber(-g.Jitter, g.Jitter))
			if st.Folder and not st.Glitching then
				st.Glitching = true
				for _, a in ipairs(st.Parts) do a.Part.LocalTransparencyModifier = rng:NextNumber() < 0.5 and 1 or 0 end
				if st.Light then st.Light.Brightness = 0 end
			end
		elseif st.Glitching then
			st.Glitching = false
			for _, a in ipairs(st.Parts) do a.Part.LocalTransparencyModifier = 0 end
		end
	end
	for _, a in ipairs(st.Parts) do
		local cf = base
		if a.Spin ~= 0 or a.Phase ~= 0 then cf = cf * ANG(0, a.Spin * now + a.Phase, 0) end
		if a.Bob ~= 0 then cf = cf * CF(0, a.Bob * math.sin(now * a.BobSpeed + a.Phase), 0) end
		cf = cf * a.Rel
		if a.SelfSpin ~= 0 then cf = cf * ANG(0, a.SelfSpin * now, 0) end
		bulkParts[#bulkParts + 1] = a.Part
		bulkCFs[#bulkCFs + 1] = cf
	end
	if st.Rainbow then
		local sp = (CFG.Tiers[st.Order].Rainbow or {}).Speed or 0.2
		for _, r in ipairs(st.RainbowParts) do
			r.Part.Color = Color3.fromHSV((now * sp + r.Hue) % 1, 0.7, 1)
		end
		if st.Light and not st.Glitching then
			st.Light.Color = Color3.fromHSV((now * sp) % 1, 0.5, 1)
			st.Light.Brightness = (CFG.Tiers[st.Order].Light or {}).Brightness or 2
		end
	elseif #st.RainbowParts > 0 then
		for _, r in ipairs(st.RainbowParts) do
			r.Part.Color = Color3.fromHSV((now * 0.25 + r.Hue) % 1, 0.7, 1)
		end
	end
	if st.Muzzle and st.NextGlint and now >= st.NextGlint then
		st.NextGlint = now + rng:NextNumber(CFG.Glint.Every[1], CFG.Glint.Every[2])
		if st.Muzzle.Parent and not lowFx() then
			glint(st.Muzzle.WorldPosition, st.TierColor)
		end
	end
end

local function refreshLights(camPos)
	local list = {}
	for _, st in pairs(states) do
		if st.Light then
			table.insert(list, { st, (st.Hitbox.Position - camPos).Magnitude })
		end
	end
	table.sort(list, function(a, b) return a[2] < b[2] end)
	local low = lowFx()
	for i, e in ipairs(list) do
		e[1].Light.Enabled = not low and i <= CFG.MaxLights
	end
end

local function rebuildAll()
	for _, st in pairs(states) do
		if st.Built then drop(st) end
	end
end

function TierVfxController:Start()
	if not CFG or not CFG.Enabled then return end
	task.spawn(function()
		placedFolder = workspace:WaitForChild("Placed", math.huge)
		local seen = {}
		local ready = false
		for _, m in ipairs(placedFolder:GetChildren()) do
			seen[m:GetAttribute("PlacedId") or m] = true
			track(m)
		end
		task.delay(1.5, function() ready = true end)
		placedFolder.ChildAdded:Connect(function(m)
			task.defer(function()
				if not m.Parent then return end
				track(m)
				local id = m:GetAttribute("PlacedId") or m
				if ready and not seen[id] then
					seen[id] = true
					-- the flash fires when the assembly animation locks in (PlaceAssemblyController)
					local d = PlaceAssembly.LockDelay(m)
					if d > 0 then task.delay(d, placeFlash, m) else placeFlash(m) end
				end
				seen[id] = true
			end)
		end)
		placedFolder.ChildRemoved:Connect(untrack)
		while true do
			task.wait(2)
			for m in pairs(states) do
				if m.Parent ~= placedFolder then untrack(m) end
			end
			for _, m in ipairs(placedFolder:GetChildren()) do track(m) end
		end
	end)

	if player then player:GetAttributeChangedSignal("LowFx"):Connect(rebuildAll) end

	local remotes = RS:WaitForChild("Remotes")
	local announce = remotes:WaitForChild("Announce", 30)
	if announce then
		announce.OnClientEvent:Connect(function(kind, data)
			if kind == "WaveStart" then
				gateSurge(type(data) == "table" and data.IsBoss == true)
			end
		end)
	end

	local lightAcc = 1
	RunService.Heartbeat:Connect(function(dt)
		local cam = workspace.CurrentCamera
		if not cam or next(states) == nil then return end
		local camPos = cam.CFrame.Position
		local now = os.clock()
		-- the turret you man (D27): its VFX are put away on your screen only, so its light column, orbs and glint
		-- don't wash over a first-person view; they come back when you get off (others always see them)
		local manned = player and player:GetAttribute("Manning")
		table.clear(bulkParts)
		table.clear(bulkCFs)
		for m, st in pairs(states) do
			local hb = st.Hitbox
			if hb.Parent then
				local dist = (hb.Position - camPos).Magnitude
				local gunner = manned ~= nil and m:GetAttribute("PlacedId") == manned
				if not st.Built and dist <= CFG.Radius and not PlaceAssembly.Busy(m) then
					build(st)
					if gunner and st.Folder then st.Folder.Parent = nil end
				elseif st.Built and dist > CFG.DropRadius then
					drop(st)
				end
				if gunner ~= (st.Gunner == true) then
					st.Gunner = gunner or nil
					if st.Folder then st.Folder.Parent = (not gunner) and getRoot() or nil end
				end
				if st.Folder and not gunner and dist <= CFG.Radius then
					st.Acc += dt
					if dist <= CFG.Near or st.Acc >= 1 / CFG.FarHz then
						st.Acc = 0
						step(st, now)
					end
				end
			end
		end
		if #bulkParts > 0 then
			workspace:BulkMoveTo(bulkParts, bulkCFs, Enum.BulkMoveMode.FireCFrameChanged)
		end
		lightAcc += dt
		if lightAcc >= 0.5 then
			lightAcc = 0
			refreshLights(camPos)
		end
	end)
end

-- Preview helper (Edit-mode testing): builds the VFX for `model` once into `parent`, static pose.
function TierVfxController.PreviewStatic(model, parent)
	track(model)
	local st = states[model]
	if not st then return nil end
	build(st)
	if st.Folder then
		st.Folder.Parent = parent
		step(st, 0)
		workspace:BulkMoveTo(bulkParts, bulkCFs)
		table.clear(bulkParts)
		table.clear(bulkCFs)
		if st.Light then st.Light.Enabled = true end
	end
	return st.Folder
end

return TierVfxController
