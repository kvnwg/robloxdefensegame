-- EnemyModels: builds chunky, stylized low-poly enemy models from Enemies data (no assets needed).
-- Templates are built once per enemy Id, then cloned.
--
-- Contract (EnemyService, PolishFxController, EnemyAnimController rely on it):
--  * model.PrimaryPart = "Root": invisible, anchored, 2*Size cube. EnemyService places it RootHeight above
--    the ground and moves it with BulkMoveTo / PivotTo (front = -Z). Every other part is unanchored, massless,
--    CanCollide/CanTouch/CanQuery off and hangs off the Root through Motor6D joints + WeldConstraints.
--  * "Body": the main colored part (death puff reads Body.Color). It is the only part with CanQuery on, so
--    the mouse aim ray can land on enemies.
--  * Root.HealthBar (BillboardGui) > Back > Fill (EnemyService sizes Fill).
--  * Model attributes: EnemyId, IsBoss, Look, Rig ("Walk" / "Hop" / "Fly" / "Float" / "Slither"), Heavy,
--    Squash, Stride, Scale, RootHeight, Radius.
--  * Motor6D joints carry Anim (Body / Swing / Skitter / Nod / Flap / Sway / Orbit / Wiggle / Snap), Amp, Ph,
--    and optional Dir / Freq. The server never animates them; EnemyAnimController (client) animates their C0.
--  * enemy.Look (Data.Enemies) picks the archetype builder; unknown looks fall back by Flying / IsBoss.
-- Builders work in "ground space": base units (multiplied by Size), ground at y = 0, front = -Z.

local EnemyModels = {}
local templates = {}

local V = Vector3.new
local PI = math.pi
local WHITE = Color3.new(1, 1, 1)
local INK = Color3.fromRGB(30, 24, 40)
local GOLD = Color3.fromRGB(255, 200, 60)
local BONE = Color3.fromRGB(250, 240, 215)
local NEON = Enum.Material.Neon
local SIDES = { -1, 1 }

-- World accents (moss / snow caps / cracks) used by the reusable archetypes.
local ACCENT = {
	Grasslands = { Color3.fromRGB(120, 205, 85), false },
	Desert = { Color3.fromRGB(240, 215, 150), false },
	Snow = { Color3.fromRGB(245, 250, 255), false },
	Swamp = { Color3.fromRGB(130, 170, 70), false },
	Volcano = { Color3.fromRGB(255, 120, 30), true },
	OceanIslands = { Color3.fromRGB(255, 130, 150), false },
	HauntedForest = { Color3.fromRGB(150, 120, 230), true },
	SkyRealm = { Color3.fromRGB(255, 255, 255), false },
}

local function vivid(c)
	local h, s, v = c:ToHSV()
	return Color3.fromHSV(h, math.min(1, s * 1.2 + 0.06), math.min(1, v * 1.06 + 0.05))
end
local function shade(c, k)
	return c:Lerp(Color3.new(0, 0, 0), k)
end
local function tint(c, k)
	return c:Lerp(WHITE, k)
end
local function rot(rz, rx)
	-- tilt about Z (sideways) after spinning about X (used for half-buried diamond fins)
	return CFrame.Angles(0, 0, math.rad(rz or 0)) * CFrame.Angles(math.rad(rx or 0), 0, 0)
end

------------------------------------------------------------------ build context
local Ctx = {}
Ctx.__index = Ctx

function Ctx:cf(x, y, z, rx, ry, rz)
	local s = self.s
	return CFrame.new(x * s, y * s, z * s) * CFrame.Angles(math.rad(rx or 0), math.rad(ry or 0), math.rad(rz or 0))
end

-- Offset in an existing part's frame (base units).
function Ctx:rel(p, x, y, z, rx, ry, rz)
	local s = self.s
	return p.CFrame * CFrame.new(x * s, y * s, z * s) * CFrame.Angles(math.rad(rx or 0), math.rad(ry or 0), math.rad(rz or 0))
end

-- shape: "Block", "Ball", "Egg" (ellipsoid via a sphere SpecialMesh), "Cylinder" (axis X), "Wedge".
-- opt: to (weld target, default Body), free (no weld), mat, tr, refl.
function Ctx:part(name, shape, size, cf, color, opt)
	opt = opt or {}
	local p
	if shape == "Wedge" then
		p = Instance.new("WedgePart")
	else
		p = Instance.new("Part")
		if shape == "Ball" then
			p.Shape = Enum.PartType.Ball
		elseif shape == "Cylinder" then
			p.Shape = Enum.PartType.Cylinder
		end
	end
	p.Name = name
	p.Size = size * self.s
	p.CFrame = cf
	p.Color = color
	p.Material = opt.mat or Enum.Material.SmoothPlastic
	p.Transparency = opt.tr or 0
	p.Reflectance = opt.refl or 0
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.Anchored = false
	p.CanCollide = false
	p.CanTouch = false
	p.CanQuery = false
	p.Massless = true
	p.CastShadow = false
	if shape == "Egg" then
		local m = Instance.new("SpecialMesh")
		m.MeshType = Enum.MeshType.Sphere
		m.Parent = p
	end
	p.Parent = self.model
	self.count += 1
	if not opt.free then
		local to = opt.to or self.body
		if to then
			local w = Instance.new("WeldConstraint")
			w.Part0 = to
			w.Part1 = p
			w.Parent = p
		end
	end
	return p
end

-- Animated joint; pivot is an unrotated CFrame (so animation axes are the model's axes).
function Ctx:motor(parent, child, pivot, anim, amp, ph, extra)
	local m = Instance.new("Motor6D")
	m.Name = child.Name .. "Joint"
	m.Part0 = parent
	m.Part1 = child
	m.C0 = parent.CFrame:ToObjectSpace(pivot)
	m.C1 = child.CFrame:ToObjectSpace(pivot)
	m:SetAttribute("Anim", anim)
	m:SetAttribute("Amp", amp or 0.5)
	m:SetAttribute("Ph", ph or 0)
	if extra then
		for k, v in pairs(extra) do
			m:SetAttribute(k, v)
		end
	end
	m.Parent = child
	return m
end

function Ctx:limb(name, shape, size, cf, color, parent, pivot, anim, amp, ph, opt, extra)
	opt = opt or {}
	opt.free = true
	local p = self:part(name, shape, size, cf, color, opt)
	self:motor(parent, p, pivot, anim, amp, ph, extra)
	return p
end

-- h = Root height above the ground (base units), radius = body radius (base units).
function Ctx:begin(h, radius)
	self.h = h
	self.radius = radius
	local root = Instance.new("Part")
	root.Name = "Root"
	root.Size = V(2, 2, 2) * self.s
	root.CFrame = CFrame.new(0, h * self.s, 0)
	root.Transparency = 1
	root.Anchored = true
	root.CanCollide = false
	root.CanTouch = false
	root.CanQuery = false
	root.CastShadow = false
	root.Parent = self.model
	self.root = root
	self.model.PrimaryPart = root
end

-- The main part, jointed to the Root (pivotY = pivot height for the body pose; for squashing bodies it
-- must be the body's bottom). opt.bob = bob / hop height.
function Ctx:makeBody(shape, size, cf, color, pivotY, opt)
	opt = opt or {}
	opt.free = true
	local b = self:part("Body", shape, size, cf, color, opt)
	b.CanQuery = true
	b.CastShadow = true
	self.body = b
	local p = cf.Position / self.s
	self:motor(self.root, b, self:cf(p.X, pivotY, p.Z), "Body", opt.bob or 0.18)
	return b
end

-- Cartoon eye on a surface point (x, y, z) facing -Z. k = size. Bosses get glowing pupils + angry brows.
-- opt: glow, glowColor, round, wide (horizontal pupil), noShine, noBrow, look (pupil x offset)
function Ctx:eye(x, y, z, k, to, opt)
	opt = opt or {}
	local glow = opt.glow or self.boss
	if opt.round then
		self:part("EyeWhite", "Ball", V(k, k, k), self:cf(x, y, z), WHITE, { to = to })
	else
		self:part("EyeWhite", "Egg", V(0.9, 1.05, 0.5) * k, self:cf(x, y, z), WHITE, { to = to })
	end
	local front = opt.round and 0.4 * k or 0.17 * k
	local pc = glow and (opt.glowColor or self.eyeGlow) or INK
	local psize = opt.wide and V(0.62, 0.34, 0.3) * k or V(0.5, 0.62, 0.3) * k
	self:part("Pupil", "Egg", psize, self:cf(x + (opt.look or 0) * k, y - 0.06 * k, z - front), pc, { to = to, mat = glow and NEON or nil })
	if not glow and not opt.noShine then
		self:part("Shine", "Ball", V(0.2, 0.2, 0.2) * k, self:cf(x + 0.13 * k, y + 0.12 * k, z - front - 0.14 * k), WHITE, { to = to, mat = NEON })
	end
	if self.boss and not opt.noBrow then
		self:part("Brow", "Block", V(1.05, 0.24, 0.3) * k, self:cf(x, y + 0.62 * k, z - 0.12 * k, 0, 0, x < 0 and -22 or 22), shade(self.base, 0.6), { to = to })
	end
end

function Ctx:crown(x, y, z, k, to)
	self:part("Crown", "Cylinder", V(0.45, 1.5, 1.5) * k, self:cf(x, y + 0.22 * k, z, 0, 0, 90), GOLD, { to = to, refl = 0.15 })
	for i = 0, 4 do
		local a = math.rad(i * 72)
		self:part("CrownSpike", "Block", V(0.5, 0.5, 0.22) * k, self:cf(x + math.sin(a) * 0.62 * k, y + 0.5 * k, z + math.cos(a) * 0.62 * k, 0, i * 72, 45), GOLD, { to = to })
	end
	self:part("CrownGem", "Ball", V(0.32, 0.32, 0.32) * k, self:cf(x, y + 0.24 * k, z - 0.76 * k), Color3.fromRGB(255, 60, 100), { to = to, mat = NEON })
end

function Ctx:bossFx()
	local e = Instance.new("ParticleEmitter")
	e.Name = "Aura"
	e.Texture = "rbxasset://textures/particles/sparkles_main.dds"
	e.Color = ColorSequence.new(tint(self.base, 0.45))
	e.LightEmission = 0.7
	e.Rate = 10
	e.Lifetime = NumberRange.new(1.2, 2)
	e.Speed = NumberRange.new(1, 2.5)
	e.SpreadAngle = Vector2.new(180, 180)
	e.Acceleration = V(0, 3, 0)
	e.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.5 * self.s), NumberSequenceKeypoint.new(1, 0) })
	e.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.2), NumberSequenceKeypoint.new(1, 1) })
	e.Parent = self.root
	local l = Instance.new("PointLight")
	l.Color = self.eyeGlow
	l.Range = 8 + 2 * self.s
	l.Brightness = 1.2
	l.Shadows = false
	l.Parent = self.body
