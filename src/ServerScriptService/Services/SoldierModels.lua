-- SoldierModels: the little soldiers a Barracks trains (Data.Barracks, Services.BarracksService). Chunky blocky
-- figures in the voxel monsters' proportions (big head, short body, stubby legs), dressed by the barracks' tier:
--   Militia   (Common, Uncommon)    linen tunic in the tier colour, iron kettle hat, spear
--   Footman   (Rare, Epic)          mail shirt, tabard in the tier colour, nasal helm, sword and square shield
--   Knight    (Legendary, Mythic)   steel plate, tabard, great helm with a plume, longsword and heater shield
--   Paladin   (Divine, Celestial)   white and gold plate, cape in the tier colour, winged helm, warhammer
--   Champion  (Cosmic, Infinite)    deep indigo or violet crystal plate with glowing seams, horned helm, glowing visor, greatsword
-- Templates are built once per item and mutation, then cloned. At most 20 parts each (performance: every soldier
-- is a moving model; CLAUDE.md Notes).
--
-- Contract (BarracksService, SoldierController rely on it):
--  * model.PrimaryPart = "Root": invisible, anchored, at hip height (attribute RootHeight) above the ground; the
--    server moves it with BulkMoveTo (front = -Z). Every other part is unanchored, massless, CanCollide / CanTouch /
--    CanQuery off, and hangs off the Root through Motor6D joints and WeldConstraints.
--  * Motor6D joints (SoldierController animates their Transform, never C0): HipL, HipR (Root -> legs), Waist
--    (Root -> Body), ShoulderL, ShoulderR (Body -> arms), Wrist (ArmR -> the weapon's grip, shaft or haft: the
--    weapon's other parts are welded to that one, so a swing can turn the weapon in the fist). The shield is welded
--    to ArmL. Every pivot is lined up with the model's axes (Util.SoldierPoses: + about X swings forward / tips back).
--  * "Body" is the main part (death puff reads Body.Color).
--  * Model attributes: Look, Scale, RootHeight, Radius, Attack ("Thrust" | "Chop" | "Smash" | "Sweep").
-- Builders work in ground space: ground at y = 0, front = -Z, units x Scale.

local RS = game:GetService("ReplicatedStorage")
local Data = RS:WaitForChild("Shared"):WaitForChild("Data")
local Rarities = require(Data:WaitForChild("Rarities"))
local Mutations = require(Data:WaitForChild("Mutations"))
local Barracks = require(Data:WaitForChild("Barracks"))

local SoldierModels = {}
local templates = {}

local V3, CF, ANG, RAD = Vector3.new, CFrame.new, CFrame.Angles, math.rad
local MAT = Enum.Material
local SP, METAL, NEON, FABRIC = MAT.SmoothPlastic, MAT.Metal, MAT.Neon, MAT.Fabric

local SKIN = Color3.fromRGB(238, 196, 156)
local INK = Color3.fromRGB(30, 24, 36)
local LEATHER = Color3.fromRGB(96, 62, 40)
local WOODC = Color3.fromRGB(138, 96, 58)
local IRON = Color3.fromRGB(96, 100, 112)
local STEEL = Color3.fromRGB(196, 204, 218)
local MAIL = Color3.fromRGB(128, 134, 146)
local GOLD = Color3.fromRGB(255, 196, 64)
local WHITEPLATE = Color3.fromRGB(240, 238, 230)
local RAINBOW = {
	Color3.fromRGB(255, 90, 90), Color3.fromRGB(255, 200, 70), Color3.fromRGB(110, 255, 130),
	Color3.fromRGB(80, 200, 255), Color3.fromRGB(190, 100, 255),
}

local function shade(c, k) return c:Lerp(Color3.new(0, 0, 0), k) end
local function tint(c, k) return c:Lerp(Color3.new(1, 1, 1), k) end

-- The cloth colour of a tier: Common is a warm linen (its grey reads as nothing on cloth), the rest their tier colour.
local function clothOf(r)
	if (r.Order or 1) <= 1 then return Color3.fromRGB(226, 214, 186) end
	if r.Rainbow then return RAINBOW[5] end
	return r.Color
end

------------------------------------------------------------------ build context
local Ctx = {}
Ctx.__index = Ctx

local function newCtx(scale)
	local model = Instance.new("Model")
	return setmetatable({ s = scale, model = model, count = 0 }, Ctx)
end

function Ctx:cf(x, y, z, rx, ry, rz)
	local s = self.s
	return CF(x * s, y * s, z * s) * ANG(RAD(rx or 0), RAD(ry or 0), RAD(rz or 0))
end

-- shape: "Block" (default), "Wedge", "Cylinder" (axis X), "Ball". opt: to (weld target), free (no weld), mat, shadow
function Ctx:part(name, size, cf, color, opt)
	opt = opt or {}
	local p
	if opt.shape == "Wedge" then
		p = Instance.new("WedgePart")
	else
		p = Instance.new("Part")
		if opt.shape == "Cylinder" then p.Shape = Enum.PartType.Cylinder end
		if opt.shape == "Ball" then p.Shape = Enum.PartType.Ball end
	end
	p.Name = name
	p.Size = size * self.s
	p.CFrame = cf
	p.Color = color
	p.Material = opt.mat or SP
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.Anchored = false
	p.CanCollide = false
	p.CanTouch = false
	p.CanQuery = false
	p.Massless = true
	p.CastShadow = opt.shadow == true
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

function Ctx:motor(name, p0, p1, pivot)
	local m = Instance.new("Motor6D")
	m.Name = name
	m.Part0 = p0
	m.Part1 = p1
	m.C0 = p0.CFrame:ToObjectSpace(pivot)
	m.C1 = p1.CFrame:ToObjectSpace(pivot)
	m.Parent = p1
	return m
end

------------------------------------------------------------------ the shared skeleton
-- Root at the hips; legs, body, head and arms. Returns the parts so looks can dress them.
local HIP = 1.15
local function skeleton(c, o)
	local root = Instance.new("Part")
	root.Name = "Root"
	root.Size = V3(1.2, 1.2, 1.2) * c.s
	root.CFrame = c:cf(0, HIP, 0)
	root.Transparency = 1
	root.Anchored = true
	root.CanCollide = false
	root.CanTouch = false
	root.CanQuery = false
	root.CastShadow = false
	root.Parent = c.model
	c.model.PrimaryPart = root
	c.root = root
	local legs = {}
	for i, sx in ipairs({ -1, 1 }) do
		local leg = c:part(sx < 0 and "LegL" or "LegR", V3(0.62, 1.15, 0.72), c:cf(sx * 0.36, 0.575, 0), o.Legs, { free = true, mat = o.LegMat })
		c:motor(sx < 0 and "HipL" or "HipR", root, leg, c:cf(sx * 0.36, HIP - 0.05, 0))
		if o.Boots then
			c:part("Boot", V3(0.7, 0.42, 0.84), c:cf(sx * 0.36, 0.21, -0.05), o.Boots, { to = leg, mat = o.BootMat })
		end
		legs[i] = leg
	end
	local body = c:part("Body", V3(1.5, 1.3, 0.96), c:cf(0, HIP + 0.65, 0), o.Body, { free = true, mat = o.BodyMat, shadow = true })
	c:motor("Waist", root, body, c:cf(0, HIP, 0))
	c.body = body
	local arms = {}
	for i, sx in ipairs({ -1, 1 }) do
		local arm = c:part(sx < 0 and "ArmL" or "ArmR", V3(0.5, 1.15, 0.56), c:cf(sx * 1.01, HIP + 0.7, 0), o.Arms, { free = true, mat = o.ArmMat })
		c:motor(sx < 0 and "ShoulderL" or "ShoulderR", body, arm, c:cf(sx * 1.0, HIP + 1.17, 0))
		arms[i] = arm
	end
	return root, body, legs, arms
end

-- a face: two dark eyes on the head's front
local function face(c, head, y)
	for _, sx in ipairs({ -1, 1 }) do
		c:part(sx < 0 and "EyeL" or "EyeR", V3(0.17, 0.26, 0.06), c:cf(sx * 0.26, y, -0.56), INK, { to = head })
	end
end

------------------------------------------------------------------ weapons
local HAND_Y = HIP + 0.22 -- the fist, at the bottom of the arm

-- the weapon's first part hangs off the right arm through the Wrist joint at the fist (the other parts weld to it)
local function wrist(c, arm, part)
	c:motor("Wrist", arm, part, c:cf(1.01, HAND_Y, -0.08))
end

-- a sword in the right fist, held up and a little forward (standing guard); returns the blade
local function sword(c, arm, len, bladeCol, opt)
	opt = opt or {}
	local tilt = opt.tilt or 64
	local base = c:cf(1.01, HAND_Y, -0.08, tilt, 0, 0)
	local grip = c:part("Grip", V3(0.3, 0.3, 0.7), base * CF(0, 0, 0.14 * c.s), opt.grip or LEATHER, { free = true })
	wrist(c, arm, grip)
	c:part("Guard", V3(opt.guardW or 1.1, 0.3, 0.3), base * CF(0, 0, -0.3 * c.s), opt.guard or GOLD, { to = grip, mat = METAL })
	local blade = c:part("Blade", V3(opt.bladeW or 0.44, opt.bladeT or 0.2, len), base * CF(0, 0, (-0.44 - len / 2) * c.s), bladeCol,
		{ to = grip, mat = opt.bladeMat or METAL })
	return blade
end

-- a shield strapped to the outside of the left arm, its face turned to the front-left (so the tabard still shows)
local function shieldAt(c, arm, size, color, y)
	return c:part("Shield", size, c:cf(-1.42, y or (HIP + 0.85), -0.18, 0, 45, 0), color, { to = arm })
end

------------------------------------------------------------------ looks
local LOOK = {}

-- Militia: linen tunic in the tier colour, leather belt, a steel kettle helm, a spear held upright
LOOK.Militia = function(c, r, cloth)
	local o = {
		Legs = Color3.fromRGB(112, 84, 60), Boots = shade(LEATHER, 0.15), Body = cloth, BodyMat = FABRIC, Arms = shade(cloth, 0.06),
		ArmMat = FABRIC,
	}
	local _, body, _, arms = skeleton(c, o)
	c:part("Belt", V3(1.56, 0.26, 1.02), c:cf(0, HIP + 0.22, 0), LEATHER)
	local head = c:part("Head", V3(1.2, 1.1, 1.1), c:cf(0, HIP + 1.3 + 0.55, 0), SKIN)
	face(c, head, HIP + 1.85)
	local helmCol = Color3.fromRGB(150, 156, 168)
	-- a round steel dome on a wide brim (a kettle helm); the brim sits on the top edge of the head and hides its corners
	c:part("HelmBrim", V3(1.66, 0.12, 1.56), c:cf(0, HIP + 2.36, 0), shade(helmCol, 0.12), { to = head, mat = METAL })
	c:part("Helm", V3(1.36, 1.36, 1.36), c:cf(0, HIP + 2.36, 0), helmCol, { to = head, mat = METAL, shape = "Ball" })
	-- spear: upright in the right fist, its butt near the ground, the head well above the helm
	local arm = arms[2]
	local base = c:cf(1.01, HAND_Y, -0.06, 78, 0, 0)
	local shaft = c:part("Shaft", V3(0.26, 0.26, 5.4), base * CF(0, 0, -1.5 * c.s), WOODC, { free = true })
	wrist(c, arm, shaft)
	c:part("Tip", V3(0.5, 0.2, 0.95), base * CF(0, 0, -4.55 * c.s), STEEL, { to = shaft, mat = METAL })
	return { Attack = "Thrust", Radius = 1.0 }
end

-- Footman: mail shirt, tabard, nasal helm, sword and a square shield
LOOK.Footman = function(c, r, cloth)
	local o = { Legs = Color3.fromRGB(70, 62, 66), Boots = LEATHER, Body = MAIL, BodyMat = METAL, Arms = MAIL, ArmMat = METAL }
	local _, body, _, arms = skeleton(c, o)
	c:part("Tabard", V3(1.0, 1.34, 0.12), c:cf(0, HIP + 0.55, -0.5), cloth, { mat = FABRIC })
	c:part("Belt", V3(1.56, 0.24, 1.02), c:cf(0, HIP + 0.3, 0), LEATHER)
	local head = c:part("Head", V3(1.2, 1.1, 1.1), c:cf(0, HIP + 1.85, 0), SKIN)
	face(c, head, HIP + 1.82)
	c:part("Helm", V3(1.3, 0.62, 1.22), c:cf(0, HIP + 2.36, 0), STEEL, { to = head, mat = METAL })
	c:part("Nasal", V3(0.16, 0.5, 0.1), c:cf(0, HIP + 1.98, -0.6), STEEL, { to = head, mat = METAL })
	sword(c, arms[2], 2.0, STEEL, { guard = IRON })
	local sh = shieldAt(c, arms[1], V3(1.3, 1.4, 0.22), cloth)
	c:part("Boss", V3(0.46, 0.46, 0.2), sh.CFrame * CF(0, 0, -0.17 * c.s), IRON, { to = arms[1], mat = METAL })
	return { Attack = "Chop", Radius = 1.05 }
end

-- Knight: steel plate, tabard, great helm with plume, longsword and heater shield
LOOK.Knight = function(c, r, cloth)
	local o = { Legs = STEEL, LegMat = METAL, Boots = shade(STEEL, 0.35), BootMat = METAL, Body = STEEL, BodyMat = METAL, Arms = STEEL, ArmMat = METAL }
	local _, body, _, arms = skeleton(c, o)
	c:part("Tabard", V3(1.02, 1.36, 0.12), c:cf(0, HIP + 0.55, -0.5), cloth, { mat = FABRIC })
	local helm = c:part("Helm", V3(1.3, 1.22, 1.22), c:cf(0, HIP + 1.91, 0), STEEL, { mat = METAL })
	c:part("Visor", V3(0.98, 0.16, 0.06), c:cf(0, HIP + 1.98, -0.62), INK, { to = helm })
	c:part("Plume", V3(0.3, 0.62, 1.15), c:cf(0, HIP + 2.78, 0.12, -12, 0, 0), cloth, { to = helm, mat = FABRIC })
	for i, sx in ipairs({ -1, 1 }) do
		c:part(sx < 0 and "PauldronL" or "PauldronR", V3(0.72, 0.4, 0.78), c:cf(sx * 1.03, HIP + 1.33, 0, 0, 0, -sx * 14), STEEL,
			{ to = arms[i], mat = METAL })
	end
	sword(c, arms[2], 2.6, STEEL, { guard = GOLD, guardW = 1.25 })
	-- heater shield: the tier colour, a pointed bottom (a block turned 45 degrees under it) and a bar down its middle
	local arm = arms[1]
	local sh = shieldAt(c, arm, V3(1.34, 1.2, 0.22), cloth, HIP + 1.0)
	c:part("ShieldTip", V3(0.95, 0.95, 0.21), sh.CFrame * CF(0, -0.6 * c.s, 0) * ANG(0, 0, RAD(45)), cloth, { to = arm })
	c:part("ShieldMark", V3(0.3, 1.05, 0.06), sh.CFrame * CF(0, -0.12 * c.s, -0.13 * c.s), (r.Order or 1) >= 6 and GOLD or WHITEPLATE,
		{ to = arm, mat = (r.Order or 1) >= 6 and METAL or SP })
	return { Attack = "Chop", Radius = 1.1 }
end

-- Paladin: white and gold plate, a tabard and cape in the tier colour, winged helm, warhammer
LOOK.Paladin = function(c, r, cloth)
	local o = { Legs = WHITEPLATE, LegMat = METAL, Boots = GOLD, BootMat = METAL, Body = WHITEPLATE, BodyMat = METAL, Arms = WHITEPLATE, ArmMat = METAL }
	local _, body, _, arms = skeleton(c, o)
	local glow = (r.Order or 1) >= 8
	c:part("Tabard", V3(0.9, 1.3, 0.12), c:cf(0, HIP + 0.6, -0.5), cloth, { mat = FABRIC })
	c:part("Belt", V3(1.56, 0.28, 1.02), c:cf(0, HIP + 0.3, 0), GOLD, { mat = METAL })
	c:part("Cape", V3(1.45, 2.0, 0.14), c:cf(0, HIP + 0.4, 0.56, 8, 0, 0), cloth, { mat = FABRIC })
	local helm = c:part("Helm", V3(1.3, 1.22, 1.22), c:cf(0, HIP + 1.91, 0), WHITEPLATE, { mat = METAL })
	c:part("Visor", V3(0.98, 0.16, 0.06), c:cf(0, HIP + 1.98, -0.62), glow and tint(cloth, 0.3) or INK, { to = helm, mat = glow and NEON or SP })
	for _, sx in ipairs({ -1, 1 }) do
		-- gold wings on the helm's sides, swept back
		c:part(sx < 0 and "WingL" or "WingR", V3(0.16, 0.9, 0.95), c:cf(sx * 0.74, HIP + 2.35, 0.3, -25, 0, -sx * 18), GOLD,
			{ to = helm, mat = METAL, shape = "Wedge" })
	end
	for i, sx in ipairs({ -1, 1 }) do
		c:part(sx < 0 and "PauldronL" or "PauldronR", V3(0.78, 0.44, 0.82), c:cf(sx * 1.04, HIP + 1.34, 0, 0, 0, -sx * 14), GOLD,
			{ to = arms[i], mat = METAL })
	end
	-- warhammer: upright, a long haft, a big gold head across the top, a band in the tier colour round it
	local arm = arms[2]
	local base = c:cf(1.01, HAND_Y, -0.06, 74, 0, 0)
	local haft = c:part("Haft", V3(0.26, 0.26, 3.6), base * CF(0, 0, -1.0 * c.s), shade(WOODC, 0.2), { free = true })
	wrist(c, arm, haft)
	local headPart = c:part("HammerHead", V3(0.86, 1.45, 0.86), base * CF(0, 0, -2.75 * c.s), GOLD, { to = haft, mat = METAL })
	c:part("HammerBand", V3(0.92, 0.34, 0.92), headPart.CFrame, glow and tint(cloth, 0.2) or cloth, { to = haft, mat = glow and NEON or SP })
	return { Attack = "Smash", Radius = 1.15 }
end

-- Champion: dark crystal plate with glowing seams, horned helm, glowing visor, a greatsword with a glowing edge
LOOK.Champion = function(c, r, cloth)
	local rainbow = r.Rainbow == true
	local glowCol = rainbow and Color3.fromRGB(255, 255, 255) or tint(cloth, 0.35)
	-- dark but never black: at 40/255 in Metal the plate rendered as a flat black hole in the sun and vanished among
	-- dark monsters (Studio check 2026-12-17), so it is a deep indigo (Cosmic: its deep violet) in SmoothPlastic, which
	-- shows the shapes, with lighter pauldrons
	local dark = rainbow and Color3.fromRGB(90, 80, 142) or shade(cloth, 0.2)
	local o = { Legs = dark, LegMat = SP, Body = dark, BodyMat = SP, Arms = dark, ArmMat = SP }
	local _, body, _, arms = skeleton(c, o)
	-- Infinite (rainbow tier): a cool cyan and violet glow with one gold band, mirrored left and right, so it reads as
	-- one prismatic suit rather than parts in random colours
	c:part("ChestGem", V3(0.5, 0.5, 0.12), c:cf(0, HIP + 0.85, -0.5) * ANG(0, 0, RAD(45)), rainbow and RAINBOW[4] or glowCol, { mat = NEON })
	c:part("Belt", V3(1.56, 0.24, 1.02), c:cf(0, HIP + 0.3, 0), rainbow and RAINBOW[2] or glowCol, { mat = NEON })
	local helm = c:part("Helm", V3(1.3, 1.22, 1.22), c:cf(0, HIP + 1.91, 0), dark, { mat = SP })
	c:part("Visor", V3(1.0, 0.2, 0.06), c:cf(0, HIP + 1.98, -0.62), glowCol, { to = helm, mat = NEON })
	for i, sx in ipairs({ -1, 1 }) do
		c:part(sx < 0 and "HornL" or "HornR", V3(0.24, 0.95, 0.3), c:cf(sx * 0.75, HIP + 2.62, -0.05, 0, 0, -sx * 28), shade(WHITEPLATE, 0.12),
			{ to = helm })
		local pd = c:part(sx < 0 and "PauldronL" or "PauldronR", V3(0.86, 0.5, 0.88), c:cf(sx * 1.06, HIP + 1.36, 0, 0, 0, -sx * 14), tint(dark, 0.18),
			{ to = arms[i], mat = SP })
		c:part(sx < 0 and "CrystalL" or "CrystalR", V3(0.3, 0.8, 0.3), pd.CFrame * CF(sx * 0.12 * c.s, 0.5 * c.s, 0) * ANG(0, RAD(45), RAD(-sx * 18)),
			rainbow and RAINBOW[5] or glowCol, { to = arms[i], mat = NEON })
	end
	-- greatsword over the shoulder: a wide dark blade with a glowing core that shows on both faces
	local blade = sword(c, arms[2], 3.4, tint(dark, 0.22), { guard = glowCol, guardW = 1.45, bladeW = 0.64, bladeT = 0.2, tilt = 60 })
	c:part("Edge", V3(0.22, 0.26, 3.3), blade.CFrame, rainbow and RAINBOW[4] or glowCol, { to = blade, mat = NEON })
	return { Attack = "Sweep", Radius = 1.2 }
end

------------------------------------------------------------------ mutation look (like ItemModels' structures)
local function mutate(model, mutationId)
	local m = mutationId and Mutations.ById[mutationId]
	if not m then return end
	for _, p in ipairs(model:GetDescendants()) do
		if p:IsA("BasePart") and p.Name ~= "Root" and p.Material ~= NEON then
			p.Color = p.Color:Lerp(m.Color, 0.35)
			if m.Id == "Golden" then p.Material = METAL end
		end
	end
	local pe = Instance.new("ParticleEmitter")
	pe.Name = "MutationFx"
	pe.Rate = 3
	pe.Lifetime = NumberRange.new(0.6, 1)
	pe.Speed = NumberRange.new(0.5, 1.2)
	pe.SpreadAngle = Vector2.new(180, 180)
	pe.Size = NumberSequence.new(0.25, 0)
	pe.LightEmission = m.Id == "Shadow" and 0 or 0.8
	pe.Color = ColorSequence.new(m.Color)
	pe.Parent = model.PrimaryPart
end

------------------------------------------------------------------ API
local function build(item, mutationId)
	local b = item.Barracks or {}
	local r = Rarities.ById[item.Rarity] or Rarities.List[1]
	local look = LOOK[b.Look or "Militia"] and (b.Look or "Militia") or "Militia"
	local scale = b.Scale or 1
	local c = newCtx(scale)
	local cloth = clothOf(r)
	local info = LOOK[look](c, r, cloth)
	mutate(c.model, mutationId)
	local m = c.model
	m.Name = "Soldier"
	m:SetAttribute("Look", look)
	m:SetAttribute("Scale", scale)
	m:SetAttribute("RootHeight", HIP * scale)
	m:SetAttribute("Radius", (info.Radius or (Barracks.Fight.Radius or 1.1)) * scale)
	m:SetAttribute("Attack", info.Attack or "Chop")
	m:SetAttribute("Parts", c.count + 1)
	return m
end

-- A fresh soldier for a barracks item (and the placed one's mutation), at the origin (Root at hip height).
function SoldierModels.Create(item, mutationId: string?)
	local key = item.Id .. "|" .. (mutationId or "")
	local t = templates[key]
	if not t then
		t = build(item, mutationId)
		templates[key] = t
	end
	return t:Clone()
end

function SoldierModels.RootHeight(item) return HIP * ((item.Barracks and item.Barracks.Scale) or 1) end

return SoldierModels