end

------------------------------------------------------------------ archetypes
local B = {}

-- Grasslands: walking thistle sprout.
B.Thistle = function(c)
	c:begin(2.4, 1.4)
	local g = c.base
	local purple = Color3.fromRGB(196, 92, 240)
	local body = c:makeBody("Egg", V(2.6, 2.6, 2.4), c:cf(0, 2.4, 0), g, 0)
	c:part("Belly", "Egg", V(1.7, 1.6, 0.6), c:cf(0, 2.05, -0.95), tint(g, 0.5))
	c:part("Mouth", "Egg", V(0.7, 0.24, 0.2), c:cf(0, 2.2, -1.22), INK)
	c:part("Cup", "Cylinder", V(0.8, 1.3, 1.3), c:cf(0, 3.75, 0, 0, 0, 90), shade(g, 0.25))
	c:part("Puff", "Ball", V(1.5, 1.5, 1.5), c:cf(0, 4.4, 0), purple)
	for i = -1, 1 do
		c:part("Tuft", "Block", V(0.26, 0.9, 0.26), c:cf(i * 0.36, 5.1, 0, 0, 0, -i * 25), tint(purple, 0.35))
	end
	for _, sx in ipairs(SIDES) do
		c:eye(sx * 0.55, 2.85, -1.0, 0.95)
		c:limb("Arm", "Egg", V(0.38, 1.5, 0.8), c:cf(sx * 1.55, 2.3, 0, 0, 0, sx * 35), tint(g, 0.15), body, c:cf(sx * 1.2, 2.75, 0), "Swing", 0.55, sx > 0 and 0 or PI)
		c:limb("Leg", "Block", V(0.75, 1.2, 0.95), c:cf(sx * 0.6, 0.6, 0), shade(g, 0.35), c.root, c:cf(sx * 0.6, 1.2, 0), "Swing", 0.6, sx > 0 and PI or 0)
		c:part("Thorn", "Block", V(0.3, 0.8, 0.8), c:cf(sx * 0.7, 3.0, 1.0) * rot(-sx * 30, 45), tint(purple, 0.1))
	end
	c.crownAt = { 0, 5.3, 0, 1.0 }
end

-- Grasslands: hopping hare.
B.Hare = function(c)
	c:begin(1.8, 1.3)
	c.rig = "Hop"
	c.stride = 6
	local fur = c.base
	local pink = Color3.fromRGB(255, 160, 195)
	local body = c:makeBody("Egg", V(2.0, 1.9, 2.8), c:cf(0, 1.55, 0.3), fur, 0, { bob = 0.9 })
	c:part("Chest", "Egg", V(1.4, 1.3, 1.0), c:cf(0, 1.4, -0.75), tint(fur, 0.65))
	local head = c:part("Head", "Egg", V(1.7, 1.55, 1.55), c:cf(0, 2.6, -1.05), fur)
	c:part("Nose", "Ball", V(0.3, 0.3, 0.3), c:cf(0, 2.5, -1.84), pink, { to = head })
	c:part("Teeth", "Block", V(0.36, 0.3, 0.1), c:cf(0, 2.17, -1.76), WHITE, { to = head })
	c:part("Tail", "Ball", V(0.85, 0.85, 0.85), c:cf(0, 1.85, 1.75), WHITE)
	for _, sx in ipairs(SIDES) do
		local ear = c:limb("Ear", "Egg", V(0.5, 2.0, 0.32), c:cf(sx * 0.42, 4.0, -0.8, 12, 0, -sx * 10), fur, head, c:cf(sx * 0.42, 3.15, -0.95), "Sway", 0.2, sx > 0 and 0 or 1.5)
		c:part("EarIn", "Egg", V(0.28, 1.5, 0.1), c:rel(ear, 0, -0.05, -0.13), pink, { to = ear })
		c:eye(sx * 0.45, 2.75, -1.7, 0.75, head)
		c:limb("Foot", "Egg", V(0.75, 0.55, 1.5), c:cf(sx * 0.7, 0.28, 0.75), tint(fur, 0.25), body, c:cf(sx * 0.7, 0.6, 0.4), "Swing", 0.5, 0)
		c:part("Paw", "Egg", V(0.5, 0.7, 0.55), c:cf(sx * 0.5, 0.38, -0.85), tint(fur, 0.25))
	end
	c.crownAt = { 0, 3.35, -1.05, 0.9, head }
end

-- Flying swarm: 4 bugs orbiting a center, buzzing wings.
B.Swarm = function(c)
	c:begin(3, 2.2)
	c.rig = "Fly"
	local spots = { { 0.6, 0, 0 }, { 3.0, 1.0, 1.3 }, { -2.8, -0.7, 1.0 }, { 0.3, 1.3, 3.2 } }
	for i, o in ipairs(spots) do
		local pos = c:cf(o[1], 3 + o[2], o[3])
		local gnat
		if i == 1 then
			gnat = c:part("Body", "Egg", V(2.0, 1.7, 2.4), pos, c.base, { free = true })
			gnat.CanQuery = true
			gnat.CastShadow = true
			c.body = gnat
		else
			gnat = c:part("Gnat", "Egg", V(1.8, 1.5, 2.1), pos, i % 2 == 0 and shade(c.base, 0.15) or c.base, { free = true })
		end
		c:motor(c.root, gnat, c:cf(0, 3, 0), "Orbit", 1.0 + i * 0.3, i * 1.7)
		local head = c:part("Head", "Ball", V(1.1, 1.1, 1.1), c:rel(gnat, 0, 0.15, -1.0), shade(c.base, 0.35), { to = gnat })
		c:part("Eyes", "Egg", V(1.0, 0.5, 0.4), c:rel(head, 0, 0.1, -0.45), Color3.fromRGB(255, 90, 80), { to = head, mat = NEON })
		for _, sx in ipairs(SIDES) do
			c:limb("Wing", "Egg", V(1.6, 0.12, 0.8), c:rel(gnat, sx * 0.9, 0.65, 0.2, 0, 0, sx * 20), Color3.fromRGB(235, 245, 255), gnat, c:rel(gnat, sx * 0.2, 0.55, 0.2), "Flap", 0.7, 0, { tr = 0.3 }, { Dir = sx, Freq = 30 })
		end
	end
	c.crownAt = { 0.4, 3.7, 0, 0.8, c.body }
end

-- Grasslands: spitting toad (hops, squashes).
B.Toad = function(c)
	c:begin(1.4, 1.6)
	c.rig = "Hop"
	c.stride = 5
	c.squash = true
	local skin = c.base
	local body = c:makeBody("Egg", V(3.2, 2.0, 3.0), c:cf(0, 1.4, 0), skin, 0.4, { bob = 0.7 })
	c:part("Belly", "Egg", V(2.6, 1.3, 2.3), c:cf(0, 1.0, -0.45), Color3.fromRGB(250, 236, 165))
	c:part("Mouth", "Egg", V(2.0, 0.14, 0.2), c:cf(0, 1.32, -1.47), INK)
	for _, sx in ipairs(SIDES) do
		local bump = c:part("EyeBump", "Ball", V(1.15, 1.15, 1.15), c:cf(sx * 0.85, 2.35, -0.75), skin)
		c:eye(sx * 0.85, 2.45, -1.15, 0.85, bump, { wide = true })
		c:part("Cheek", "Egg", V(0.55, 0.35, 0.2), c:cf(sx * 1.05, 1.6, -1.12), Color3.fromRGB(255, 140, 150))
		c:limb("Thigh", "Egg", V(1.1, 1.0, 2.0), c:cf(sx * 1.45, 0.55, 0.55), shade(skin, 0.15), body, c:cf(sx * 1.3, 0.9, 0.2), "Swing", 0.45, 0)
		c:part("Hand", "Egg", V(0.7, 0.9, 0.7), c:cf(sx * 1.0, 0.45, -1.05), shade(skin, 0.15))
	end
	for _, p in ipairs({ { -0.6, 2.24, 0.6 }, { 0.7, 2.24, 0.3 }, { 0.1, 2.06, 1.1 } }) do
		c:part("Spot", "Egg", V(0.6, 0.25, 0.6), c:cf(p[1], p[2], p[3]), shade(skin, 0.3))
	end
	c.crownAt = { 0, 2.4, 0.25, 1.2 }
end

-- Grasslands: shield beetle (6 skittering legs).
B.Beetle = function(c)
	c:begin(1.5, 1.7)
	c.stride = 4
	local shell = c.base
	local dark = shade(shell, 0.65)
	local horn = Color3.fromRGB(255, 220, 120)
	c:makeBody("Egg", V(3.0, 2.0, 3.6), c:cf(0, 1.95, 0.2), shell, 0, { refl = 0.1 })
	c:part("Under", "Egg", V(2.5, 1.1, 3.3), c:cf(0, 1.2, 0.2), dark)
	c:part("Seam", "Egg", V(0.14, 2.04, 3.64), c:cf(0, 1.95, 0.2), shade(shell, 0.5))
	for _, sx in ipairs(SIDES) do
		c:part("Spot", "Egg", V(0.75, 0.3, 0.75), c:cf(sx * 0.75, 2.72, 0.7, 0, 0, -sx * 22), tint(shell, 0.45))
	end
	local head = c:part("Head", "Egg", V(1.7, 1.3, 1.3), c:cf(0, 1.55, -1.75), dark)
	c:part("Horn", "Block", V(0.4, 1.3, 0.4), c:cf(0, 2.35, -2.15, -25, 0, 0), horn, { to = head })
	c:part("HornTip", "Block", V(0.3, 0.6, 0.3), c:cf(0, 3.12, -2.36, 25, 0, 0), horn, { to = head })
	for _, sx in ipairs(SIDES) do
		c:eye(sx * 0.45, 1.75, -2.25, 0.7, head)
		for i = -1, 1 do
			local z = i * 0.95 + 0.2
			c:limb("Leg", "Block", V(1.3, 0.3, 0.3), c:cf(sx * 1.5, 0.6, z, 0, 0, -sx * 35), dark, c.root, c:cf(sx * 1.0, 0.95, z), "Skitter", 0.45, ((i + (sx > 0 and 1 or 0)) % 2) * PI)
		end
	end
	c.crownAt = { 0, 2.92, 0.4, 1.2 }
end

-- Rock golem (Grasslands Boulder Brute; reused with world accents).
B.Golem = function(c)
	c:begin(2.4, 1.9)
	local rock = c.base
	local acc = ACCENT[c.e.World] or ACCENT.Grasslands
	local accent, accentGlow = acc[1], acc[2]
	local glow = c.boss and c.eyeGlow or Color3.fromRGB(255, 225, 90)
	local body = c:makeBody("Block", V(3.0, 2.6, 2.2), c:cf(0, 2.9, 0.1), rock, 0, { bob = 0.12 })
	c:part("Chest", "Block", V(2.0, 1.3, 0.3), c:cf(0, 3.0, -1.05), shade(rock, 0.22))
	c:part("Belly", "Block", V(2.3, 0.9, 1.9), c:cf(0, 1.55, 0.1), shade(rock, 0.15))
	c:part("Moss", "Block", V(2.6, 0.4, 1.9), c:cf(0, 4.3, 0.3), accent, { mat = accentGlow and NEON or nil })
	local head = c:part("Head", "Block", V(1.6, 1.3, 1.4), c:cf(0, 4.6, -0.5), tint(rock, 0.1))
	c:part("Brow", "Block", V(1.8, 0.35, 0.5), c:cf(0, 4.95, -1.1, -10, 0, 0), shade(rock, 0.35), { to = head })
	c:part("MossTop", "Block", V(1.3, 0.3, 1.0), c:cf(0, 5.35, -0.4), accent, { to = head, mat = accentGlow and NEON or nil })
	c:part("Crystal", "Block", V(0.5, 1.2, 0.5), c:cf(-0.8, 4.8, 0.7, 0, 45, 15), accentGlow and accent or Color3.fromRGB(120, 225, 255), { mat = NEON })
	for _, sx in ipairs(SIDES) do
		c:part("Eye", "Block", V(0.42, 0.32, 0.15), c:cf(sx * 0.38, 4.6, -1.22), glow, { to = head, mat = NEON })
		local arm = c:limb("Arm", "Block", V(1.2, 1.8, 1.2), c:cf(sx * 2.15, 3.3, 0, 0, 0, sx * 8), shade(rock, 0.05), body, c:cf(sx * 1.8, 3.9, 0), "Swing", 0.5, sx > 0 and 0 or PI)
		c:part("Fist", "Block", V(1.7, 1.5, 1.7), c:cf(sx * 2.35, 1.75, -0.1, 0, 15, 0), tint(rock, 0.12), { to = arm })
		c:part("Shoulder", "Block", V(1.5, 0.8, 1.5), c:cf(sx * 2.1, 4.35, 0, 0, 20, 0), shade(rock, 0.2), { to = arm })
		c:limb("Leg", "Block", V(1.1, 1.4, 1.3), c:cf(sx * 0.8, 0.7, 0.1), shade(rock, 0.3), c.root, c:cf(sx * 0.8, 1.4, 0.1), "Swing", 0.45, sx > 0 and PI or 0)
	end
	c.crownAt = { 0, 5.5, -0.45, 1.1, head }
end

-- Grasslands boss (wave 10): Hollow Stump.
B.Stump = function(c)
	c:begin(2.0, 1.9)
	c.noCrown = true
	c.eyeGlow = Color3.fromRGB(200, 255, 90)
	local wood = c.base
	local leaf = Color3.fromRGB(110, 205, 70)
	local body = c:makeBody("Cylinder", V(3.2, 3.3, 3.3), c:cf(0, 2.3, 0, 0, 0, 90), wood, 0, { bob = 0.12 })
	for i = 0, 3 do
		local a = i * 90 + 45
		local r = math.rad(a)
		c:part("Bark", "Block", V(0.5, 3.0, 0.45), c:cf(math.sin(r) * 1.6, 2.25, math.cos(r) * 1.6, 0, a, 0), shade(wood, 0.3))
	end
	c:part("Rim", "Cylinder", V(0.3, 3.4, 3.4), c:cf(0, 3.95, 0, 0, 0, 90), tint(wood, 0.35))
	c:part("Hollow", "Cylinder", V(0.34, 2.4, 2.4), c:cf(0, 3.97, 0, 0, 0, 90), shade(wood, 0.6))
	c:part("Mouth", "Egg", V(1.7, 0.8, 0.3), c:cf(0, 1.65, -1.6), INK)
	for _, sx in ipairs(SIDES) do
		c:part("EyeHole", "Egg", V(0.8, 1.0, 0.3), c:cf(sx * 0.6, 2.75, -1.6), INK)
		c:part("Glow", "Ball", V(0.42, 0.42, 0.42), c:cf(sx * 0.6, 2.7, -1.72), c.eyeGlow, { mat = NEON })
		c:part("Brow", "Block", V(1.0, 0.3, 0.32), c:cf(sx * 0.6, 3.4, -1.62, 0, 0, sx < 0 and -20 or 20), shade(wood, 0.45))
		c:part("Tooth", "Block", V(0.3, 0.32, 0.12), c:cf(sx * 0.35, 1.9, -1.72), BONE)
		local arm = c:limb("Branch", "Block", V(2.3, 0.55, 0.55), c:cf(sx * 2.5, 3.07, 0, 0, 0, sx * 30), wood, body, c:cf(sx * 1.5, 2.5, 0), "Swing", 0.35, sx > 0 and 0 or PI)
		c:part("Twig", "Block", V(0.35, 0.9, 0.35), c:rel(arm, sx * 0.3, 0.5, 0, 0, 0, -sx * 25), shade(wood, 0.1), { to = arm })
		c:part("Leaves", "Ball", V(1.3, 1.3, 1.3), c:rel(arm, sx * 1.2, 0.25, 0), leaf, { to = arm })
	end
	for _, q in ipairs({ { -1, -1 }, { 1, -1 }, { -1, 1 }, { 1, 1 } }) do
		local sx, sz = q[1], q[2]
		c:limb("RootLeg", "Block", V(0.8, 0.7, 1.7), c:cf(sx * 1.3, 0.4, sz * 1.1, 0, math.deg(math.atan2(sx, sz)), 0), shade(wood, 0.2), c.root, c:cf(sx * 1.1, 0.8, sz * 0.9), "Swing", 0.35, sx * sz > 0 and 0 or PI)
	end
	for _, m in ipairs({ { 0.95, 0.55, 1.2 }, { -0.9, 0.8, 0.85 } }) do
		local x, z, k = m[1], m[2], m[3]
		c:part("Stem", "Cylinder", V(0.8, 0.4, 0.4) * k, c:cf(x, 4.0 + 0.35 * k, z, 0, 0, 90), BONE)
		c:part("Cap", "Egg", V(1.2, 0.65, 1.2) * k, c:cf(x, 4.0 + 0.8 * k, z), Color3.fromRGB(235, 60, 70))
		c:part("CapDot", "Ball", V(0.3, 0.3, 0.3) * k, c:cf(x - 0.15 * k, 4.0 + 1.08 * k, z - 0.15 * k), WHITE)
	end
	c:part("Moss", "Egg", V(1.5, 0.45, 1.1), c:cf(-0.45, 4.05, -1.0), leaf)
end

-- Grasslands boss (wave 60): Thornback Titan, a spiked dino-turtle.
B.Thornback = function(c)
	c:begin(1.75, 1.9)
	c.noCrown = true
	local hide = c.base
	local thorn = Color3.fromRGB(235, 80, 120)
	local body = c:makeBody("Egg", V(2.8, 1.9, 3.8), c:cf(0, 1.75, 0.2), hide, 0, { bob = 0.1 })
	c:part("Belly", "Egg", V(2.3, 1.2, 3.2), c:cf(0, 1.3, 0.1), Color3.fromRGB(240, 226, 150))
	c:part("Shell", "Egg", V(2.5, 1.1, 3.2), c:cf(0, 2.45, 0.4), shade(hide, 0.35))
	for i, q in ipairs({ { -0.7, 2.85 }, { 0.1, 2.99 }, { 0.9, 2.97 }, { 1.6, 2.81 } }) do
		local k = (i == 1 or i == 4) and 0.8 or 1.1
		c:part("Thorn", "Block", V(0.3, 1.0, 1.0) * k, c:cf(0, q[2], q[1], 45, 0, 0), thorn)
	end
	for _, sx in ipairs(SIDES) do
		c:part("Thorn", "Block", V(0.3, 0.9, 0.9), c:cf(sx * 1.0, 2.6, 0.5) * rot(-sx * 40, 45), thorn)
	end
	local head = c:limb("Head", "Egg", V(1.8, 1.4, 1.8), c:cf(0, 2.2, -2.0), hide, body, c:cf(0, 2.0, -1.3), "Nod", 0.12)
	c:part("Jaw", "Egg", V(1.5, 0.55, 1.4), c:cf(0, 1.6, -2.15), tint(hide, 0.4), { to = head })
	for _, sx in ipairs(SIDES) do
		c:part("Horn", "Block", V(0.35, 1.1, 0.35), c:cf(sx * 0.55, 3.0, -1.95) * CFrame.Angles(0, 0, math.rad(-sx * 25)) * CFrame.Angles(math.rad(-20), 0, 0), BONE, { to = head })
		c:eye(sx * 0.48, 2.45, -2.7, 0.75, head)
		for _, sz in ipairs(SIDES) do
			local z = sz * 1.15 + 0.2
			local leg = c:limb("Leg", "Block", V(1.0, 1.3, 1.0), c:cf(sx * 1.15, 0.65, z), shade(hide, 0.2), c.root, c:cf(sx * 1.15, 1.3, z), "Swing", 0.4, sx * sz > 0 and 0 or PI)
			c:part("Claw", "Block", V(1.05, 0.3, 0.4), c:cf(sx * 1.15, 0.15, z - 0.6), BONE, { to = leg })
		end
	end
	local tail = c:limb("Tail", "Egg", V(1.0, 0.9, 2.4), c:cf(0, 1.55, 2.75, 15, 0, 0), hide, body, c:cf(0, 1.75, 1.8), "Sway", 0.3)
	c:part("Thorn", "Block", V(0.25, 0.8, 0.8), c:cf(0, 1.75, 3.2, 60, 0, 0), thorn, { to = tail })
end

-- Grasslands final boss (wave 100): Verdant Colossus, a mossy stone giant with a leafy canopy.
B.Colossus = function(c)
	c:begin(2.6, 2.0)
	c.noCrown = true
	c.eyeGlow = Color3.fromRGB(255, 235, 110)
	local leaf = c.base
	local stone = leaf:Lerp(Color3.fromRGB(140, 140, 150), 0.7)
	local stoneDark = shade(stone, 0.3)
	local body = c:makeBody("Block", V(3.0, 2.3, 2.1), c:cf(0, 2.85, 0), leaf, 0, { bob = 0.1 })
	c:part("Pelvis", "Block", V(2.4, 0.9, 1.8), c:cf(0, 1.55, 0), stone)
	c:part("GemFrame", "Block", V(1.2, 1.2, 0.3), c:cf(0, 3.0, -1.05, 0, 0, 45), stoneDark)
	c:part("Gem", "Block", V(0.75, 0.75, 0.35), c:cf(0, 3.0, -1.13, 0, 0, 45), c.eyeGlow, { mat = NEON })
	c:part("BackLeaves", "Ball", V(1.7, 1.7, 1.7), c:cf(0, 3.5, 1.0), shade(leaf, 0.1))
	local head = c:part("Head", "Block", V(1.5, 1.3, 1.4), c:cf(0, 4.6, -0.25), stone)
	c:part("Canopy", "Ball", V(2.0, 2.0, 2.0), c:cf(0, 5.6, 0.2), tint(leaf, 0.15), { to = head })
	c:part("Canopy", "Ball", V(1.5, 1.5, 1.5), c:cf(-0.9, 5.3, 0.5), shade(leaf, 0.1), { to = head })
	c:part("Canopy", "Ball", V(1.5, 1.5, 1.5), c:cf(0.95, 5.35, 0.4), leaf, { to = head })
	c:part("Flower", "Ball", V(0.45, 0.45, 0.45), c:cf(-0.5, 6.4, -0.2), Color3.fromRGB(255, 120, 190), { to = head })
	c:part("Flower", "Ball", V(0.45, 0.45, 0.45), c:cf(0.7, 6.0, -0.45), Color3.fromRGB(255, 220, 90), { to = head })
	for _, sx in ipairs(SIDES) do
		c:part("Eye", "Block", V(0.42, 0.3, 0.15), c:cf(sx * 0.38, 4.6, -0.97), c.eyeGlow, { to = head, mat = NEON })
		c:part("Brow", "Block", V(0.7, 0.22, 0.3), c:cf(sx * 0.38, 4.92, -0.98, 0, 0, sx < 0 and -20 or 20), stoneDark, { to = head })
		c:part("Horn", "Block", V(0.35, 1.0, 0.35), c:cf(sx * 0.62, 5.25, -0.75) * CFrame.Angles(0, 0, math.rad(-sx * 25)) * CFrame.Angles(math.rad(-20), 0, 0), GOLD, { to = head })
		local arm = c:limb("Arm", "Block", V(1.0, 1.9, 1.0), c:cf(sx * 2.05, 3.0, 0, 0, 0, sx * 6), stone, body, c:cf(sx * 1.75, 3.8, 0), "Swing", 0.4, sx > 0 and 0 or PI)
		c:part("Pauldron", "Block", V(1.6, 1.0, 1.6), c:cf(sx * 2.0, 4.05, 0, 0, 15 * sx, 0), stoneDark, { to = arm })
		c:part("PauldronMoss", "Block", V(1.3, 0.35, 1.3), c:cf(sx * 2.0, 4.65, 0, 0, 15 * sx, 0), leaf, { to = arm })
		c:part("Fist", "Block", V(1.45, 1.35, 1.45), c:cf(sx * 2.15, 1.65, -0.1), tint(stone, 0.1), { to = arm })
		c:part("Vine", "Block", V(1.1, 0.25, 1.1), c:cf(sx * 2.08, 2.6, 0), shade(leaf, 0.35), { to = arm })
		local leg = c:limb("Leg", "Block", V(1.15, 1.5, 1.25), c:cf(sx * 0.8, 0.85, 0), stone, c.root, c:cf(sx * 0.8, 1.6, 0), "Swing", 0.35, sx > 0 and PI or 0)
		c:part("Foot", "Block", V(1.4, 0.45, 1.7), c:cf(sx * 0.8, 0.22, -0.15), stoneDark, { to = leg })
	end
end

-- Bouncy slime (squash & stretch hop).
B.Slime = function(c)
	c:begin(1.2, 1.5)
	c.rig = "Hop"
	c.stride = 5
	c.squash = true
	local goo = c.base
	c:makeBody("Egg", V(3.0, 2.4, 3.0), c:cf(0, 1.2, 0), goo, 0, { tr = 0.1, bob = 0.8 })
	c:part("Core", "Ball", V(1.2, 1.2, 1.2), c:cf(0.35, 1.0, 0.45), shade(goo, 0.3), { tr = 0.2 })
	c:part("Puddle", "Cylinder", V(0.2, 3.2, 3.2), c:cf(0, 0.12, 0, 0, 0, 90), shade(goo, 0.35))
	c:part("Gloss", "Egg", V(0.75, 0.42, 0.5), c:cf(-0.7, 2.0, -0.65, 0, 0, 20), WHITE, { tr = 0.2 })
	c:part("Mouth", "Egg", V(0.6, 0.3, 0.2), c:cf(0, 0.9, -1.42), INK)
	for _, sx in ipairs(SIDES) do
		c:eye(sx * 0.55, 1.45, -1.3, 0.9)
	end
	c.crownAt = { 0, 2.3, 0, 1.4 }
end

-- Six-legged crawler (scorpion / frost crawler).
B.Bug = function(c)
	c:begin(1.3, 1.6)
	c.stride = 4
	local sh = c.base
	local dark = shade(sh, 0.55)
	c:makeBody("Egg", V(2.2, 1.4, 2.0), c:cf(0, 1.3, 0), sh, 0)
	c:part("Abdomen", "Egg", V(2.6, 1.6, 2.6), c:cf(0, 1.45, 2.0), shade(sh, 0.08))
	c:part("Stripe", "Egg", V(2.7, 1.62, 0.4), c:cf(0, 1.47, 1.6), dark)
	c:part("Stripe", "Egg", V(2.4, 1.45, 0.35), c:cf(0, 1.45, 2.55), dark)
	local head = c:part("Head", "Egg", V(1.8, 1.4, 1.5), c:cf(0, 1.5, -1.45), tint(sh, 0.1))
	for _, sx in ipairs(SIDES) do
		c:eye(sx * 0.45, 1.7, -2.02, 0.75, head)
		local ant = c:limb("Antenna", "Block", V(0.15, 1.3, 0.15), c:cf(sx * 0.45, 2.6, -1.7) * CFrame.Angles(0, 0, math.rad(-sx * 25)) * CFrame.Angles(math.rad(-25), 0, 0), dark, head, c:cf(sx * 0.3, 2.05, -1.5), "Sway", 0.3, sx)
		c:part("Tip", "Ball", V(0.38, 0.38, 0.38), c:rel(ant, 0, 0.65, 0), tint(sh, 0.5), { to = ant })
		for i = -1, 1 do
			local z = i * 0.75
			c:limb("Leg", "Block", V(1.3, 0.28, 0.28), c:cf(sx * 1.45, 0.6, z, 0, 0, -sx * 35), dark, c.root, c:cf(sx * 0.95, 0.95, z), "Skitter", 0.45, ((i + (sx > 0 and 1 or 0)) % 2) * PI)
		end
	end
	c.crownAt = { 0, 2.15, -1.4, 0.9, head }
end

-- Crab: eye stalks, snapping claws, skittering legs.
B.Crab = function(c)
	c:begin(1.45, 1.9)
	c.stride = 4
	local sh = c.base
	c:makeBody("Egg", V(3.4, 1.5, 2.5), c:cf(0, 1.45, 0), sh, 0)
	c:part("Under", "Egg", V(3.0, 0.9, 2.2), c:cf(0, 1.05, 0), tint(sh, 0.45))
	c:part("Mouth", "Egg", V(0.6, 0.22, 0.2), c:cf(0, 1.25, -1.22), INK)
	local body = c.body
	for _, sx in ipairs(SIDES) do
		c:part("Stalk", "Block", V(0.22, 0.9, 0.22), c:cf(sx * 0.55, 2.4, -0.7), shade(sh, 0.2))
		c:eye(sx * 0.55, 3.0, -0.75, 0.75, nil, { round = true })
		local arm = c:limb("Arm", "Block", V(0.45, 0.45, 1.3), c:cf(sx * 1.85, 1.5, -1.25, 0, -sx * 25, 0), shade(sh, 0.1), body, c:cf(sx * 1.55, 1.5, -0.75), "Snap", 0.35, sx > 0 and 0 or 1.2)
		c:part("Pincer", "Egg", V(1.2, 0.9, 1.3), c:cf(sx * 2.2, 1.65, -2.05), sh, { to = arm })
		c:part("Finger", "Block", V(0.4, 0.35, 0.9), c:cf(sx * 2.05, 2.15, -2.3), tint(sh, 0.2), { to = arm })
		for i = -1, 1 do
			local z = i * 0.6 + 0.3
			c:limb("Leg", "Block", V(1.3, 0.25, 0.25), c:cf(sx * 1.9, 0.6, z, 0, 0, -sx * 40), shade(sh, 0.15), c.root, c:cf(sx * 1.4, 1.0, z), "Skitter", 0.4, ((i + (sx > 0 and 1 or 0)) % 2) * PI)
		end
	end
	c.crownAt = { 0, 2.15, 0.25, 1.1 }
end

-- Biped imp / goblin; variants: Caster (staff + orb), Witch (hat + staff).
B.Biped = function(c)
	c:begin(2.0, 1.3)
	local look = c.look
	local skin = c.base
	local cloth = shade(skin, 0.5)
	local body = c:makeBody("Egg", V(1.9, 2.0, 1.6), c:cf(0, 2.1, 0), skin, 0)
	c:part("Belt", "Egg", V(2.0, 0.45, 1.7), c:cf(0, 1.6, 0), cloth)
	local head = c:part("Head", "Egg", V(2.2, 2.0, 2.0), c:cf(0, 3.85, -0.1), skin)
	c:part("Mouth", "Egg", V(0.7, 0.22, 0.2), c:cf(0, 3.3, -0.98), INK, { to = head })
	local arms = {}
	for _, sx in ipairs(SIDES) do
		c:eye(sx * 0.5, 4.0, -0.95, 0.95, head)
		c:part("Ear", "Block", V(1.0, 0.35, 0.25), c:cf(sx * 1.25, 4.05, -0.05, 0, 0, sx * 25), skin, { to = head })
		if look ~= "Witch" and look ~= "Caster" then
			c:part("Horn", "Block", V(0.3, 0.8, 0.3), c:cf(sx * 0.55, 4.95, -0.1) * CFrame.Angles(0, 0, math.rad(-sx * 20)), BONE, { to = head })
		end
		arms[sx] = c:limb("Arm", "Egg", V(0.55, 1.4, 0.55), c:cf(sx * 1.15, 2.0, 0, 0, 0, sx * 15), skin, body, c:cf(sx * 0.95, 2.6, 0), "Swing", 0.6, sx > 0 and 0 or PI)
		c:limb("Leg", "Block", V(0.65, 1.2, 0.75), c:cf(sx * 0.45, 0.6, 0), cloth, c.root, c:cf(sx * 0.45, 1.2, 0), "Swing", 0.65, sx > 0 and PI or 0)
	end
	if look == "Witch" then
		local hat = Color3.fromRGB(70, 40, 100)
		c:part("Brim", "Cylinder", V(0.18, 3.2, 3.2), c:cf(0, 4.7, -0.1, 0, 0, 90), hat, { to = head })
		c:part("HatBase", "Cylinder", V(0.9, 1.8, 1.8), c:cf(0, 5.2, -0.05, 0, 0, 90), hat, { to = head })
		c:part("HatBand", "Cylinder", V(0.25, 1.85, 1.85), c:cf(0, 4.95, -0.05, 0, 0, 90), GOLD, { to = head })
		c:part("HatMid", "Cylinder", V(0.9, 1.15, 1.15), c:cf(0, 5.95, 0.1, 0, 0, 90), hat, { to = head })
		c:part("HatTip", "Block", V(0.5, 0.8, 0.5), c:cf(0, 6.65, 0.3, 20, 0, 0), hat, { to = head })
		c.noCrown = true
	end
	if look == "Caster" or look == "Witch" then
		c:part("Staff", "Block", V(0.22, 3.0, 0.22), c:cf(1.45, 1.9, -0.35), Color3.fromRGB(130, 90, 55), { to = arms[1] })
		c:part("Orb", "Ball", V(0.75, 0.75, 0.75), c:cf(1.45, 3.55, -0.35), tint(skin, 0.4), { to = arms[1], mat = NEON })
	end
	c.crownAt = { 0, 4.75, -0.1, 1.0, head }
end
B.Caster = B.Biped
B.Witch = B.Biped

-- Four-legged beast (jackal / hound / wolf / sphinx).
B.Quad = function(c)
	c:begin(1.75, 1.5)
	local fur = c.base
	local body = c:makeBody("Egg", V(1.9, 1.7, 3.2), c:cf(0, 1.8, 0.2), fur, 0)
	c:part("Chest", "Egg", V(1.4, 1.2, 1.2), c:cf(0, 1.6, -1.05), tint(fur, 0.45))
	local head = c:limb("Head", "Egg", V(1.6, 1.45, 1.6), c:cf(0, 2.7, -1.55), fur, body, c:cf(0, 2.35, -1.1), "Nod", 0.1)
	c:part("Snout", "Egg", V(0.95, 0.7, 1.0), c:cf(0, 2.45, -2.3), tint(fur, 0.4), { to = head })
	c:part("Nose", "Ball", V(0.38, 0.38, 0.38), c:cf(0, 2.65, -2.78), INK, { to = head })
	for _, sx in ipairs(SIDES) do
		c:part("Ear", "Block", V(0.6, 0.6, 0.25), c:cf(sx * 0.5, 3.45, -1.4, 0, 0, 45), shade(fur, 0.2), { to = head })
		c:eye(sx * 0.42, 3.0, -2.14, 0.7, head)
		for _, sz in ipairs(SIDES) do
			local z = sz * 1.05 + 0.2
			c:limb("Leg", "Block", V(0.55, 1.2, 0.6), c:cf(sx * 0.6, 0.6, z), shade(fur, 0.15), c.root, c:cf(sx * 0.6, 1.2, z), "Swing", 0.55, sx * sz > 0 and 0 or PI)
		end
	end
	c:limb("Tail", "Egg", V(0.45, 0.45, 1.5), c:cf(0, 2.35, 1.95, -30, 0, 0), tint(fur, 0.1), body, c:cf(0, 2.15, 1.5), "Sway", 0.5)
	c.crownAt = { 0, 3.35, -1.55, 0.9, head }
end

-- Armored knight / guard (shield + sword, glowing visor).
B.Knight = function(c)
	c:begin(2.1, 1.4)
	local metal = c.base
	local glow = c.boss and c.eyeGlow or Color3.fromRGB(120, 230, 255)
	local body = c:makeBody("Block", V(2.2, 2.0, 1.5), c:cf(0, 2.45, 0), metal, 0, { refl = 0.12 })
	c:part("Belt", "Block", V(2.3, 0.35, 1.6), c:cf(0, 1.55, 0), shade(metal, 0.45))
	c:part("ChestTrim", "Block", V(0.35, 1.6, 0.2), c:cf(0, 2.5, -0.8), GOLD)
	local helm = c:part("Helm", "Block", V(1.6, 1.6, 1.6), c:cf(0, 4.25, 0), tint(metal, 0.1), { refl = 0.12 })
	c:part("Visor", "Block", V(1.3, 0.32, 0.12), c:cf(0, 4.3, -0.82), INK, { to = helm })
	if not c.boss then
		c:part("Plume", "Egg", V(0.45, 1.0, 1.7), c:cf(0, 5.3, 0.2), Color3.fromRGB(235, 60, 70), { to = helm })
	end
	local arms = {}
	for _, sx in ipairs(SIDES) do
		c:part("Eye", "Block", V(0.28, 0.18, 0.1), c:cf(sx * 0.32, 4.3, -0.89), glow, { to = helm, mat = NEON })
		c:part("Pauldron", "Egg", V(1.1, 0.8, 1.4), c:cf(sx * 1.2, 3.4, 0), tint(metal, 0.15), { refl = 0.12 })
		arms[sx] = c:limb("Arm", "Block", V(0.6, 1.5, 0.6), c:cf(sx * 1.4, 2.45, 0), shade(metal, 0.15), body, c:cf(sx * 1.35, 3.15, 0), "Swing", 0.45, sx > 0 and 0 or PI)
		c:limb("Leg", "Block", V(0.75, 1.35, 0.85), c:cf(sx * 0.5, 0.68, 0), shade(metal, 0.3), c.root, c:cf(sx * 0.5, 1.35, 0), "Swing", 0.5, sx > 0 and PI or 0)
	end
	c:part("Shield", "Block", V(0.25, 1.8, 1.5), c:cf(-1.85, 2.2, -0.2), shade(metal, 0.25), { to = arms[-1] })
	c:part("Emblem", "Block", V(0.12, 0.6, 0.6), c:cf(-2.0, 2.2, -0.2, 45, 0, 0), GOLD, { to = arms[-1] })
	c:part("Blade", "Block", V(0.15, 2.2, 0.42), c:cf(1.45, 2.85, -0.55), Color3.fromRGB(225, 230, 240), { to = arms[1], refl = 0.2 })
	c:part("Guard", "Block", V(0.25, 0.2, 0.9), c:cf(1.45, 1.7, -0.55), GOLD, { to = arms[1] })
	c.crownAt = { 0, 5.05, 0, 1.0, helm }
end

-- Shelled turtle.
B.Turtle = function(c)
	c:begin(1.5, 1.8)
	c.stride = 4
	local shell = c.base
	local skin = shell:Lerp(Color3.fromRGB(170, 215, 120), 0.55)
	local body = c:makeBody("Egg", V(3.2, 1.9, 3.4), c:cf(0, 1.7, 0.2), shell, 0)
	c:part("Rim", "Egg", V(3.6, 0.55, 3.8), c:cf(0, 1.05, 0.2), shade(shell, 0.35))
	for _, p in ipairs({ { 0, 2.62, 0.2, 0, 0 }, { 0.8, 2.4, -0.5, -20, -25 }, { -0.8, 2.4, -0.5, -20, 25 }, { 0.8, 2.4, 0.95, 20, -25 }, { -0.8, 2.4, 0.95, 20, 25 } }) do
		c:part("Plate", "Egg", V(0.95, 0.3, 0.95), c:cf(p[1], p[2], p[3], p[4], 0, p[5]), tint(shell, 0.3))
	end
	local head = c:limb("Head", "Egg", V(1.3, 1.2, 1.4), c:cf(0, 1.6, -2.1), skin, body, c:cf(0, 1.45, -1.5), "Nod", 0.12)
	for _, sx in ipairs(SIDES) do
		c:eye(sx * 0.35, 1.82, -2.63, 0.62, head)
		for _, sz in ipairs(SIDES) do
			local z = sz * 1.15 + 0.2
			c:limb("Leg", "Egg", V(0.9, 0.95, 1.0), c:cf(sx * 1.35, 0.48, z), skin, c.root, c:cf(sx * 1.35, 0.95, z), "Swing", 0.4, sx * sz > 0 and 0 or PI)
		end
	end
	c:part("Tail", "Egg", V(0.45, 0.4, 0.85), c:cf(0, 1.0, 2.2), skin)
	c.crownAt = { 0, 2.72, 0.2, 1.1 }
end

-- Serpent / worm: head + 4 wiggling segments. Variant Hydra adds two necks with heads.
B.Serpent = function(c)
	c:begin(1.2, 1.7)
	c.rig = "Slither"
	local sc = c.base
	local belly = tint(sc, 0.5)
	local body = c:makeBody("Egg", V(2.2, 2.0, 2.4), c:cf(0, 1.05, 0), sc, 0, { bob = 0.1 })
	local head = c:part("Head", "Egg", V(2.4, 1.8, 2.6), c:cf(0, 1.75, -1.75), sc)
	c:part("Jaw", "Egg", V(2.0, 0.7, 2.2), c:cf(0, 1.0, -1.9), belly, { to = head })
	for _, sx in ipairs(SIDES) do
		c:eye(sx * 0.6, 2.2, -2.62, 0.85, head)
		c:part("Fin", "Block", V(0.25, 0.9, 0.9), c:cf(sx * 0.95, 2.55, -1.2) * rot(-sx * 35, 45), shade(sc, 0.3), { to = head })
	end
	local prev, z, lastD = body, 0, 2.2
	for i, d in ipairs({ 1.85, 1.6, 1.3, 1.0 }) do
		z += (lastD + d) * 0.4
		local y = 0.05 + d * 0.47
		local seg = c:part("Segment", "Egg", V(d * 1.05, d * 0.95, d * 1.15), c:cf(0, y, z), i % 2 == 1 and shade(sc, 0.12) or sc, { free = true })
		c:motor(prev, seg, c:cf(0, y, z - d * 0.45), "Wiggle", 0.3, i * 0.9)
		if i <= 3 then
			c:part("Spine", "Block", V(0.22, 0.6, 0.6) * d, c:cf(0, y + d * 0.42, z, 45, 0, 0), tint(sc, 0.35), { to = seg })
		end
		prev, lastD = seg, d
	end
	if c.look == "Hydra" then
		for _, sx in ipairs(SIDES) do
			local neck = c:limb("Neck", "Egg", V(0.9, 2.2, 0.9), c:cf(sx * 1.25, 2.4, -0.4, 0, 0, -sx * 30), sc, body, c:cf(sx * 0.7, 1.5, -0.3), "Sway", 0.2, sx)
			local h2 = c:part("Head", "Egg", V(1.5, 1.2, 1.7), c:cf(sx * 1.85, 3.45, -0.9), sc, { to = neck })
			for _, ex in ipairs(SIDES) do
				c:eye(sx * 1.85 + ex * 0.35, 3.65, -1.6, 0.55, h2, { noBrow = true })
			end
		end
	end
	c.crownAt = { 0, 2.55, -1.7, 1.1, head }
end
B.Hydra = B.Serpent

-- Ghost: floating, semi-transparent with a glowing core and a trailing wisp tail.
B.Ghost = function(c)
	c:begin(2.9, 1.4)
	c.rig = "Float"
	local mist = tint(c.base, 0.3)
	local body = c:makeBody("Egg", V(2.4, 2.6, 2.2), c:cf(0, 2.9, 0), mist, 2.9, { tr = 0.2 })
	c:part("Glow", "Ball", V(1.1, 1.1, 1.1), c:cf(0, 2.8, 0.1), c.base, { mat = NEON, tr = 0.35 })
	c:part("Wisp", "Egg", V(1.7, 1.6, 1.6), c:cf(0, 1.75, 0.3), mist, { tr = 0.3 })
	c:limb("WispTip", "Egg", V(1.0, 1.2, 1.0), c:cf(0, 0.95, 0.75), mist, body, c:cf(0, 1.5, 0.4), "Sway", 0.35, 0, { tr = 0.4 })
	c:part("Mouth", "Egg", V(0.5, 0.62, 0.25), c:cf(0, 2.4, -1.0), INK)
	for _, sx in ipairs(SIDES) do
		c:part("Eye", "Egg", V(0.6, 0.9, 0.3), c:cf(sx * 0.48, 3.15, -0.98), INK)
		if c.boss then
			c:part("Pupil", "Ball", V(0.35, 0.35, 0.35), c:cf(sx * 0.48, 3.1, -1.12), c.eyeGlow, { mat = NEON })
			c:part("Brow", "Block", V(0.75, 0.2, 0.25), c:cf(sx * 0.48, 3.75, -0.95, 0, 0, sx < 0 and -22 or 22), INK)
		else
			c:part("Shine", "Ball", V(0.2, 0.2, 0.2), c:cf(sx * 0.48 + 0.1, 3.35, -1.1), WHITE, { mat = NEON })
		end
		c:limb("Arm", "Egg", V(0.55, 1.1, 0.55), c:cf(sx * 1.35, 2.6, -0.3, 0, 0, sx * 40), mist, body, c:cf(sx * 1.05, 3.0, -0.2), "Swing", 0.5, sx > 0 and 0 or PI, { tr = 0.25 })
	end
	c.crownAt = { 0, 4.1, 0, 1.0 }
end

-- Elemental: floating rock with crystals, floating fists and orbiting shards.
B.Elemental = function(c)
	c:begin(3.0, 1.4)
	c.rig = "Float"
	local rock = c.base
	local crystal = tint(rock, 0.4)
	local body = c:makeBody("Egg", V(2.3, 2.3, 2.3), c:cf(0, 3.0, 0), rock, 3.0)
	for _, q in ipairs({ { 0, 4.15, 0.2, 10 }, { -0.95, 3.75, 0.4, 38 }, { 0.95, 3.65, 0.5, -38 } }) do
		c:part("Crystal", "Block", V(0.6, 1.5, 0.6), c:cf(q[1], q[2], q[3]) * CFrame.Angles(0, 0, math.rad(q[4])) * CFrame.Angles(0, math.rad(45), 0), crystal, { mat = NEON })
	end
	for _, sx in ipairs(SIDES) do
		c:eye(sx * 0.45, 3.15, -1.0, 0.8, nil, { glow = true, glowColor = c.boss and c.eyeGlow or crystal })
		c:limb("Hand", "Block", V(0.8, 0.8, 0.8), c:cf(sx * 1.75, 2.6, -0.3, 0, 45, 0), shade(rock, 0.15), body, c:cf(sx * 1.2, 3.0, 0), "Swing", 0.4, sx > 0 and 0 or PI)
	end
	for i = 1, 3 do
		local a = math.rad(i * 120)
		local shard = c:part("Shard", "Block", V(0.55, 0.85, 0.55), c:cf(math.cos(a) * 2.1, 3.0 + (i % 2) * 0.5 - 0.25, math.sin(a) * 2.1, 30, 45, 0), tint(rock, 0.15), { free = true })
		c:motor(body, shard, c:cf(0, 3.0, 0), "Orbit", 1.5, i * 2.1)
	end
	c.crownAt = { 0, 4.05, 0.1, 1.1 }
end

-- Bird: flapping wings when flying; walks on long legs with folded wings when not (Roc).
B.Flyer = function(c)
	local fly = c.e.Flying == true
	local legH = fly and 0 or 1.3
	local y0 = 1.6 + legH
	c:begin(y0, 1.6)
	c.rig = fly and "Fly" or "Walk"
	c.stride = 4
	local f = c.base
	local orange = Color3.fromRGB(255, 170, 40)
	c:makeBody("Egg", V(1.9, 1.7, 2.6), c:cf(0, y0, 0.2), f, 0)
	local body = c.body
	c:part("Belly", "Egg", V(1.5, 1.3, 1.8), c:cf(0, y0 - 0.25, -0.3), tint(f, 0.55))
	local head = c:part("Head", "Egg", V(1.5, 1.4, 1.4), c:cf(0, y0 + 0.95, -1.0), f)
	c:part("Beak", "Block", V(0.55, 0.55, 0.9), c:cf(0, y0 + 0.75, -1.85, 0, 0, 45), orange, { to = head })
	if not c.boss then
		c:part("Crest", "Block", V(0.22, 0.8, 0.9), c:cf(0, y0 + 1.75, -0.85, 30, 0, 0), shade(f, 0.35), { to = head })
	end
	c:part("Tail", "Block", V(1.0, 0.2, 1.3), c:cf(0, y0 + 0.15, 1.75, -15, 0, 0), shade(f, 0.3))
	for _, sx in ipairs(SIDES) do
		c:eye(sx * 0.42, y0 + 1.1, -1.55, 0.7, head)
		local wing = c:limb("Wing", "Block", V(2.4, 0.25, 1.4), c:cf(sx * 2.0, y0 + 0.35, 0.2), shade(f, 0.15), body, c:cf(sx * 0.85, y0 + 0.35, 0.2), "Flap", fly and 0.6 or 0.18, 0, nil, { Dir = sx, Freq = fly and 9 or 2.5 })
		c:part("WingTip", "Block", V(1.2, 0.22, 1.0), c:cf(sx * 3.7, y0 + 0.35, 0.4), shade(f, 0.4), { to = wing })
		if fly then
			c:part("Foot", "Block", V(0.3, 0.35, 0.5), c:cf(sx * 0.4, y0 - 0.95, 0.3), orange)
		else
			local leg = c:limb("Leg", "Block", V(0.25, 2.0, 0.25), c:cf(sx * 0.45, 1.0, 0.1), orange, c.root, c:cf(sx * 0.45, 2.0, 0.1), "Swing", 0.6, sx > 0 and 0 or PI)
			c:part("Foot", "Block", V(0.6, 0.15, 0.75), c:cf(sx * 0.45, 0.08, -0.1), orange, { to = leg })
		end
	end
	c.crownAt = { 0, y0 + 1.6, -1.0, 0.9, head }
end

-- Bat: big ears, leathery flapping wings.
B.Bat = function(c)
	c:begin(3.0, 1.6)
	c.rig = c.e.Flying and "Fly" or "Float"
	local fur = c.base
	local body = c:makeBody("Egg", V(1.8, 1.9, 1.6), c:cf(0, 3.0, 0), fur, 3.0)
	c:part("Belly", "Egg", V(1.2, 0.8, 0.6), c:cf(0, 2.45, -0.55), tint(fur, 0.3))
	for _, sx in ipairs(SIDES) do
		c:part("Ear", "Block", V(0.7, 0.7, 0.2), c:cf(sx * 0.5, 4.0, 0, 0, 0, 45), fur)
		c:part("EarIn", "Block", V(0.4, 0.4, 0.1), c:cf(sx * 0.5, 3.95, -0.12, 0, 0, 45), Color3.fromRGB(255, 150, 190))
		c:eye(sx * 0.4, 3.35, -0.66, 0.7)
		c:part("Fang", "Block", V(0.14, 0.26, 0.1), c:cf(sx * 0.16, 2.95, -0.8), WHITE)
		local wing = c:limb("Wing", "Block", V(2.6, 0.15, 1.6), c:cf(sx * 2.1, 3.2, 0.1), shade(fur, 0.25), body, c:cf(sx * 0.85, 3.2, 0.1), "Flap", 0.7, 0, nil, { Dir = sx, Freq = 11 })
		c:part("WingBone", "Block", V(2.7, 0.25, 0.22), c:cf(sx * 2.1, 3.25, -0.68), shade(fur, 0.55), { to = wing })
		c:part("Foot", "Block", V(0.25, 0.35, 0.25), c:cf(sx * 0.35, 2.0, 0.1), shade(fur, 0.5))
	end
	c.crownAt = { 0, 3.95, 0, 0.9 }
end

-- Walking cactus with a flower.
B.Cactus = function(c)
	c:begin(2.2, 1.3)
	local g = c.base
	local body = c:makeBody("Egg", V(2.0, 3.2, 2.0), c:cf(0, 2.4, 0), g, 0)
	c:part("Flower", "Ball", V(0.9, 0.9, 0.9), c:cf(0, 4.05, 0), Color3.fromRGB(255, 110, 170))
	c:part("Pistil", "Ball", V(0.45, 0.45, 0.45), c:cf(0, 4.42, -0.1), Color3.fromRGB(255, 225, 80))
	c:part("Mouth", "Egg", V(0.55, 0.35, 0.2), c:cf(0, 2.5, -0.98), INK)
	for _, sx in ipairs(SIDES) do
		c:part("Rib", "Egg", V(0.22, 3.1, 2.05), c:cf(sx * 0.5, 2.4, 0), shade(g, 0.25))
		c:eye(sx * 0.42, 3.1, -0.9, 0.85)
		local arm = c:limb("Arm", "Egg", V(1.2, 0.6, 0.6), c:cf(sx * 1.3, 2.4, 0), g, body, c:cf(sx * 0.9, 2.4, 0), "Swing", 0.35, sx > 0 and 0 or PI)
		c:part("ArmUp", "Egg", V(0.6, 1.3, 0.6), c:cf(sx * 1.8, 2.9, 0), g, { to = arm })
		c:limb("Foot", "Egg", V(0.8, 0.7, 1.0), c:cf(sx * 0.5, 0.35, 0), Color3.fromRGB(205, 120, 70), c.root, c:cf(sx * 0.5, 0.8, 0), "Swing", 0.5, sx > 0 and PI or 0)
	end
	c.crownAt = { 0, 4.0, 0, 1.0 }
end

-- Walking mushroom (spotted cap = Body).
B.Mushroom = function(c)
	c:begin(1.8, 1.6)
	local cap = c.base
	local stem = Color3.fromRGB(245, 235, 210)
	c:makeBody("Egg", V(3.6, 1.8, 3.6), c:cf(0, 3.4, 0), cap, 0)
	c:part("Gills", "Cylinder", V(0.2, 3.0, 3.0), c:cf(0, 2.6, 0, 0, 0, 90), shade(cap, 0.35))
	c:part("Stem", "Egg", V(2.0, 2.4, 1.9), c:cf(0, 1.6, 0), stem)
	for _, p in ipairs({ { 0, 4.28, 0.2, 0, 0 }, { 1.1, 4.0, -0.6, -15, -30 }, { -1.0, 4.0, 0.7, 15, 30 }, { -0.4, 3.95, -1.2, -35, 0 } }) do
		c:part("Spot", "Egg", V(0.7, 0.25, 0.7), c:cf(p[1], p[2], p[3], p[4], 0, p[5]), WHITE)
	end
	c:part("Mouth", "Egg", V(0.5, 0.25, 0.15), c:cf(0, 1.35, -0.92), INK)
	for _, sx in ipairs(SIDES) do
		c:eye(sx * 0.45, 1.9, -0.82, 0.8)
		c:limb("Foot", "Egg", V(0.8, 0.6, 1.0), c:cf(sx * 0.55, 0.3, 0), shade(stem, 0.15), c.root, c:cf(sx * 0.55, 0.7, 0), "Swing", 0.5, sx > 0 and PI or 0)
	end
	c.crownAt = { 0, 4.25, 0, 1.2 }
end

------------------------------------------------------------------ assembly
local function pickLook(enemy)
	local look = enemy.Look
	if look and B[look] then
		return look
	end
	if enemy.Flying then
		return "Flyer"
	end
	if enemy.IsBoss then
		return "Golem"
	end
	return "Biped"
end

local function healthBar(c, top)
	local boss = c.boss
	local gui = Instance.new("BillboardGui")
	gui.Name = "HealthBar"
	local w = boss and (5 + 1.2 * c.s) or math.max(3, 2.4 + 1.3 * c.s)
	gui.Size = UDim2.fromScale(w, boss and 0.9 or 0.5)
	gui.StudsOffsetWorldSpace = V(0, top + (boss and 2 or 1.2), 0)
	gui.AlwaysOnTop = true
	gui.LightInfluence = 0
	gui.MaxDistance = boss and 400 or 150
	gui.Adornee = c.root
	local back = Instance.new("Frame")
	back.Name = "Back"
	back.Size = UDim2.fromScale(1, 1)
	back.BackgroundColor3 = Color3.fromRGB(24, 20, 34)
	back.BorderSizePixel = 0
	back.Parent = gui
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0.5, 0)
	corner.Parent = back
	local stroke = Instance.new("UIStroke")
	stroke.Color = Color3.fromRGB(12, 10, 18)
	stroke.Thickness = boss and 2 or 1.5
	stroke.Parent = back
	local fill = Instance.new("Frame")
	fill.Name = "Fill"
	fill.Size = UDim2.fromScale(1, 1)
	fill.BackgroundColor3 = boss and Color3.fromRGB(255, 70, 85) or Color3.fromRGB(110, 235, 90)
	fill.BorderSizePixel = 0
	fill.Parent = back
	local fc = Instance.new("UICorner")
	fc.CornerRadius = UDim.new(0.5, 0)
	fc.Parent = fill
	local grad = Instance.new("UIGradient")
	grad.Rotation = 90
	grad.Color = ColorSequence.new(Color3.new(1, 1, 1), Color3.fromRGB(170, 170, 170))
	grad.Parent = fill
	gui.Parent = c.root
end

------------------------------------------------------------------ monster kit (user request 2026-12-14)
-- enemy.Kit names a prepared model in ServerStorage.MonsterKit (Creator Store "cube3D" family, see
-- docs/design-review/monsters). A kit is stored at enemy Size 1, feet at y = 0, facing -Z, scripts stripped.
-- Kits are made by MapTools.MonsterKitPrep. Kit attributes:
--   Rig = "R15": bones joined by R15-named Motor6Ds under a HumanoidRootPart (no Humanoid). Every joint has the
--         procedural Anim attributes; with Clips = true (and an AnimationController > Animator) clients near the
--         camera play Anim_Walk / Anim_Run / Anim_Idle / Anim_Attack / Anim_Attack2 instead.
--   Rig = "Parts": one "Body" part with the rest welded to it; the whole monster moves with the body pose.
--   RigKind = Walk / Hop / Fly / Float / Slither (procedural body pose), Bob, Stride (studs per step at Size 1),
--   WalkRef / RunRef (studs/s at which the walk / run clip plays at speed 1, at Size 1), Puff (death poof colour),
--   Glow (boss light colour), Crown + CrownOn (boss crown position).
local KitFolder = game:GetService("ServerStorage"):FindFirstChild("MonsterKit")

local function kitOf(enemy)
	local id = enemy.Kit
	return id and KitFolder and KitFolder:FindFirstChild(id) or nil
end

local function quiet(p)
	p.Anchored = false
	p.CanCollide = false
	p.CanTouch = false
	p.CanQuery = false
	p.Massless = true
end

local function buildKit(enemy, kit)
	local c = setmetatable({}, Ctx)
	c.e = enemy
	c.s = enemy.Size or 1
	c.boss = enemy.IsBoss == true
	c.base = vivid(enemy.Color or Color3.fromRGB(200, 200, 200))
	c.eyeGlow = kit:GetAttribute("Glow") or Color3.fromRGB(255, 80, 60)
	c.model = Instance.new("Model")
	c.model.Name = enemy.Id
	c.model.ModelStreamingMode = Enum.ModelStreamingMode.Atomic
	local s = c.s
	local rig = kit:GetAttribute("Rig") or "Parts"

	local inner = kit:Clone()
	inner.Name = "Monster"
	for _, d in ipairs(inner:GetDescendants()) do
		if d:IsA("BaseScript") or d:IsA("Humanoid") then
			d:Destroy()
		end
	end
	if s ~= 1 then
		inner:ScaleTo(inner:GetScale() * s)
	end
	local bcf, size = inner:GetBoundingBox()
	local flying = enemy.Flying == true
	local rootH = flying and (8 + 2 * s) or size.Y / 2
	-- centre the monster on the Root; ground monsters stand with their feet at y = 0
	inner:PivotTo(CFrame.new(-bcf.X, rootH - bcf.Y, -bcf.Z) * inner:GetPivot())
	-- a horde is up to 300 monsters of ~55 parts: only parts at least a fifth of the monster's height cast a
	-- shadow (7-20 per monster instead of 55), bosses keep them all
	local shadowMin = 0.2 * size.Y
	for _, d in ipairs(inner:GetDescendants()) do
		if d:IsA("BasePart") then
			quiet(d)
			d.CastShadow = size.Y > 3 and (c.boss or math.max(d.Size.X, d.Size.Y, d.Size.Z) >= shadowMin)
		end
	end

	-- Root (anchored, moved by EnemyService) and Body (aim target + death poof colour)
	c.root = Instance.new("Part")
	local root = c.root
	root.Name = "Root"
	root.Size = V(2, 2, 2) * s
	root.CFrame = CFrame.new(0, rootH, 0)
	root.Transparency = 1
	root.Anchored = true
	root.CanCollide, root.CanTouch, root.CanQuery, root.CastShadow = false, false, false, false
	root.Parent = c.model
	c.model.PrimaryPart = root

	local body
	if rig == "R15" then
		body = Instance.new("Part")
		body.Name = "Body"
		body.Size = V(size.X * 0.7, size.Y * 0.85, size.Z * 0.7)
		body.CFrame = CFrame.new(0, rootH, 0)
		body.Transparency = 1
		body.Color = kit:GetAttribute("Puff") or c.base
		quiet(body)
		body.CanQuery = true
		body.Parent = c.model
		local w = Instance.new("WeldConstraint")
		w.Part0, w.Part1 = root, body
		w.Parent = body
		local hrp = inner:FindFirstChild("HumanoidRootPart")
		if hrp then
			hrp.Transparency = 1
			local w2 = Instance.new("WeldConstraint")
			w2.Part0, w2.Part1 = root, hrp
			w2.Parent = hrp
		end
		c.rig = kit:GetAttribute("RigKind") or (flying and "Fly" or "Walk")
	else
		body = inner:FindFirstChild("Body")
		assert(body, "MonsterKit " .. kit.Name .. " has no Body part")
		body.CanQuery = true
		body.CastShadow = true
		c.body = body
		c:motor(root, body, CFrame.new(0, (flying and rootH or 0), 0), "Body", kit:GetAttribute("Bob") or 0.18)
		c.rig = kit:GetAttribute("RigKind") or (flying and "Fly" or "Walk")
	end
	c.body = body
	inner.Parent = c.model
	c.radius = math.max(size.X, size.Z) / 2 / s

	if c.boss then
		c:bossFx()
		local crown = kit:GetAttribute("Crown")
		if crown and kit:GetAttribute("CrownOn") then
			c:crown(crown.X, crown.Y + rootH / s, crown.Z, kit:GetAttribute("CrownSize") or 1)
		end
	end

	local model = c.model
	local mcf, msize = model:GetBoundingBox()
	healthBar(c, mcf.Position.Y + msize.Y / 2 - rootH)
	model:SetAttribute("EnemyId", enemy.Id)
	model:SetAttribute("IsBoss", c.boss)
	model:SetAttribute("Look", "Kit:" .. kit.Name)
	model:SetAttribute("Rig", c.rig)
	model:SetAttribute("Clips", rig == "R15" and kit:GetAttribute("Clips") == true)
	model:SetAttribute("Heavy", c.boss)
	model:SetAttribute("Squash", kit:GetAttribute("Squash") == true)
	model:SetAttribute("Stride", (kit:GetAttribute("Stride") or 5))
	model:SetAttribute("PartCount", #model:GetDescendants())
	model:SetAttribute("Scale", s)
	model:SetAttribute("RootHeight", rootH)
	model:SetAttribute("Radius", c.radius * s)
	-- R15 clips for the client (EnemyAnimController); WalkRef grows with size so big monsters take big steps
	for _, k in ipairs({ "Walk", "Run", "Idle", "Attack", "Attack2" }) do
		local id = kit:GetAttribute("Anim_" .. k)
		if id then model:SetAttribute("Anim_" .. k, id) end
	end
	model:SetAttribute("WalkRef", (kit:GetAttribute("WalkRef") or 10) * s)
	model:SetAttribute("RunRef", (kit:GetAttribute("RunRef") or (kit:GetAttribute("WalkRef") or 10) * 2.4) * s)
	return model
end

local function build(enemy)
	local kit = kitOf(enemy)
	if kit then
		local ok, res = pcall(buildKit, enemy, kit)
		if ok then return res end
		warn("[EnemyModels] kit " .. kit.Name .. " for " .. enemy.Id .. " failed, using the built model: " .. tostring(res))
	end
	local c = setmetatable({}, Ctx)
	c.e = enemy
	c.s = enemy.Size or 1
	c.boss = enemy.IsBoss == true
	c.base = vivid(enemy.Color or Color3.fromRGB(200, 200, 200))
	c.eyeGlow = Color3.fromRGB(255, 80, 60)
	c.rig = "Walk"
	c.stride = 5
	c.count = 0
	c.model = Instance.new("Model")
	c.model.Name = enemy.Id
	c.model.ModelStreamingMode = Enum.ModelStreamingMode.Atomic
	c.look = pickLook(enemy)
	B[c.look](c)
	if c.boss then
		if c.crownAt and not c.noCrown then
			local a = c.crownAt
			c:crown(a[1], a[2], a[3], a[4], a[5])
		end
		c:bossFx()
	end

	local model = c.model
	local rootH = enemy.Flying and (8 + 2 * c.s) or c.h * c.s
	local cf, size = model:GetBoundingBox()
	healthBar(c, cf.Position.Y + size.Y / 2 - c.root.Position.Y)
	model:SetAttribute("EnemyId", enemy.Id)
	model:SetAttribute("IsBoss", c.boss)
	model:SetAttribute("Look", c.look)
	model:SetAttribute("Rig", c.rig)
	model:SetAttribute("Heavy", c.boss)
	model:SetAttribute("Squash", c.squash == true)
	model:SetAttribute("Stride", c.stride)
	model:SetAttribute("Scale", c.s)
	model:SetAttribute("RootHeight", rootH)
	model:SetAttribute("Radius", c.radius * c.s)
	model:SetAttribute("PartCount", c.count)
	return model
end

-- A bigger copy of a monster (an elite, a BRUTES wave, a split into itself) is a copy of its Data.Enemies entry with
-- its own Size and TemplateKey (Id .. "@" .. size): its template is cached under that key, while the model's name and
-- EnemyId stay the real id (Services.MonsterPowers).
local function template(enemy)
	local key = enemy.TemplateKey or enemy.Id
	local t = templates[key]
	if not t then
		t = build(enemy)
		templates[key] = t
	end
	return t
end

-- Height of Root above the ground (flyers hover 8 + 2*Size up).
function EnemyModels.RootHeight(enemy)
	return template(enemy):GetAttribute("RootHeight")
end

-- Horizontal radius of the body, used to stop at the Core's edge.
function EnemyModels.Radius(enemy)
	return template(enemy):GetAttribute("Radius")
end

function EnemyModels.LookOf(enemy)
	local kit = kitOf(enemy)
	if kit then return "Kit:" .. kit.Name end
	return pickLook(enemy)
end

function EnemyModels.Create(enemy)
	return template(enemy):Clone()
end

return EnemyModels
