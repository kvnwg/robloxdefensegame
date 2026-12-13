-- ItemModels: procedural chunky low-poly models for turrets, structures and weapon Tools.
-- Look = archetype (turret Projectile / structure Kind / weapon type) + item Color + material
-- style (item.Style, else keywords in Id/Name) + rarity tier decoration (Rarities data colors).
--
-- Contract (PlacementService, PlacementRules, BuildGhost, BuildController, TurretService,
-- FxController, TurretAimController, ShelterService rely on it):
--   * Placed models: invisible PrimaryPart "Hitbox" sized to ItemModels.Size(item), centered on the
--     origin; placing = pivoting the Hitbox center. Only the Hitbox can be queried: every visual part
--     has CanQuery = false (so decor never blocks overlap checks / room snapping) and only structural
--     parts collide.
--   * Turrets: a static base; a "Head" Model whose PrimaryPart "YawPivot" (invisible, upright, facing
--     -Z) sits on the yaw axis; inside it a "Barrel" Model whose PrimaryPart "PitchPivot" sits on the
--     pitch axis. The "Muzzle" Attachment is on YawPivot at the barrel tip (rest pose). Head
--     attributes: NoPitch (bool), PitchBias (degrees). The server never moves the head (it turns the
--     rest-pose muzzle in math and sets AimAt/AimTime); TurretAimController animates it on clients.
--   * Rooms/platforms: Attachments "Slot_Roof_<n>" / "Slot_Wall_<n>" on the Hitbox; WorldCFrame =
--     where a mounted turret's bottom-center sits, upright, LookVector outward.
--   * Lanterns: a Neon part "Lamp" with a PointLight (Range from LightRadius).
--   * Weapons: Tool with a "Handle" part (all other parts welded to it) and a "Muzzle" Attachment.

local Data = script.Parent.Parent:WaitForChild("Data")
local GameConfig = require(Data:WaitForChild("GameConfig"))
local Mutations = require(Data:WaitForChild("Mutations"))
local Rarities = require(Data:WaitForChild("Rarities"))

local ItemModels = {}

local MAT = Enum.Material
local SP = MAT.SmoothPlastic
local V3, CF, ANG, RAD = Vector3.new, CFrame.new, CFrame.Angles, math.rad
local CYL, BALL = Enum.PartType.Cylinder, Enum.PartType.Ball

local WHITE = Color3.new(1, 1, 1)
local GOLD = Color3.fromRGB(255, 198, 64)
local SILVER = Color3.fromRGB(200, 210, 226)
local IRON = Color3.fromRGB(66, 70, 82)
local BLACK = Color3.fromRGB(26, 26, 32)
local WOOD = Color3.fromRGB(122, 82, 48)
local LEATHER = Color3.fromRGB(84, 52, 38)
local RAINBOW = {
	Color3.fromRGB(255, 90, 90), Color3.fromRGB(255, 200, 70), Color3.fromRGB(110, 255, 130),
	Color3.fromRGB(80, 200, 255), Color3.fromRGB(190, 100, 255),
}
local SOLID = { solid = true }
local SMALL = { shadow = false }

local function darker(c, f) return Color3.new(c.R * f, c.G * f, c.B * f) end
local function lighter(c, f) return c:Lerp(WHITE, f) end
local function has(s, key) return string.find(s, key, 1, true) ~= nil end

-- o = { solid, shape, transp, refl, shadow }
local function part(parent, name, size, cf, color, material, o)
	o = o or {}
	local p = Instance.new("Part")
	p.Name = name
	if o.shape then p.Shape = o.shape end
	p.Size = size
	p.CFrame = cf
	p.Color = color
	p.Material = material or SP
	p.Anchored = true
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.CanCollide = o.solid == true
	p.CanQuery = false
	p.CanTouch = false
	if o.shadow == nil then p.CastShadow = size.X * size.Y * size.Z > 4 else p.CastShadow = o.shadow end
	if o.transp then p.Transparency = o.transp end
	if o.refl then p.Reflectance = o.refl end
	p.Parent = parent
	return p
end
local function opt(o, shape)
	local t = table.clone(o or {})
	t.shape = shape
	return t
end
local function cylY(m, n, d, h, cf, c, mat, o) return part(m, n, V3(h, d, d), cf * ANG(0, 0, RAD(90)), c, mat, opt(o, CYL)) end
local function cylZ(m, n, d, l, cf, c, mat, o) return part(m, n, V3(l, d, d), cf * ANG(0, RAD(90), 0), c, mat, opt(o, CYL)) end
local function cylX(m, n, d, l, cf, c, mat, o) return part(m, n, V3(l, d, d), cf, c, mat, opt(o, CYL)) end
local function ball(m, n, d, cf, c, mat, o) return part(m, n, V3(d, d, d), cf, c, mat, opt(o, BALL)) end
-- crystal: a tall square prism turned 45 degrees
local function crystal(m, n, w, h, cf, c, mat, o) return part(m, n, V3(w, h, w), cf * ANG(0, RAD(45), 0), c, mat or MAT.Neon, o) end
-- diamond point: a cube turned 45 degrees about Z (point up/down in the XY plane)
local function point(m, n, s, depth, cf, c, mat, o) return part(m, n, V3(s, s, depth), cf * ANG(0, 0, RAD(45)), c, mat, o) end

local function hitbox(model, size)
	local h = Instance.new("Part")
	h.Name = "Hitbox"
	h.Size = size
	h.CFrame = CFrame.new()
	h.Transparency = 1
	h.CanCollide = false
	h.CanTouch = false
	h.CastShadow = false
	h.Anchored = true
	h.Parent = model
	model.PrimaryPart = h
	return h
end

local function slot(hb, name, cf)
	local a = Instance.new("Attachment")
	a.Name = name
	a.CFrame = cf
	a.Parent = hb
end

---------------------------------------------------------------- look: tier + style

local function tierOf(item)
	local r = Rarities.ById[item.Rarity] or Rarities.List[1]
	local o = r.Order or 1
	local main = item.Color or Color3.fromRGB(200, 200, 200)
	local t = { Order = o, Color = r.Color, Rainbow = r.Rainbow == true }
	if o <= 1 then
		t.Trim, t.TrimMat = darker(main, 0.6), SP
	elseif o == 2 then
		t.Trim, t.TrimMat = lighter(main, 0.5), SP
	elseif o <= 4 then
		t.Trim, t.TrimMat = SILVER, MAT.Metal
	else
		t.Trim, t.TrimMat = GOLD, MAT.Metal
	end
	if o >= 3 then
		t.Accent = (o == 10) and lighter(main, 0.3) or lighter(r.Color, 0.2)
		t.AccentMat = MAT.Neon
	else
		t.Accent, t.AccentMat = lighter(main, 0.3), SP
	end
	t.Glow = o >= 4         -- Epic+: glowing accents
	t.Light = o >= 5        -- Legendary+: gold trim + light
	t.Particles = o >= 6    -- Mythic+: sparkles
	t.Crystals = o >= 7 and (o - 5) or 0 -- Divine+: floating crystals
	t.Halo = o >= 9         -- Cosmic+: halo ring
	return t
end

local STYLE_KEYS = {
	{ "Ice", { "Ice", "Igloo", "Snow", "Frost", "Glacier", "Chill", "Frozen" } },
	{ "Magma", { "Magma", "Lava", "Obsidian", "Brimstone", "Cinder", "Ember", "Meteor", "Solar Flare" } },
	{ "Bone", { "Bone", "Haunted", "Mausoleum", "Phantom", "Soul", "Spirit", "Wraith", "Spectral", "Reaper" } },
	{ "Coral", { "Coral", "Tide", "Tidal", "Kraken", "Reef", "Leviathan" } },
	{ "Plant", { "Cactus", "Wildflower", "Thorn", "Hay", "Clover", "Vine", "Glowshroom", "Toadstool", "Dandelion", "Berry", "Bog", "Mire", "Meadow" } },
	{ "Crystal", { "Crystal", "Moonstone", "Galaxy", "Aegis", "Starforged", "Pulsar", "Eternity", "Nebula", "Quasar", "Singularity", "Constellation", "Prism", "Aurora", "Horizon", "Nova", "Star" } },
	{ "Sky", { "Sky", "Cloud", "Thunderhead", "Gale", "Cyclone", "Zephyr", "Tempest", "Storm" } },
	{ "Marble", { "Marble", "Sunstone", "Palace", "Dawn", "Sunbeam", "Everlight", "Beacon", "Sunfall" } },
	{ "Stone", { "Stone", "Keep", "Brick", "Fortress", "Bastion", "Bulwark", "Rampart", "Citadel" } },
	{ "Metal", { "Iron", "Rivet", "Tin", "Copper", "Railgun", "Rusty", "Steel", "Gate" } },
	{ "Wood", { "Timber", "Log", "Hut", "Wood", "Crate", "Barrel", "Scaffold", "Stilt", "Boardwalk", "Cypress", "Rope", "Twig", "Fence", "Pier", "Raft", "Acorn", "Reed", "Whistle", "Dart", "Oak", "Hunt" } },
}

local function styleOf(item)
	if item.Style then return item.Style end
	local s = (item.Id or "") .. " " .. (item.Name or "")
	for _, e in ipairs(STYLE_KEYS) do
		for _, k in ipairs(e[2]) do
			if has(s, k) then return e[1] end
		end
	end
	local o = (Rarities.ById[item.Rarity] or {}).Order or 1
	if item.Category == "Structure" then
		return o <= 2 and "Wood" or (o <= 4 and "Stone" or "Crystal")
	end
	return "Metal"
end

local STYLE = {
	Wood = { MainMat = MAT.WoodPlanks, FrameMat = MAT.Wood, Frame = function(c) return darker(c, 0.62) end, Top = "Rail" },
	Stone = { MainMat = SP, FrameMat = SP, Frame = function(c) return darker(c, 0.72) end, Top = "Merlon", BaseMat = MAT.Cobblestone },
	Ice = { MainMat = MAT.Ice, FrameMat = SP, Main = function(c) return lighter(c, 0.15) end, Frame = function(c) return lighter(c, 0.65) end, Top = "Merlon" },
	Magma = { MainMat = MAT.Basalt, FrameMat = MAT.Slate, Main = function() return Color3.fromRGB(70, 54, 56) end, Frame = function() return Color3.fromRGB(40, 32, 36) end, Top = "Spike", Glow = true },
	Bone = { MainMat = SP, FrameMat = SP, Main = function(c) return lighter(c, 0.35) end, Frame = function(c) return darker(c, 0.45) end, Top = "Spike" },
	Coral = { MainMat = SP, FrameMat = MAT.Sand, Frame = function() return Color3.fromRGB(238, 218, 170) end, Top = "Merlon" },
	Plant = { MainMat = MAT.LeafyGrass, FrameMat = MAT.Wood, Frame = function() return WOOD end, Top = "Leaf" },
	Crystal = { MainMat = SP, FrameMat = SP, Frame = function(c) return darker(c, 0.55) end, Top = "Crystal" },
	Sky = { MainMat = MAT.Marble, FrameMat = SP, Main = function(c) return lighter(c, 0.45) end, Frame = function(c) return lighter(c, 0.8) end, Top = "Merlon" },
	Marble = { MainMat = MAT.Marble, FrameMat = SP, Frame = function(c) return darker(c, 0.8) end, Top = "Merlon" },
	Metal = { MainMat = MAT.Metal, FrameMat = MAT.DiamondPlate, Frame = function() return IRON end, Top = "Spike" },
}
local TURRET_MAT = { Wood = MAT.Wood, Metal = MAT.Metal, Marble = MAT.Marble }

local function look(item)
	local st = styleOf(item)
	local s = STYLE[st] or STYLE.Stone
	local c = item.Color or Color3.fromRGB(200, 200, 200)
	local t = tierOf(item)
	local L = {
		Style = st, Tier = t, Item = c,
		Main = s.Main and s.Main(c) or c, MainMat = s.MainMat,
		Frame = s.Frame(c), FrameMat = s.FrameMat, Base = s.BaseMat or s.FrameMat, Top = s.Top,
		Trim = t.Trim, TrimMat = t.TrimMat, Accent = t.Accent, AccentMat = t.AccentMat,
		TMat = TURRET_MAT[st] or SP,
	}
	if s.Glow then L.Accent, L.AccentMat = lighter(c, 0.1), MAT.Neon end
	return L
end

---------------------------------------------------------------- tier effects

local function rainbowSeq()
	local kp = {}
	for i, c in ipairs(RAINBOW) do kp[i] = ColorSequenceKeypoint.new((i - 1) / (#RAINBOW - 1), c) end
	return ColorSequence.new(kp)
end

local function sparkles(parent, L, rate, size)
	local pe = Instance.new("ParticleEmitter")
	pe.Name = "TierFx"
	pe.Rate = rate
	pe.Lifetime = NumberRange.new(1, 1.8)
	pe.Speed = NumberRange.new(0.5, 1.5)
	pe.SpreadAngle = Vector2.new(180, 180)
	pe.Acceleration = V3(0, 1.2, 0)
	pe.LightEmission = 1
	pe.Size = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(0.3, size or 0.4), NumberSequenceKeypoint.new(1, 0),
	})
	pe.Color = L.Tier.Rainbow and rainbowSeq() or ColorSequence.new(L.Accent)
	pe.Parent = parent
	return pe
end

local function glowLight(parent, color, range)
	local l = Instance.new("PointLight")
	l.Name = "TierLight"
	l.Color = color
	l.Range = range
	l.Brightness = 1.4
	l.Shadows = false
	l.Parent = parent
end

-- floating crystals in a ring around (0, y, 0)
local function crystalRing(model, L, count, radius, y, w)
	w = w or 0.45
	for i = 1, count do
		local a = (i / count) * math.pi * 2 + 0.6
		local col = L.Tier.Rainbow and RAINBOW[(i - 1) % #RAINBOW + 1] or L.Accent
		crystal(model, "TierCrystal", w, w * 2, CF(math.cos(a) * radius, y + (i % 2) * w * 0.8, math.sin(a) * radius) * ANG(0, a, RAD(10)), col, MAT.Neon, SMALL)
	end
end

---------------------------------------------------------------- turrets

local TURRET = {}

TURRET.Bullet = function(head, barrel, pivotAt, Y, L)
	local c, t = L.Item, L.Tier
	cylY(head, "Neck", 1.7, 0.4, CF(0, Y + 0.2, 0), darker(c, 0.5), SP)
	part(head, "Body", V3(2.5, 1.3, 2.3), CF(0, Y + 0.85, 0.25), c, L.TMat)
	part(head, "BodyTop", V3(2.1, 0.35, 1.9), CF(0, Y + 1.65, 0.35), L.Trim, L.TrimMat)
	part(head, "BodyBack", V3(2.7, 0.5, 0.5), CF(0, Y + 0.45, 1.3), darker(c, 0.6), SP)
	for _, s in ipairs({ -1, 1 }) do
		part(head, "AmmoBox", V3(0.6, 1.0, 1.3), CF(s * 1.5, Y + 0.75, 0.45), IRON, MAT.Metal)
		part(head, "AmmoStrip", V3(0.08, 0.22, 1.1), CF(s * 1.82, Y + 0.95, 0.45), L.Accent, L.AccentMat, SMALL)
	end
	local pv = pivotAt(0.9, -0.85)
	cylZ(barrel, "Shroud", 1.25, 0.9, pv * CF(0, 0, -0.3), darker(c, 0.5), MAT.Metal)
	for i = 0, 2 do
		local a = RAD(90 + i * 120)
		cylZ(barrel, "Gun", 0.34, 1.9, pv * CF(math.cos(a) * 0.3, math.sin(a) * 0.3, -1.45), IRON, MAT.Metal, SMALL)
	end
	cylZ(barrel, "Collar", 1.05, 0.25, pv * CF(0, 0, -2.05), L.Trim, L.TrimMat, SMALL)
	if t.Glow then cylZ(barrel, "GlowRing", 1.32, 0.12, pv * CF(0, 0, -0.8), L.Accent, MAT.Neon, SMALL) end
	return (pv * CF(0, 0, -2.45)).Position
end

TURRET.Arrow = function(head, barrel, pivotAt, Y, L)
	local c, t = L.Item, L.Tier
	part(head, "Saddle", V3(2.0, 0.35, 1.5), CF(0, Y + 0.18, 0), darker(c, 0.6), L.TMat)
	for _, s in ipairs({ -1, 1 }) do
		part(head, "Cheek", V3(0.35, 1.25, 1.1), CF(s * 0.8, Y + 0.9, 0), c, L.TMat)
		ball(head, "Pin", 0.4, CF(s * 1.0, Y + 1.2, 0), L.Trim, L.TrimMat, SMALL)
	end
	local pv = pivotAt(1.2, 0)
	part(barrel, "Stock", V3(0.7, 0.45, 3.0), pv * CF(0, 0, -0.3), c, L.TMat)
	part(barrel, "Rail", V3(0.3, 0.12, 2.8), pv * CF(0, 0.28, -0.3), L.Trim, L.TrimMat, SMALL)
	part(barrel, "Nose", V3(0.9, 0.6, 0.5), pv * CF(0, 0, -1.65), L.Trim, L.TrimMat)
	for _, s in ipairs({ -1, 1 }) do
		part(barrel, "Limb", V3(1.9, 0.3, 0.36), pv * CF(s * 1.03, 0.05, -1.24) * ANG(0, -s * RAD(22), 0), darker(c, 0.7), L.TMat)
		ball(barrel, "LimbTip", 0.38, pv * CF(s * 1.91, 0.05, -0.89), L.Trim, L.TrimMat, SMALL)
	end
	part(barrel, "String", V3(3.8, 0.07, 0.07), pv * CF(0, 0.05, -0.89), Color3.fromRGB(245, 240, 225), SP, SMALL)
	part(barrel, "Bolt", V3(0.16, 0.16, 2.6), pv * CF(0, 0.42, -1.0), Color3.fromRGB(235, 220, 190), MAT.Wood, SMALL)
	part(barrel, "BoltHead", V3(0.42, 0.16, 0.42), pv * CF(0, 0.42, -2.35) * ANG(0, RAD(45), 0),
		t.Order >= 3 and L.Accent or SILVER, t.Order >= 3 and MAT.Neon or MAT.Metal, SMALL)
	part(barrel, "Fletch", V3(0.05, 0.35, 0.45), pv * CF(0, 0.55, 0.15), t.Color, SP, SMALL)
	return (pv * CF(0, 0.42, -2.6)).Position
end

TURRET.Cannonball = function(head, barrel, pivotAt, Y, L)
	local c, t = L.Item, L.Tier
	part(head, "Deck", V3(2.4, 0.35, 2.4), CF(0, Y + 0.18, 0.1), darker(c, 0.55), L.TMat)
	for _, s in ipairs({ -1, 1 }) do
		part(head, "Cheek", V3(0.4, 1.2, 2.0), CF(s * 1.0, Y + 0.85, 0.15), c, L.TMat)
		part(head, "CheekTrim", V3(0.45, 0.2, 2.05), CF(s * 1.0, Y + 1.5, 0.15), L.Trim, L.TrimMat, SMALL)
		ball(head, "Axle", 0.45, CF(s * 1.25, Y + 1.25, 0), L.Trim, L.TrimMat, SMALL)
	end
	local pv = pivotAt(1.25, 0)
	local tube = c:Lerp(IRON, 0.5)
	cylZ(barrel, "Tube", 1.3, 2.5, pv * CF(0, 0, -0.45), tube, MAT.Metal)
	ball(barrel, "Breech", 1.4, pv * CF(0, 0, 0.75), tube, MAT.Metal)
	ball(barrel, "Knob", 0.5, pv * CF(0, 0, 1.5), L.Trim, L.TrimMat, SMALL)
	cylZ(barrel, "Band", 1.45, 0.25, pv * CF(0, 0, 0.1), L.Trim, L.TrimMat, SMALL)
	cylZ(barrel, "MuzzleRing", 1.65, 0.45, pv * CF(0, 0, -1.6), L.Trim, L.TrimMat)
	cylZ(barrel, "Bore", 0.9, 0.06, pv * CF(0, 0, -1.84), BLACK, SP, SMALL)
	if t.Glow then cylZ(barrel, "GlowBand", 1.38, 0.15, pv * CF(0, 0, -0.9), L.Accent, MAT.Neon, SMALL) end
	return (pv * CF(0, 0, -1.95)).Position
end

TURRET.Laser = function(head, barrel, pivotAt, Y, L)
	local c = L.Item
	part(head, "Body", V3(2.0, 1.1, 2.2), CF(0, Y + 0.6, 0.3), c, L.TMat)
	part(head, "BodyTop", V3(1.6, 0.3, 1.8), CF(0, Y + 1.3, 0.35), L.Trim, L.TrimMat)
	part(head, "Battery", V3(1.3, 0.8, 0.5), CF(0, Y + 0.75, 1.6), IRON, MAT.Metal)
	part(head, "Cell", V3(1.0, 0.18, 0.1), CF(0, Y + 0.85, 1.87), lighter(c, 0.3), MAT.Neon, SMALL)
	for _, s in ipairs({ -1, 1 }) do
		part(head, "Fin", V3(0.2, 0.9, 1.5), CF(s * 1.1, Y + 0.8, 0.5) * ANG(0, 0, s * RAD(-12)), L.Trim, L.TrimMat)
	end
	local pv = pivotAt(1.0, -0.5)
	part(barrel, "Rail", V3(0.55, 0.55, 2.6), pv * CF(0, 0, -1.1), darker(c, 0.45), MAT.Metal)
	for _, z in ipairs({ -0.55, -1.35 }) do
		cylZ(barrel, "Coil", 0.95, 0.28, pv * CF(0, 0, z), L.Trim, L.TrimMat, SMALL)
	end
	cylZ(barrel, "Emitter", 0.8, 0.45, pv * CF(0, 0, -2.4), c, SP)
	ball(barrel, "Lens", 0.6, pv * CF(0, 0, -2.65), lighter(c, 0.3), MAT.Neon, SMALL)
	return (pv * CF(0, 0, -2.9)).Position
end

TURRET.Rocket = function(head, barrel, pivotAt, Y, L)
	local c, t = L.Item, L.Tier
	part(head, "Saddle", V3(2.9, 0.35, 1.4), CF(0, Y + 0.18, 0), darker(c, 0.55), SP)
	for _, s in ipairs({ -1, 1 }) do
		part(head, "Arm", V3(0.3, 1.3, 1.0), CF(s * 1.4, Y + 0.85, 0), c, L.TMat)
	end
	local pv = pivotAt(1.3, 0.1)
	part(barrel, "Pod", V3(2.3, 1.55, 2.2), pv * CF(0, 0, -0.2), c, L.TMat)
	part(barrel, "PodTop", V3(2.45, 0.25, 2.3), pv * CF(0, 0.85, -0.2), L.Trim, L.TrimMat, SMALL)
	part(barrel, "PodBand", V3(2.4, 1.65, 0.25), pv * CF(0, 0, 0.7), L.Trim, L.TrimMat, SMALL)
	part(barrel, "Face", V3(2.05, 1.35, 0.1), pv * CF(0, 0, -1.32), IRON, MAT.Metal, SMALL)
	for _, x in ipairs({ -0.5, 0.5 }) do
		for _, y in ipairs({ -0.35, 0.35 }) do
			cylZ(barrel, "Tube", 0.62, 0.3, pv * CF(x, y, -1.42), BLACK, MAT.Metal, SMALL)
			ball(barrel, "Warhead", 0.42, pv * CF(x, y, -1.45), t.Order >= 3 and L.Accent or Color3.fromRGB(230, 60, 50),
				t.Order >= 3 and MAT.Neon or SP, SMALL)
		end
	end
	return (pv * CF(0, 0, -1.6)).Position
end

TURRET.Lightning = function(head, barrel, pivotAt, Y, L)
	local c = L.Item
	local copper = Color3.fromRGB(205, 120, 70)
	cylY(head, "CoilBase", 1.9, 0.4, CF(0, Y + 0.2, 0), darker(c, 0.6), L.TMat)
	cylY(head, "Stem", 0.75, 1.9, CF(0, Y + 1.15, 0), copper, MAT.Metal)
	for i, d in ipairs({ 1.7, 1.45, 1.2 }) do
		cylY(head, "Coil", d, 0.22, CF(0, Y + 0.55 + i * 0.4, 0), i % 2 == 1 and c or L.Trim, i % 2 == 1 and SP or L.TrimMat, SMALL)
	end
	local pv = pivotAt(2.25, 0)
	ball(barrel, "Orb", 1.25, pv, lighter(c, 0.35), MAT.Neon, SMALL)
	for i = 0, 2 do
		part(barrel, "Prong", V3(0.14, 0.9, 0.14), pv * ANG(0, RAD(i * 120), 0) * CF(0.75, 0.1, 0) * ANG(0, 0, RAD(-25)), L.Trim, L.TrimMat, SMALL)
	end
	head:SetAttribute("NoPitch", true)
	return pv.Position
end

TURRET.Beam = function(head, barrel, pivotAt, Y, L)
	local c, t = L.Item, L.Tier
	cylY(head, "Plinth", 1.8, 0.5, CF(0, Y + 0.25, 0), darker(c, 0.55), L.TMat)
	cylY(head, "PlinthTrim", 2.0, 0.15, CF(0, Y + 0.55, 0), L.Trim, L.TrimMat, SMALL)
	for i = 0, 2 do
		part(head, "Claw", V3(0.3, 1.6, 0.35), CF(0, Y + 1.15, 0) * ANG(0, RAD(i * 120 + 60), 0) * CF(0, 0, 0.75) * ANG(RAD(18), 0, 0), L.Trim, L.TrimMat)
	end
	local pv = pivotAt(1.6, 0)
	local glass = t.Order < 4
	part(barrel, "Crystal", V3(0.85, 0.85, 1.9), pv * CF(0, 0, -0.1) * ANG(0, 0, RAD(45)), lighter(c, 0.2),
		glass and MAT.Glass or MAT.Neon, { shadow = false, transp = glass and 0.1 or nil })
	part(barrel, "Point", V3(0.6, 0.6, 0.6), pv * CF(0, 0, -1.1) * ANG(0, RAD(45), 0) * ANG(RAD(45), 0, 0), lighter(c, 0.5), MAT.Neon, SMALL)
	cylZ(barrel, "FocusRing", 1.3, 0.18, pv * CF(0, 0, 0.3), L.Trim, L.TrimMat, SMALL)
	return (pv * CF(0, 0, -1.45)).Position
end

TURRET.Frost = function(head, barrel, pivotAt, Y, L)
	local c = L.Item
	cylY(head, "Collar", 2.1, 0.35, CF(0, Y + 0.18, 0), L.Trim, L.TrimMat)
	ball(head, "Tank", 1.9, CF(0, Y + 1.15, 0.35), lighter(c, 0.35), MAT.Glass, { transp = 0.25 })
	ball(head, "Core", 1.0, CF(0, Y + 1.15, 0.35), lighter(c, 0.55), MAT.Neon, SMALL)
	for i = 0, 2 do
		part(head, "Shard", V3(0.35, 1.1, 0.35), CF(0, Y + 1.9, 0.35) * ANG(0, RAD(i * 120 + 30), 0) * CF(0, 0, 0.45) * ANG(RAD(25), 0, 0) * ANG(0, RAD(45), 0),
			lighter(c, 0.5), MAT.Ice, SMALL)
	end
	local pv = pivotAt(1.0, -0.55)
	cylZ(barrel, "Nozzle", 0.7, 1.4, pv * CF(0, 0, -0.55), c, L.TMat)
	cylZ(barrel, "Ring", 0.9, 0.2, pv * CF(0, 0, -0.4), L.Trim, L.TrimMat, SMALL)
	cylZ(barrel, "Bell", 1.15, 0.5, pv * CF(0, 0, -1.35), L.Trim, L.TrimMat)
	cylZ(barrel, "Mist", 0.85, 0.06, pv * CF(0, 0, -1.62), Color3.fromRGB(200, 245, 255), MAT.Neon, SMALL)
	return (pv * CF(0, 0, -1.7)).Position
end

local PITCH_BIAS = { Cannonball = 8, Rocket = 6 }

local function buildTurret(item, model)
	local size = GameConfig.Placement.TurretSize
	hitbox(model, size)
	local L = look(item)
	local t = L.Tier
	local c = item.Color
	local y0 = -size.Y / 2
	-- static base
	part(model, "BasePlate", V3(size.X, 0.5, size.Z), CF(0, y0 + 0.25, 0), darker(c, 0.42), SP, SOLID)
	part(model, "BaseTop", V3(size.X - 0.7, 0.45, size.Z - 0.7), CF(0, y0 + 0.72, 0), L.Main, L.MainMat, SOLID)
	for _, s in ipairs({ { 1, 1 }, { 1, -1 }, { -1, 1 }, { -1, -1 } }) do
		ball(model, "Bolt", 0.42, CF(s[1] * (size.X / 2 - 0.28), y0 + 0.52, s[2] * (size.Z / 2 - 0.28)), L.Trim, L.TrimMat, SMALL)
	end
	cylY(model, "Pedestal", 2.0, 1.2, CF(0, y0 + 1.5, 0), L.Frame, L.FrameMat, SOLID)
	if t.Order >= 3 then cylY(model, "AccentRing", 2.12, 0.16, CF(0, y0 + 1.35, 0), L.Accent, L.AccentMat, SMALL) end
	local turntable = cylY(model, "Turntable", 2.7, 0.3, CF(0, y0 + 2.15, 0), L.Trim, L.TrimMat)

	-- head (yaw) + barrel (pitch)
	local hy = y0 + 2.3
	local head = Instance.new("Model")
	head.Name = "Head"
	local yaw = part(head, "YawPivot", V3(0.2, 0.2, 0.2), CF(0, hy, 0), WHITE, SP, { transp = 1, shadow = false })
	head.PrimaryPart = yaw
	local barrel = Instance.new("Model")
	barrel.Name = "Barrel"
	barrel.Parent = head
	local function pivotAt(y, z)
		local p = part(barrel, "PitchPivot", V3(0.2, 0.2, 0.2), CF(0, hy + y, z), WHITE, SP, { transp = 1, shadow = false })
		barrel.PrimaryPart = p
		return p.CFrame
	end
	local build = TURRET[item.Projectile] or TURRET.Bullet
	local tip = build(head, barrel, pivotAt, hy, L, item)
	local muzzle = Instance.new("Attachment")
	muzzle.Name = "Muzzle"
	muzzle.Position = tip - V3(0, hy, 0)
	muzzle.Parent = yaw
	head:SetAttribute("PitchBias", PITCH_BIAS[item.Projectile] or 0)
	head.Parent = model

	-- tier decoration
	if t.Light then glowLight(yaw, L.Accent, 10) end
	if t.Particles then sparkles(turntable, L, 2 + t.Order * 0.5, 0.35) end
	if t.Crystals > 0 then crystalRing(model, L, t.Crystals, 2.5, y0 + 1.6, 0.4) end
	if t.Halo then
		cylY(model, "Halo", size.X + 1.4, 0.1, CF(0, y0 + 0.06, 0), L.Accent, MAT.Neon, { shadow = false, transp = 0.3 })
	end
end

---------------------------------------------------------------- rooms

local function roomSlots(hb, fp, roofCount, wallCount)
	local top = fp.Y / 2
	local roofSpots = { { 0, 0 }, { -fp.X / 4, 0 }, { fp.X / 4, 0 }, { 0, fp.Z / 4 } }
	if roofCount >= 2 then
		roofSpots = { { -fp.X / 4, -fp.Z / 4 }, { fp.X / 4, fp.Z / 4 }, { fp.X / 4, -fp.Z / 4 }, { -fp.X / 4, fp.Z / 4 } }
	end
	for i = 1, math.min(roofCount, #roofSpots) do
		slot(hb, "Slot_Roof_" .. i, CF(roofSpots[i][1], top, roofSpots[i][2]))
	end
	-- wall slots on ledges: sides (+X, -X) and back (+Z); the front (-Z) has the door
	local faces = {
		CF(fp.X / 2 + 1.5, 0, 0) * ANG(0, RAD(-90), 0),
		CF(-fp.X / 2 - 1.5, 0, 0) * ANG(0, RAD(90), 0),
		CF(0, 0, fp.Z / 2 + 1.5) * ANG(0, RAD(180), 0),
		CF(fp.X / 2 + 1.5, 0, fp.Z / 4) * ANG(0, RAD(-90), 0),
		CF(-fp.X / 2 - 1.5, 0, fp.Z / 4) * ANG(0, RAD(90), 0),
		CF(fp.X / 4, 0, fp.Z / 2 + 1.5) * ANG(0, RAD(180), 0),
	}
	local ledgeY = -fp.Y / 2 + fp.Y * 0.45
	for i = 1, math.min(wallCount, #faces) do
		slot(hb, "Slot_Wall_" .. i, CF(0, ledgeY, 0) * faces[i])
	end
end

-- n evenly spaced positions between a and b (exclusive ends)
local function spread(a, b, n)
	local list = {}
	for i = 1, n do list[i] = a + (b - a) * i / (n + 1) end
	return list
end

local function buildRoom(item, model)
	local fp = item.Footprint
	local hb = hitbox(model, fp)
	local L = look(item)
	local t = L.Tier
	local X, Y, Z = fp.X, fp.Y, fp.Z
	local y0, top = -Y / 2, Y / 2
	local e, th = 0.3, 1 -- wall inset from the footprint edge, wall thickness
	local wallH = Y - 1.2
	local wy = y0 + 0.6 + wallH / 2
	local wx, wz = X / 2 - e - th / 2, Z / 2 - e - th / 2 -- wall center lines
	local wood = L.Style == "Wood"
	local mm = L.MainMat

	part(model, "Floor", V3(X - 0.2, 0.6, Z - 0.2), CF(0, y0 + 0.3, 0), darker(L.Frame, 0.9), wood and MAT.WoodPlanks or L.Base, SOLID)
	part(model, "WallBack", V3(X - 2 * e, wallH, th), CF(0, wy, wz), L.Main, mm, SOLID)
	part(model, "WallL", V3(th, wallH, Z - 2 * e), CF(-wx, wy, 0), L.Main, mm, SOLID)
	part(model, "WallR", V3(th, wallH, Z - 2 * e), CF(wx, wy, 0), L.Main, mm, SOLID)
	local doorW = X >= 24 and 6 or 4
	local doorH = math.min(X >= 24 and 8 or 6, wallH - 1.5)
	local sideW = (X - 2 * e - doorW) / 2
	part(model, "WallF1", V3(sideW, wallH, th), CF(-X / 2 + e + sideW / 2, wy, -wz), L.Main, mm, SOLID)
	part(model, "WallF2", V3(sideW, wallH, th), CF(X / 2 - e - sideW / 2, wy, -wz), L.Main, mm, SOLID)
	part(model, "Lintel", V3(doorW, wallH - doorH, th), CF(0, y0 + 0.6 + doorH + (wallH - doorH) / 2, -wz), L.Main, mm, SOLID)
	part(model, "Roof", V3(X - 2 * e, 0.6, Z - 2 * e), CF(0, top - 0.3, 0), L.Frame, wood and MAT.WoodPlanks or L.FrameMat, SOLID)

	-- layered bands: footing and cornice (outer face flush with the footprint)
	local band = th + 2 * e
	local pw = math.clamp(X * 0.12, 1.6, 3.2) -- corner pillar width
	local bx, bz = X - 2 * pw, Z - 2 * pw -- bands run between the pillars
	for _, b in ipairs({
		{ V3(bx, 0.9, band), CF(0, y0 + 0.45, wz) },
		{ V3(band, 0.9, bz), CF(-wx, y0 + 0.45, 0) },
		{ V3(band, 0.9, bz), CF(wx, y0 + 0.45, 0) },
	}) do
		part(model, "Footing", b[1], b[2], L.Frame, L.Base)
	end
	for _, b in ipairs({
		{ V3(bx, 0.8, band), CF(0, top - 0.3, wz) }, { V3(bx, 0.8, band), CF(0, top - 0.3, -wz) },
		{ V3(band, 0.8, bz), CF(-wx, top - 0.3, 0) }, { V3(band, 0.8, bz), CF(wx, top - 0.3, 0) },
	}) do
		part(model, "Cornice", b[1], b[2], L.Trim, L.TrimMat)
	end

	-- corner pillars (logs for wood) with caps
	local pillarH = Y + (wood and 1.8 or 1.0)
	local px, pz = X / 2 - pw / 2, Z / 2 - pw / 2
	local caps = {}
	for _, s in ipairs({ { 1, 1 }, { -1, 1 }, { 1, -1 }, { -1, -1 } }) do
		local pcf = CF(s[1] * px, y0 + pillarH / 2, s[2] * pz)
		if wood then
			cylY(model, "Pillar", pw, pillarH, pcf, L.Frame, MAT.Wood, SOLID)
		else
			part(model, "Pillar", V3(pw, pillarH, pw), pcf, L.Frame, L.FrameMat, SOLID)
			local cap = part(model, "PillarCap", V3(pw + 0.4, 0.5, pw + 0.4), CF(s[1] * px, y0 + pillarH + 0.25, s[2] * pz), L.Trim, L.TrimMat)
			table.insert(caps, cap)
		end
	end

	-- roof edge decoration
	local topY = top
	if L.Top == "Rail" or L.Top == "Leaf" then
		for _, r in ipairs({
			{ V3(X - 2 * pw, 0.4, 0.4), CF(0, top + 1.0, wz) }, { V3(X - 2 * pw, 0.4, 0.4), CF(0, top + 1.0, -wz) },
			{ V3(0.4, 0.4, Z - 2 * pw), CF(-wx, top + 1.0, 0) }, { V3(0.4, 0.4, Z - 2 * pw), CF(wx, top + 1.0, 0) },
		}) do
			if L.Top == "Leaf" then
				part(model, "Hedge", r[1] + V3(0.6, 0.6, 0.6), r[2] - V3(0, 0.3, 0), L.Item, MAT.LeafyGrass)
			else
				part(model, "Rail", r[1], r[2], L.Trim, wood and MAT.Wood or L.TrimMat)
			end
		end
	else
		local spike = L.Top == "Spike"
		local function merlons(len, mk)
			local n = math.clamp(math.floor((len - 2 * pw) / 3.6), 1, 3)
			for _, a in ipairs(spread(-len / 2 + pw, len / 2 - pw, n)) do mk(a) end
		end
		local function merlon(cf, alongX)
			if spike then
				part(model, "Spike", V3(0.7, 1.8, 0.7), cf * CF(0, 0.3, 0) * ANG(0, RAD(45), 0), L.Trim, L.TrimMat)
			else
				part(model, "Merlon", alongX and V3(1.6, 1.2, band) or V3(band, 1.2, 1.6), cf, L.Main, mm)
			end
		end
		merlons(X, function(a) merlon(CF(a, top + 0.6, wz), true) merlon(CF(a, top + 0.6, -wz), true) end)
		merlons(Z, function(a) merlon(CF(-wx, top + 0.6, a), false) merlon(CF(wx, top + 0.6, a), false) end)
		topY = top + 1.2
	end
	if L.Top == "Crystal" then
		for _, cap in ipairs(caps) do
			crystal(model, "CapCrystal", 0.8, 1.8, cap.CFrame * CF(0, 1.1, 0), lighter(L.Item, 0.2), t.Glow and MAT.Neon or MAT.Glass, SMALL)
		end
	end

	-- windows (offset away from wall-slot ledges)
	local lit = t.Glow
	local winCol = lit and lighter(L.Accent, 0.2) or Color3.fromRGB(40, 48, 70)
	local winY = y0 + 0.6 + wallH * 0.6
	local winW = math.clamp(X * 0.13, 1.6, 3.2)
	for _, w in ipairs({
		{ CF(-(X / 2 - e + 0.05), winY, -Z / 4), true }, { CF(X / 2 - e + 0.05, winY, -Z / 4), true },
		{ CF(-X / 4, winY, Z / 2 - e + 0.05), false },
	}) do
		local side = w[2]
		part(model, "Window", side and V3(0.2, winW * 1.2, winW) or V3(winW, winW * 1.2, 0.2), w[1], winCol, lit and MAT.Neon or SP, SMALL)
		part(model, "Sill", side and V3(0.45, 0.3, winW + 0.6) or V3(winW + 0.6, 0.3, 0.45), w[1] * CF(0, -winW * 0.6 - 0.15, 0), L.Trim, L.TrimMat, SMALL)
	end

	-- door frame + emblem
	local fz = -(Z / 2 - band / 2)
	for _, s in ipairs({ -1, 1 }) do
		part(model, "DoorFrame", V3(0.6, doorH, band), CF(s * (doorW / 2 + 0.3), y0 + 0.6 + doorH / 2, fz), L.Trim, L.TrimMat)
	end
	part(model, "DoorTop", V3(doorW + 1.8, 0.6, band), CF(0, y0 + 0.6 + doorH + 0.3, fz), L.Trim, L.TrimMat)
	local emblem = point(model, "Emblem", 1.1, 0.2, CF(0, y0 + 0.6 + doorH + 1.4, -Z / 2 + 0.05), t.Order >= 2 and t.Color or L.Accent,
		t.Order >= 3 and MAT.Neon or SP, SMALL)

	-- flag on a back corner
	local fx, fzz = -px, pz
	local poleY = y0 + pillarH + (wood and 0 or 0.5)
	cylY(model, "FlagPole", 0.25, 3.6, CF(fx, poleY + 1.8, fzz), SILVER, MAT.Metal, SMALL)
	part(model, "Flag", V3(0.1, 1.3, 2.0), CF(fx, poleY + 2.9, fzz - 1.05), t.Order >= 2 and t.Color or lighter(L.Item, 0.3), MAT.Fabric, SMALL)

	-- slots + ledges for wall-mounted turrets
	local slots = item.TurretSlots or {}
	roomSlots(hb, fp, slots.Roof or 0, slots.Wall or 0)
	for _, a in ipairs(hb:GetChildren()) do
		if a:IsA("Attachment") and string.find(a.Name, "Slot_Wall") then
			part(model, "Ledge", V3(4.4, 0.6, 3.2), a.CFrame * CF(0, -0.3, 0.1), L.Frame, L.FrameMat, SOLID)
			part(model, "Brace", V3(0.7, 1.6, 2.2), a.CFrame * CF(0, -1.4, 0.5), darker(L.Frame, 0.85), L.FrameMat, SMALL)
		end
	end

	-- tier decoration
	if t.Light then glowLight(emblem, L.Accent, 16) end
	if t.Particles then sparkles(model:FindFirstChild("Roof"), L, 4 + t.Order * 0.5, 0.6) end
	if t.Crystals > 0 then
		for i, cap in ipairs(caps) do
			if i > t.Crystals then break end
			local col = t.Rainbow and RAINBOW[(i - 1) % #RAINBOW + 1] or L.Accent
			crystal(model, "TierCrystal", 0.6, 1.3, cap.CFrame * CF(0, 3.2, 0) * ANG(0, 0, RAD(12)), col, MAT.Neon, SMALL)
		end
	end
	if t.Halo then
		part(model, "Halo", V3(X - 2, 0.12, 0.25), CF(0, topY + 0.1, 0), L.Accent, MAT.Neon, SMALL)
	end
end

---------------------------------------------------------------- platforms

local function buildPlatform(item, model)
	local fp = item.Footprint
	local h = item.Height or 6
	local size = V3(fp.X, h + 1, fp.Z)
	local hb = hitbox(model, size)
	local L = look(item)
	local t = L.Tier
	local X, Z = fp.X, fp.Z
	local y0 = -size.Y / 2
	local deckTop = size.Y / 2
	local wood = L.Style == "Wood"
	local legMat = wood and MAT.Wood or L.FrameMat
	local lw = X >= 16 and 1.8 or 1.4
	local lx, lz = X / 2 - lw / 2 - 0.2, Z / 2 - lw / 2 - 0.2
	for _, s in ipairs({ { 1, 1 }, { -1, 1 }, { 1, -1 }, { -1, -1 } }) do
		local cf = CF(s[1] * lx, y0 + h / 2, s[2] * lz)
		if wood then cylY(model, "Leg", lw, h, cf, L.Frame, MAT.Wood, SOLID) else part(model, "Leg", V3(lw, h, lw), cf, L.Frame, legMat, SOLID) end
		part(model, "Foot", V3(lw + 0.6, 0.6, lw + 0.6), CF(s[1] * lx, y0 + 0.3, s[2] * lz), L.Trim, L.TrimMat)
		if L.Style == "Sky" then ball(model, "Cloud", lw * 2.4, CF(s[1] * lx, y0 + 0.6, s[2] * lz), WHITE, SP, { transp = 0.1 }) end
	end
	-- X braces on the left and right sides
	local span = Z - 2 * lw - 0.4
	local len = math.sqrt(span * span + (h - 1) ^ 2)
	local ang = math.atan2(h - 1, span)
	for _, sx in ipairs({ -1, 1 }) do
		for _, d in ipairs({ -1, 1 }) do
			part(model, "Brace", V3(0.35, 0.35, len), CF(sx * lx, y0 + h / 2, 0) * ANG(d * ang, 0, 0), darker(L.Frame, 0.85), legMat)
		end
	end
	part(model, "Deck", V3(X, 1, Z), CF(0, deckTop - 0.5, 0), L.Main, wood and MAT.WoodPlanks or L.MainMat, SOLID)
	for _, b in ipairs({
		{ V3(X + 0.2, 0.5, 0.5), CF(0, deckTop - 0.75, Z / 2 - 0.15) }, { V3(X + 0.2, 0.5, 0.5), CF(0, deckTop - 0.75, -Z / 2 + 0.15) },
		{ V3(0.5, 0.5, Z), CF(X / 2 - 0.15, deckTop - 0.75, 0) }, { V3(0.5, 0.5, Z), CF(-X / 2 + 0.15, deckTop - 0.75, 0) },
	}) do
		part(model, "DeckTrim", b[1], b[2], L.Trim, L.TrimMat)
	end
	-- railing (open at the front over the ladder)
	for _, s in ipairs({ { 1, 1 }, { -1, 1 }, { 1, -1 }, { -1, -1 } }) do
		part(model, "RailPost", V3(0.45, 2.4, 0.45), CF(s[1] * (X / 2 - 0.3), deckTop + 1.2, s[2] * (Z / 2 - 0.3)), L.Frame, legMat, SOLID)
	end
	local ry = deckTop + 2.2
	part(model, "Rail", V3(X - 0.6, 0.35, 0.35), CF(0, ry, Z / 2 - 0.3), L.Trim, L.TrimMat, SOLID)
	part(model, "Rail", V3(0.35, 0.35, Z - 0.6), CF(X / 2 - 0.3, ry, 0), L.Trim, L.TrimMat, SOLID)
	part(model, "Rail", V3(0.35, 0.35, Z - 0.6), CF(-X / 2 + 0.3, ry, 0), L.Trim, L.TrimMat, SOLID)
	local fw = (X - 0.6 - 3.4) / 2
	for _, s in ipairs({ -1, 1 }) do
		part(model, "Rail", V3(fw, 0.35, 0.35), CF(s * (1.7 + fw / 2), ry, -Z / 2 + 0.3), L.Trim, L.TrimMat, SOLID)
	end
	-- ladder on the front so players can climb up
	for _, s in ipairs({ -1, 1 }) do
		part(model, "LadderRail", V3(0.3, h + 1, 0.3), CF(s * 1.65, y0 + (h + 1) / 2, -Z / 2 - 0.4), L.Frame, legMat)
	end
	for i = 1, math.floor(h / 1.5) do
		part(model, "Step", V3(3, 0.4, 0.6), CF(0, y0 + i * 1.5, -Z / 2 - 0.4), darker(L.Main, 0.85), legMat, SOLID)
	end
	slot(hb, "Slot_Roof_1", CF(-X / 4, size.Y / 2, 0))
	slot(hb, "Slot_Roof_2", CF(X / 4, size.Y / 2, 0))
	if t.Order >= 3 then
		part(model, "AccentStrip", V3(X + 0.3, 0.12, 0.12), CF(0, deckTop - 0.75, -Z / 2 - 0.12), L.Accent, L.AccentMat, SMALL)
	end
	if t.Light then glowLight(model:FindFirstChild("Deck"), L.Accent, 14) end
	if t.Particles then sparkles(model:FindFirstChild("Deck"), L, 4 + t.Order * 0.5, 0.5) end
	if t.Crystals > 0 then crystalRing(model, L, t.Crystals, math.min(X, Z) * 0.42, deckTop + 3.5, 0.55) end
end

---------------------------------------------------------------- walls

local function buildWall(item, model)
	local fp = item.Footprint
	hitbox(model, fp)
	local L = look(item)
	local t = L.Tier
	local c = item.Color
	local X, Y, Z = fp.X, fp.Y, fp.Z
	local y0 = -Y / 2
	local id = item.Id .. " " .. item.Name
	local st = L.Style
	if st == "Wood" then
		local rope = has(id, "Rope")
		local n = math.max(2, math.floor(X / 2.6) + 1)
		for i = 0, n - 1 do
			local x = -X / 2 + 0.35 + i * (X - 0.7) / (n - 1)
			part(model, "Post", V3(0.6, Y - 0.4, 0.6), CF(x, y0 + (Y - 0.4) / 2, 0), L.Frame, MAT.Wood, SOLID)
			point(model, "PostCap", 0.45, 0.62, CF(x, y0 + Y - 0.4, 0), t.Order >= 2 and L.Trim or L.Frame, t.Order >= 2 and L.TrimMat or MAT.Wood, SMALL)
		end
		if rope then
			for _, ry in ipairs({ 0.68, 0.36 }) do
				cylX(model, "Rope", 0.24, X - 0.4, CF(0, y0 + Y * ry, 0), lighter(c, 0.1), MAT.Fabric, SOLID)
			end
		else
			for _, ry in ipairs({ 0.72, 0.3 }) do
				part(model, "Rail", V3(X - 0.3, 0.42, 0.3), CF(0, y0 + Y * ry, -0.3), darker(c, 0.85), MAT.Wood, SOLID)
			end
			local pn = math.min(12, math.floor(X / 0.95))
			for i = 1, pn do
				local x = -X / 2 + (i - 0.5) * X / pn
				part(model, "Picket", V3(0.55, Y * 0.78, 0.18), CF(x, y0 + Y * 0.39, -0.5), c, MAT.WoodPlanks)
			end
		end
	elseif st == "Plant" then
		part(model, "Planter", V3(X, 0.9, Z), CF(0, y0 + 0.45, 0), WOOD, MAT.WoodPlanks, SOLID)
		if has(id, "Cactus") then
			local n = math.max(2, math.floor(X / 2.2))
			part(model, "Hedge", V3(X - 0.4, Y * 0.45, Z * 0.7), CF(0, y0 + 0.9 + Y * 0.22, 0), darker(c, 0.85), MAT.LeafyGrass, SOLID)
			for i, x in ipairs(spread(-X / 2, X / 2, n)) do
				local hgt = Y - 1.2 - (i % 2) * 0.8
				cylY(model, "Cactus", 1.3, hgt, CF(x, y0 + 0.9 + hgt / 2, 0), c, SP, SOLID)
				ball(model, "CactusTop", 1.3, CF(x, y0 + 0.9 + hgt, 0), c, SP)
				cylX(model, "Arm", 0.6, 1.0, CF(x + (i % 2 == 0 and 0.7 or -0.7), y0 + 0.9 + hgt * 0.6, 0), c, SP, SMALL)
				ball(model, "Bloom", 0.45, CF(x, y0 + 1.5 + hgt, 0), Color3.fromRGB(255, 120, 170), t.Order >= 3 and MAT.Neon or SP, SMALL)
			end
		else
			local hedgeH = Y - 1.2
			part(model, "Hedge", V3(X - 0.2, hedgeH, Z), CF(0, y0 + 0.9 + hedgeH / 2, 0), has(id, "Thorn") and darker(c, 0.8) or Color3.fromRGB(80, 170, 70), MAT.LeafyGrass, SOLID)
			part(model, "HedgeTop", V3(X - 0.8, 0.6, Z - 0.4), CF(0, y0 + 0.9 + hedgeH + 0.3, 0), lighter(has(id, "Thorn") and c or Color3.fromRGB(90, 190, 80), 0.1), MAT.LeafyGrass)
			local n = math.min(10, math.floor(X / 1.4))
			for i, x in ipairs(spread(-X / 2, X / 2, n)) do
				local side = (i % 2 == 0) and 1 or -1
				if has(id, "Thorn") then
					part(model, "Thorn", V3(0.3, 1.1, 0.3), CF(x, y0 + Y - 0.2, side * 0.3) * ANG(side * RAD(20), RAD(45), 0), Color3.fromRGB(70, 45, 30), SP, SMALL)
				else
					local fc = ({ c, Color3.fromRGB(255, 230, 90), WHITE, lighter(c, 0.4) })[i % 4 + 1]
					ball(model, "Flower", 0.6, CF(x, y0 + Y - 0.25 - (i % 3) * 0.6, side * (Z / 2)), fc, t.Order >= 3 and MAT.Neon or SP, SMALL)
				end
			end
		end
	else
		local bodyTop = y0 + Y * 0.82
		part(model, "Plinth", V3(X - 0.1, 0.9, Z), CF(0, y0 + 0.45, 0), L.Frame, L.Base, SOLID)
		part(model, "Body", V3(X - 0.3, bodyTop - (y0 + 0.9), Z * 0.8), CF(0, (bodyTop + y0 + 0.9) / 2, 0), L.Main, L.MainMat, SOLID)
		part(model, "Coping", V3(X - 0.1, 0.45, Z + 0.2), CF(0, bodyTop + 0.22, 0), L.Trim, L.TrimMat, SOLID)
		local pil = {}
		local pxs = { -X / 2 + 0.6, X / 2 - 0.6 }
		if X >= 12 then table.insert(pxs, 0) end
		for _, x in ipairs(pxs) do
			table.insert(pil, part(model, "Pilaster", V3(1.2, Y * 0.92, Z + 0.3), CF(x, y0 + Y * 0.46, 0), L.Frame, L.FrameMat, SOLID))
			part(model, "PilasterCap", V3(1.5, 0.4, Z + 0.5), CF(x, y0 + Y * 0.92 + 0.2, 0), L.Trim, L.TrimMat, SMALL)
		end
		if st == "Stone" or st == "Coral" then
			for _, f in ipairs({ -1, 1 }) do
				for k = 1, 2 do
					part(model, "Brickline", V3(X - 1.4, 0.12, 0.06), CF(0, y0 + 0.9 + (bodyTop - y0 - 0.9) * k / 3, f * Z * 0.4), darker(L.Main, 0.8), SP, SMALL)
				end
			end
		end
		if st == "Magma" then
			for _, f in ipairs({ -1, 1 }) do
				for k = 1, 3 do
					local x = -X / 2 + X * k / 4
					part(model, "Crack", V3(0.18, Y * 0.45, 0.06), CF(x, y0 + Y * 0.45, f * Z * 0.41) * ANG(0, 0, RAD((k % 2 == 0) and 25 or -20)), L.Accent, MAT.Neon, SMALL)
				end
			end
		elseif t.Order >= 3 then
			for _, f in ipairs({ -1, 1 }) do
				part(model, "AccentStrip", V3(X - 1.5, 0.2, 0.06), CF(0, y0 + Y * 0.5, f * Z * 0.41), L.Accent, L.AccentMat, SMALL)
			end
		end
		-- top decoration
		local n = math.max(2, math.floor(X / 2.4))
		for i, x in ipairs(spread(-X / 2 + 0.6, X / 2 - 0.6, n)) do
			local ty = bodyTop + 0.45
			if L.Top == "Spike" then
				part(model, "Spike", V3(0.45, 1.5, 0.45), CF(x, ty + 0.6, 0) * ANG(0, RAD(45), RAD((i % 2 == 0) and 8 or -8)), st == "Magma" and L.Accent or L.Trim,
					st == "Magma" and MAT.Neon or L.TrimMat, SMALL)
			elseif L.Top == "Crystal" then
				crystal(model, "Crystal", 0.7, 1.2 + (i % 2) * 0.6, CF(x, ty + 0.6 + (i % 2) * 0.3, 0) * ANG(0, 0, RAD((i % 2 == 0) and 10 or -10)), lighter(c, 0.25),
					t.Glow and MAT.Neon or MAT.Glass, SMALL)
			elseif i % 2 == 1 then
				part(model, "Merlon", V3(1.2, 1.0, Z * 0.85), CF(x, ty + 0.5, 0), L.Main, L.MainMat)
			end
		end
	end
	if t.Light then glowLight(model.PrimaryPart, L.Accent, 12) end
	if t.Particles then sparkles(model.PrimaryPart, L, 3 + t.Order * 0.5, 0.45) end
	if t.Crystals > 0 then
		for i, x in ipairs(spread(-X / 2, X / 2, t.Crystals)) do
			local col = t.Rainbow and RAINBOW[(i - 1) % #RAINBOW + 1] or L.Accent
			crystal(model, "TierCrystal", 0.5, 1.0, CF(x, Y / 2 + 1.8 + (i % 2) * 0.4, 0) * ANG(0, 0, RAD(10)), col, MAT.Neon, SMALL)
		end
	end
end

---------------------------------------------------------------- barricades

local function buildBarricade(item, model)
	local fp = item.Footprint
	hitbox(model, fp)
	local L = look(item)
	local t = L.Tier
	local c = item.Color
	local X, Y, Z = fp.X, fp.Y, fp.Z
	local y0 = -Y / 2
	local id = item.Id .. " " .. item.Name
	if has(id, "Barrel") then
		local d = math.min(Z - 0.2, 2.4)
		local n = math.max(1, math.floor(X / (d + 0.1)))
		local bh = Y * 0.62
		for i = 1, n do
			local x = -X / 2 + (i - 0.5) * X / n
			cylY(model, "Barrel", d, bh, CF(x, y0 + bh / 2, 0), c, MAT.WoodPlanks, SOLID)
			for _, hy in ipairs({ 0.2, 0.8 }) do
				cylY(model, "Hoop", d + 0.1, 0.18, CF(x, y0 + bh * hy, 0), IRON, MAT.Metal, SMALL)
			end
			cylY(model, "Lid", d - 0.2, 0.08, CF(x, y0 + bh + 0.02, 0), darker(c, 0.75), MAT.Wood, SMALL)
		end
		local lh = Y - bh
		cylX(model, "BarrelTop", math.min(lh, d) * 0.95, math.min(X - 0.4, 2.6), CF(0, y0 + bh + lh / 2, 0), darker(c, 0.9), MAT.WoodPlanks, SOLID)
		cylX(model, "Hoop", math.min(lh, d) * 0.95 + 0.1, 0.18, CF(0, y0 + bh + lh / 2, 0), IRON, MAT.Metal, SMALL)
	elseif has(id, "Iron") or has(id, "Gate") then
		for _, s in ipairs({ -1, 1 }) do
			part(model, "GatePost", V3(1, Y, Z), CF(s * (X / 2 - 0.5), 0, 0), IRON, MAT.Metal, SOLID)
			point(model, "PostCap", 0.8, Z, CF(s * (X / 2 - 0.5), Y / 2, 0), L.Trim, L.TrimMat, SMALL)
		end
		for _, hy in ipairs({ 0.2, 0.75 }) do
			part(model, "CrossBar", V3(X - 2, 0.35, 0.35), CF(0, y0 + Y * hy, 0), darker(c, 0.8), MAT.Metal, SOLID)
		end
		local n = math.max(3, math.floor((X - 2) / 0.9))
		for _, x in ipairs(spread(-X / 2 + 1, X / 2 - 1, n)) do
			cylY(model, "Bar", 0.28, Y - 0.6, CF(x, -0.3, 0), c, MAT.Metal, SOLID)
			point(model, "BarTip", 0.32, 0.2, CF(x, Y / 2 - 0.55, 0), L.Trim, L.TrimMat, SMALL)
		end
	elseif has(id, "Bone") then
		part(model, "Mound", V3(X, 0.9, Z), CF(0, y0 + 0.45, 0), Color3.fromRGB(90, 75, 70), MAT.Slate, SOLID)
		part(model, "Spine", V3(X - 2.5, 0.6, 0.6), CF(0.6, y0 + Y - 1.0, 0), c, SP, SOLID)
		for _, x in ipairs(spread(-X / 2 + 1.5, X / 2, 4)) do
			for _, s in ipairs({ -1, 1 }) do
				part(model, "Rib", V3(0.5, Y - 0.8, 0.5), CF(x, y0 + 0.9 + (Y - 1.6) / 2, s * (Z / 2 - 0.6)) * ANG(-s * RAD(14), 0, 0), c, SP, SOLID)
			end
		end
		ball(model, "Skull", 1.9, CF(-X / 2 + 1.1, y0 + 1.9, 0), c, SP, SOLID)
		part(model, "Jaw", V3(1.0, 0.5, 1.4), CF(-X / 2 + 0.5, y0 + 1.2, 0), darker(c, 0.85), SP)
		for _, s in ipairs({ -1, 1 }) do
			ball(model, "Eye", 0.45, CF(-X / 2 + 0.3, y0 + 2.1, s * 0.4), t.Order >= 3 and L.Accent or BLACK, t.Order >= 3 and MAT.Neon or SP, SMALL)
			part(model, "Horn", V3(0.35, 1.3, 0.35), CF(-X / 2 + 1.4, y0 + 3.0, s * 0.6) * ANG(s * RAD(25), 0, RAD(15)), darker(c, 0.8), SP, SMALL)
		end
	elseif L.Style == "Sky" then
		local n = math.max(3, math.floor(X / 1.8))
		for i, x in ipairs(spread(-X / 2, X / 2, n)) do
			local d = math.min(Z + 0.6, Y * 0.7) * (i % 2 == 0 and 1 or 0.8)
			ball(model, "Cloud", d, CF(x, y0 + d / 2 + (i % 2) * 0.6, 0), lighter(c, 0.2), SP, SOLID)
		end
		part(model, "CloudBase", V3(X - 1, Y * 0.35, Z - 0.4), CF(0, y0 + Y * 0.18, 0), lighter(c, 0.1), SP, SOLID)
		for _, x in ipairs({ -X / 4, X / 4 }) do
			part(model, "Bolt", V3(0.25, 1.6, 0.2), CF(x, y0 + 0.3, -Z / 2) * ANG(0, 0, RAD(25)), Color3.fromRGB(255, 240, 120), MAT.Neon, SMALL)
			part(model, "Bolt", V3(0.25, 1.4, 0.2), CF(x + 0.45, y0 - 0.7, -Z / 2) * ANG(0, 0, RAD(-25)), Color3.fromRGB(255, 240, 120), MAT.Neon, SMALL)
		end
	elseif L.Style == "Crystal" then
		part(model, "Base", V3(X, 0.9, Z), CF(0, y0 + 0.45, 0), L.Frame, SP, SOLID)
		part(model, "Core", V3(X - 1.6, Y * 0.45, Z - 0.8), CF(0, y0 + 0.9 + Y * 0.22, 0), darker(c, 0.7), SP, SOLID)
		local n = math.max(4, math.floor(X / 1.6))
		for i, x in ipairs(spread(-X / 2, X / 2, n)) do
			local hgt = Y * (0.55 + 0.35 * ((i * 37) % 10) / 10)
			crystal(model, "Crystal", 0.9, hgt, CF(x, y0 + 0.9 + hgt / 2, ((i % 3) - 1) * 0.5) * ANG(RAD(((i % 3) - 1) * 10), 0, RAD((i % 2 == 0) and 12 or -12)),
				lighter(c, 0.15), t.Glow and MAT.Neon or MAT.Glass, i % 2 == 0 and SOLID or nil)
		end
	elseif L.Style == "Stone" or L.Style == "Marble" then
		local n = math.max(2, math.floor(X / 2.2))
		local bh = (Y - 0.4) / 2
		for row = 0, 1 do
			local m = n - row
			local w = (X - row * 1.2) / m
			for i = 1, m do
				local x = -X / 2 + row * 0.6 + (i - 0.5) * w
				part(model, "Block", V3(w - 0.15, bh - 0.1, Z - row * 0.4), CF(x, y0 + bh / 2 + row * bh, 0), (i + row) % 2 == 0 and c or darker(c, 0.9), L.MainMat == MAT.Marble and MAT.Marble or MAT.Sandstone, SOLID)
			end
		end
		part(model, "CapStone", V3(X - 1.6, 0.4, Z - 0.2), CF(0, Y / 2 - 0.2, 0), L.Trim, L.TrimMat)
	else
		-- crates (and hay bales)
		local hay = has(id, "Hay")
		local n = math.max(1, math.floor(X / 2.6 + 0.3))
		local w = X / n
		local ch = math.min(Y * 0.55, w)
		local mat = hay and MAT.Grass or MAT.WoodPlanks
		local function crate(x, y, cw, chh, zd, col)
			part(model, hay and "Bale" or "Crate", V3(cw - 0.15, chh, zd), CF(x, y, 0), col, mat, SOLID)
			if hay then
				for _, s in ipairs({ -1, 1 }) do
					part(model, "Twine", V3(0.14, chh + 0.04, zd + 0.04), CF(x + s * cw * 0.25, y, 0), Color3.fromRGB(150, 100, 60), MAT.Fabric, SMALL)
				end
			else
				local diag = math.sqrt(cw * cw + chh * chh) - 0.5
				part(model, "Plank", V3(diag, 0.3, 0.12), CF(x, y, -zd / 2 - 0.02) * ANG(0, 0, math.atan2(chh, cw)), darker(col, 0.7), MAT.Wood, SMALL)
				part(model, "Band", V3(cw - 0.1, 0.25, zd + 0.06), CF(x, y + chh / 2 - 0.15, 0), t.Order >= 2 and L.Trim or darker(col, 0.65), t.Order >= 2 and L.TrimMat or MAT.Wood, SMALL)
			end
		end
		for i = 1, n do crate(-X / 2 + (i - 0.5) * w, y0 + ch / 2, w, ch, Z - 0.1, c) end
		local th = Y - ch
		if n >= 2 then
			for i = 1, n - 1 do crate(-X / 2 + i * w, y0 + ch + th / 2, w * 0.9, th, Z - 0.6, darker(c, 0.92)) end
		else
			crate(0, y0 + ch + th / 2, w * 0.7, th, Z - 0.6, darker(c, 0.92))
		end
		if t.Order >= 3 then
			part(model, "AccentStrip", V3(X - 0.6, 0.15, 0.06), CF(0, y0 + ch * 0.25, -Z / 2 - 0.02), L.Accent, L.AccentMat, SMALL)
		end
	end
	if t.Light then glowLight(model.PrimaryPart, L.Accent, 12) end
	if t.Particles then sparkles(model.PrimaryPart, L, 3 + t.Order * 0.5, 0.45) end
	if t.Crystals > 0 then crystalRing(model, L, t.Crystals, math.max(X, Z) * 0.35, Y / 2 + 1.5, 0.45) end
end

---------------------------------------------------------------- mines

local function buildMine(item, model)
	local fp = item.Footprint
	hitbox(model, fp)
	local L = look(item)
	local t = L.Tier
	local c = item.Color
	local X, Y = fp.X, fp.Y
	local y0 = -Y / 2
	local id = item.Id .. " " .. item.Name
	if has(id, "Pit") then
		part(model, "Pit", V3(X - 0.3, 0.1, X - 0.3), CF(0, y0 + 0.05, 0), BLACK, SP)
		for _, b in ipairs({ { V3(X, 0.3, 0.35), CF(0, y0 + 0.15, X / 2 - 0.18) }, { V3(X, 0.3, 0.35), CF(0, y0 + 0.15, -X / 2 + 0.18) },
			{ V3(0.35, 0.3, X), CF(X / 2 - 0.18, y0 + 0.15, 0) }, { V3(0.35, 0.3, X), CF(-X / 2 + 0.18, y0 + 0.15, 0) } }) do
			part(model, "Frame", b[1], b[2], c, MAT.Wood)
		end
		for i = 0, 4 do
			local a = RAD(i * 72)
			part(model, "Stake", V3(0.22, 0.9, 0.22), CF(math.cos(a) * 0.7, y0 + 0.4, math.sin(a) * 0.7) * ANG(0, RAD(45), 0), Color3.fromRGB(225, 205, 160), MAT.Wood, SMALL)
		end
		part(model, "Cover", V3(X * 0.5, 0.08, 0.6), CF(0.4, y0 + 0.3, -0.5) * ANG(0, RAD(30), 0), Color3.fromRGB(110, 160, 70), MAT.Grass, SMALL)
	else
		cylY(model, "Plate", X - 0.2, 0.3, CF(0, y0 + 0.15, 0), IRON, MAT.Metal)
		cylY(model, "PlateTrim", X - 0.5, 0.12, CF(0, y0 + 0.36, 0), L.Trim, L.TrimMat, SMALL)
		if has(id, "Firecracker") then
			for i = 0, 4 do
				local a = RAD(i * 72)
				local r = i == 0 and 0 or 0.5
				cylY(model, "Stick", 0.42, 1.1, CF(math.cos(a) * r, y0 + 0.9, math.sin(a) * r), i % 2 == 0 and c or WHITE, SP, SMALL)
			end
			part(model, "Fuse", V3(0.08, 0.6, 0.08), CF(0, y0 + 1.7, 0) * ANG(0, 0, RAD(20)), BLACK, SP, SMALL)
			ball(model, "Spark", 0.25, CF(0.1, y0 + 2.0, 0), Color3.fromRGB(255, 220, 90), MAT.Neon, SMALL)
		elseif has(id, "Void") then
			ball(model, "Orb", 1.4, CF(0, y0 + 1.0, 0), lighter(c, 0.2), MAT.Neon, SMALL)
			cylY(model, "Ring", 2.0, 0.1, CF(0, y0 + 1.0, 0) * ANG(RAD(20), 0, 0), L.Trim, L.TrimMat, SMALL)
		else
			cylY(model, "Dome", 1.9, 0.45, CF(0, y0 + 0.55, 0), c, MAT.Metal)
			ball(model, "Cap", 1.1, CF(0, y0 + 0.75, 0), c, MAT.Metal, SMALL)
			ball(model, "Button", 0.42, CF(0, y0 + 1.3, 0), t.Order >= 3 and L.Accent or Color3.fromRGB(255, 70, 60), MAT.Neon, SMALL)
			for i = 0, 3 do
				local a = RAD(i * 90 + 45)
				part(model, "Prong", V3(0.22, 0.7, 0.22), CF(math.cos(a) * 1.0, y0 + 0.7, math.sin(a) * 1.0) * ANG(0, -a, RAD(-25)), L.Trim, L.TrimMat, SMALL)
			end
		end
	end
	if t.Light then glowLight(model.PrimaryPart, L.Accent, 8) end
	if t.Particles then sparkles(model.PrimaryPart, L, 3 + t.Order * 0.4, 0.3) end
end

---------------------------------------------------------------- lanterns

local function addLampLight(lamp, item, color)
	local light = Instance.new("PointLight")
	light.Range = math.min(60, item.LightRadius or 35)
	light.Brightness = 2
	light.Color = color
	light.Parent = lamp
end

local function buildLantern(item, model)
	local fp = item.Footprint
	hitbox(model, fp)
	local L = look(item)
	local t = L.Tier
	local c = item.Color
	local X, Y = fp.X, fp.Y
	local y0, top = -Y / 2, Y / 2
	local id = item.Id .. " " .. item.Name
	if has(id, "shroom") then
		cylY(model, "Stem", 1.2, Y - 1.6, CF(0, y0 + (Y - 1.6) / 2, 0), Color3.fromRGB(240, 232, 210), SP, SOLID)
		cylY(model, "Ring", 1.5, 0.3, CF(0, y0 + Y * 0.55, 0), Color3.fromRGB(225, 215, 190), SP, SMALL)
		local cap = cylY(model, "Lamp", X + 1.2, 1.0, CF(0, top - 1.2, 0), c, MAT.Neon)
		ball(model, "CapTop", X + 0.2, CF(0, top - 1.05, 0), darker(c, 0.85), SP)
		for i = 0, 3 do
			local a = RAD(i * 90 + 20)
			ball(model, "Spot", 0.5, CF(math.cos(a) * 1.2, top - 0.4, math.sin(a) * 1.2), WHITE, SP, SMALL)
		end
		addLampLight(cap, item, c)
	else
		local spirit = L.Style == "Bone"
		part(model, "Base", V3(X - 0.4, 0.6, X - 0.4), CF(0, y0 + 0.3, 0), L.Frame, L.Base, SOLID)
		part(model, "BaseTrim", V3(X - 0.9, 0.3, X - 0.9), CF(0, y0 + 0.75, 0), L.Trim, L.TrimMat)
		local postH = Y - 3.4
		cylY(model, "Post", 0.6, postH, CF(0, y0 + 0.9 + postH / 2, 0), L.Frame, L.Style == "Wood" and MAT.Wood or MAT.Metal, SOLID)
		local hy = y0 + 0.9 + postH
		part(model, "LampBase", V3(1.8, 0.3, 1.8), CF(0, hy + 0.15, 0), L.Trim, L.TrimMat)
		local lampColor = spirit and lighter(c, 0.3) or lighter(c:Lerp(Color3.fromRGB(255, 220, 140), 0.5), 0.2)
		local lamp = ball(model, "Lamp", 1.2, CF(0, hy + 1.05, 0), lampColor, MAT.Neon, SMALL)
		if not spirit then
			for _, s in ipairs({ { 1, 1 }, { 1, -1 }, { -1, 1 }, { -1, -1 } }) do
				part(model, "Cage", V3(0.16, 1.5, 0.16), CF(s[1] * 0.72, hy + 1.05, s[2] * 0.72), L.Trim, L.TrimMat, SMALL)
			end
			part(model, "LampGlass", V3(1.4, 1.4, 1.4), CF(0, hy + 1.05, 0), lighter(lampColor, 0.4), MAT.Glass, { transp = 0.6, shadow = false })
		else
			cylY(model, "Wisp", 1.7, 0.1, CF(0, hy + 1.05, 0) * ANG(RAD(25), 0, 0), lampColor, MAT.Neon, { transp = 0.4, shadow = false })
		end
		part(model, "LampRoof", V3(2.0, 0.35, 2.0), CF(0, hy + 1.95, 0), L.Frame, L.FrameMat)
		point(model, "Finial", 0.6, 0.6, CF(0, hy + 2.35, 0), L.Trim, L.TrimMat, SMALL)
		addLampLight(lamp, item, lampColor)
	end
	if t.Particles then sparkles(model.PrimaryPart, L, 3 + t.Order * 0.4, 0.35) end
	if t.Crystals > 0 then crystalRing(model, L, t.Crystals, 1.8, top - 1, 0.35) end
end

---------------------------------------------------------------- mutation look

local function addMutationEffect(model, mutationId)
	local m = mutationId and Mutations.ById[mutationId]
	if not m then return end
	local hb = model.PrimaryPart
	local pe = Instance.new("ParticleEmitter")
	pe.Name = "MutationFx"
	pe.Rate = 6
	pe.Lifetime = NumberRange.new(0.8, 1.4)
	pe.Speed = NumberRange.new(1, 2)
	pe.SpreadAngle = Vector2.new(180, 180)
	pe.Size = NumberSequence.new(0.35, 0)
	pe.LightEmission = 0.8
	if m.Id == "Rainbow" then
		pe.Color = rainbowSeq()
	else
		pe.Color = ColorSequence.new(m.Color)
	end
	if m.Id == "Shadow" then pe.LightEmission = 0 pe.Size = NumberSequence.new(0.8, 0) end
	if m.Id == "Void" then pe.Rate = 14 end
	pe.Parent = hb
	for _, p in ipairs(model:GetDescendants()) do
		if p:IsA("BasePart") and p ~= hb and p.Transparency < 1 and p.Material ~= Enum.Material.Neon then
			p.Color = p.Color:Lerp(m.Color, 0.35)
			if m.Id == "Golden" then p.Material = Enum.Material.Metal p.Reflectance = 0.15 end
		end
	end
end

-- Returns a Model (not parented) centered on the origin, or nil for weapons.
function ItemModels.Build(item, mutationId: string?)
	local model = Instance.new("Model")
	model.Name = item.Id
	if item.Category == "Turret" then
		buildTurret(item, model)
	elseif item.Category == "Structure" then
		local k = item.Kind
		if k == "Room" then buildRoom(item, model)
		elseif k == "Platform" then buildPlatform(item, model)
		elseif k == "Wall" then buildWall(item, model)
		elseif k == "Barricade" then buildBarricade(item, model)
		elseif k == "Mine" then buildMine(item, model)
		elseif k == "Lantern" then buildLantern(item, model)
		else
			hitbox(model, item.Footprint)
			part(model, "Block", item.Footprint, CFrame.new(), item.Color, SP, SOLID)
		end
	else
		model:Destroy()
		return nil
	end
	addMutationEffect(model, mutationId)
	return model
end

---------------------------------------------------------------- weapons

local WEAPON_KEYS = {
	{ "Crossbow", "Crossbow" }, { "Flail", "Flail" }, { "bow", "Bow" }, { "Bow", "Bow" },
	{ "Pistol", "Gun" }, { "Musket", "Gun" }, { "Rifle", "Gun" }, { "Carbine", "Gun" }, { "Driver", "Gun" },
	{ "Blower", "Blower" }, { "Cannon", "Launcher" }, { "Launcher", "Launcher" },
	{ "Staff", "Staff" }, { "Scepter", "Staff" }, { "Wand", "Staff" },
	{ "Sling", "Sling" }, { "Boomerang", "Boomerang" },
	{ "Javelin", "Spear" }, { "Harpoon", "Spear" }, { "Lance", "Spear" }, { "Spear", "Spear" }, { "Trident", "Trident" },
	{ "Glaive", "Glaive" }, { "Scythe", "Scythe" }, { "Sickle", "Scythe" }, { "Crescent", "Scythe" },
	{ "Whip", "Whip" }, { "Dagger", "Dagger" }, { "Axe", "Axe" }, { "Hammer", "Hammer" }, { "hammer", "Hammer" },
	{ "Club", "Club" }, { "Mace", "Mace" }, { "Ladle", "Ladle" }, { "Rolling Pin", "Pin" }, { "Anchor", "Anchor" },
	{ "Greatsword", "Greatsword" }, { "Rapier", "Rapier" }, { "Scimitar", "Scimitar" },
}
-- Held pointing forward (identity grip: -Z forward, +Y up). Everything else is held upright
-- (grip turned -90 degrees about X: the weapon's -Z points up, -Y faces forward).
local FORWARD = { Gun = true, Blower = true, Launcher = true, Bow = true, Crossbow = true }

local function weaponType(item)
	if item.Style then return item.Style end
	local name = item.Name or item.Id
	for _, k in ipairs(WEAPON_KEYS) do
		if has(name, k[1]) then return k[2] end
	end
	return item.Kind == "Ranged" and "Gun" or "Sword"
end

local WEAPON = {}

-- upright builders: grip along Z around the origin, business end toward -Z, front edge toward -Y.
-- Each returns muzzle (Vector3), gem CFrame, fx part.
local function shaft(add, h, len, color, mat)
	h.Size = V3(0.3, 0.3, 1.4)
	h.Color, h.Material = color or WOOD, mat or MAT.Wood
	return add("Shaft", V3(0.28, 0.28, len), CF(0, 0, -0.7 - len / 2), color or WOOD, mat or MAT.Wood)
end

local function swordLike(kind)
	return function(add, h, L, item)
		local c, t = L.Item, L.Tier
		h.Size, h.Color, h.Material = V3(0.3, 0.3, 1.3), LEATHER, MAT.Fabric
		local range = (item.Stats and item.Stats.Range) or 7
		local len = math.clamp(range * 0.42, 2.6, 4.4)
		local wide, thin = 0.75, 0.18
		if kind == "Greatsword" then len += 1 wide = 1.15 end
		if kind == "Rapier" then wide, thin = 0.3, 0.12 len += 0.4 end
		if kind == "Dagger" then len, wide = 1.6, 0.5 end
		local z0 = -0.65
		local bz = z0 - 0.32
		add("Pommel", V3(0.45, 0.45, 0.45), CF(0, 0, 0.75), L.Trim, L.TrimMat, BALL)
		add("Guard", V3(0.42, wide + 1.0, 0.32), CF(0, 0, z0 - 0.16), L.Trim, L.TrimMat)
		local blade
		if kind == "Scimitar" then
			blade = add("Blade", V3(thin, wide, len * 0.55), CF(0, 0, bz - len * 0.275), c, MAT.Metal)
			add("Blade2", V3(thin, wide * 0.9, len * 0.5), CF(0, 0.15, bz - len * 0.55 - len * 0.22) * ANG(RAD(12), 0, 0), c, MAT.Metal)
			add("Edge", V3(thin + 0.04, 0.12, len * 0.55), CF(0, -wide / 2, bz - len * 0.275), lighter(c, 0.6), MAT.Metal)
		else
			blade = add("Blade", V3(thin, wide, len), CF(0, 0, bz - len / 2), c, MAT.Metal)
			add("Edge", V3(thin + 0.04, 0.12, len), CF(0, -wide / 2, bz - len / 2), lighter(c, 0.6), MAT.Metal)
			add("Tip", V3(thin, wide * 0.71, wide * 0.71), CF(0, 0, bz - len) * ANG(RAD(45), 0, 0), c, MAT.Metal)
		end
		add("Fuller", V3(thin + 0.05, wide * 0.22, len * 0.6), CF(0, 0, bz - len * 0.38), t.Order >= 3 and L.Accent or darker(c, 0.7), t.Order >= 3 and MAT.Neon or MAT.Metal)
		return V3(0, 0, bz - len), CF(0, 0, z0 - 0.16), blade
	end
end
WEAPON.Sword = swordLike("Sword")
WEAPON.Greatsword = swordLike("Greatsword")
WEAPON.Rapier = swordLike("Rapier")
WEAPON.Dagger = swordLike("Dagger")
WEAPON.Scimitar = swordLike("Scimitar")

WEAPON.Axe = function(add, h, L)
	local c = L.Item
	shaft(add, h, 2.2)
	local hz = -2.6
	add("Socket", V3(0.5, 0.6, 0.8), CF(0, 0, hz), IRON, MAT.Metal)
	local blade = add("Blade", V3(0.2, 1.3, 1.5), CF(0, -0.85, hz), c, MAT.Metal)
	add("Edge", V3(0.24, 0.22, 1.75), CF(0, -1.5, hz), lighter(c, 0.6), MAT.Metal)
	add("Back", V3(0.3, 0.6, 0.5), CF(0, 0.55, hz), L.Trim, L.TrimMat)
	add("Cap", V3(0.4, 0.4, 0.4), CF(0, 0, -3.05), L.Trim, L.TrimMat, BALL)
	return V3(0, -1.5, hz), CF(0, 0, hz + 0.45), blade
end

WEAPON.Hammer = function(add, h, L)
	local c, t = L.Item, L.Tier
	shaft(add, h, 2.4, darker(c, 0.5), MAT.Wood)
	local hz = -3.4
	local head = add("HammerHead", V3(1.0, 2.0, 1.1), CF(0, 0, hz), c, MAT.Metal)
	for _, s in ipairs({ -1, 1 }) do
		add("Face", V3(1.15, 0.25, 1.25), CF(0, s * 1.05, hz), L.Trim, L.TrimMat)
	end
	add("Band", V3(1.06, 0.3, 1.16), CF(0, 0, hz), t.Order >= 3 and L.Accent or darker(c, 0.7), t.Order >= 3 and MAT.Neon or MAT.Metal)
	return V3(0, -1.1, hz), CF(0, 0, hz + 0.75), head
end

WEAPON.Club = function(add, h, L)
	local c = L.Item
	h.Size, h.Color, h.Material = V3(0.32, 0.32, 1.4), darker(c, 0.75), MAT.Wood
	add("Mid", V3(1.4, 0.55, 0.55), CF(0, 0, -1.3) * ANG(0, RAD(90), 0), c, MAT.Wood, CYL)
	local head = add("Club", V3(1.6, 0.85, 0.85), CF(0, 0, -2.6) * ANG(0, RAD(90), 0), c, MAT.Wood, CYL)
	add("End", V3(0.9, 0.9, 0.9), CF(0, 0, -3.4), c, MAT.Wood, BALL)
	for _, s in ipairs({ -1, 1 }) do
		add("Nail", V3(0.12, 0.5, 0.12), CF(0, s * 0.5, -2.8), SILVER, MAT.Metal)
	end
	return V3(0, 0, -3.4), CF(0, 0, -0.75), head
end

WEAPON.Mace = function(add, h, L)
	local c = L.Item
	shaft(add, h, 1.8, IRON, MAT.Metal)
	add("Collar", V3(0.5, 0.5, 0.5), CF(0, 0, -2.4), L.Trim, L.TrimMat, BALL)
	local head = add("MaceHead", V3(1.15, 1.15, 1.15), CF(0, 0, -3.0), c, MAT.Metal, BALL)
	for _, d in ipairs({ V3(0.55, 0, 0), V3(-0.55, 0, 0), V3(0, 0.55, 0), V3(0, -0.55, 0), V3(0, 0, -0.55) }) do
		add("Spike", V3(0.3, 0.3, 0.3), CF(V3(0, 0, -3.0) + d) * ANG(RAD(45), RAD(45), 0), L.Trim, L.TrimMat)
	end
	return V3(0, 0, -3.6), CF(0, 0, -2.4), head
end

WEAPON.Ladle = function(add, h, L)
	local c = L.Item
	shaft(add, h, 1.8, c, MAT.Metal)
	h.Color = darker(c, 0.6)
	local bowl = add("Bowl", V3(1.1, 1.1, 1.1), CF(0, -0.3, -2.8), c, MAT.Metal, BALL)
	add("Rim", V3(0.12, 1.2, 1.2), CF(0, -0.3, -2.8) * ANG(0, 0, RAD(90)), lighter(c, 0.3), MAT.Metal, CYL)
	return V3(0, -0.3, -2.8), CF(0, 0, 0.6), bowl
end

WEAPON.Pin = function(add, h, L)
	local c = L.Item
	h.Size, h.Color, h.Material = V3(0.3, 0.3, 1.0), darker(c, 0.8), MAT.Wood
	local roll = add("Roller", V3(2.6, 0.9, 0.9), CF(0, 0, -1.9) * ANG(0, RAD(90), 0), c, MAT.Wood, CYL)
	add("Handle2", V3(0.9, 0.3, 0.3), CF(0, 0, -3.6) * ANG(0, RAD(90), 0), darker(c, 0.8), MAT.Wood, CYL)
	add("Knob", V3(0.4, 0.4, 0.4), CF(0, 0, -4.1), darker(c, 0.7), MAT.Wood, BALL)
	return V3(0, 0, -3.2), CF(0, 0, 0.5), roll
end

WEAPON.Anchor = function(add, h, L)
	local c = L.Item
	shaft(add, h, 2.8, c, MAT.Metal)
	add("Ring", V3(0.15, 0.7, 0.7), CF(0, 0, 0.95) * ANG(0, 0, RAD(90)), L.Trim, L.TrimMat, CYL)
	add("Stock", V3(0.3, 1.6, 0.3), CF(0, 0, -1.0), L.Trim, L.TrimMat)
	local crown = add("Crown", V3(0.5, 0.5, 0.5), CF(0, 0, -3.5), c, MAT.Metal, BALL)
	for _, s in ipairs({ -1, 1 }) do
		add("Arm", V3(0.3, 1.4, 0.3), CF(0, s * 0.6, -3.3) * ANG(s * RAD(-40), 0, 0), c, MAT.Metal)
		add("Fluke", V3(0.2, 0.5, 0.5), CF(0, s * 1.15, -2.85) * ANG(RAD(45), 0, 0), L.Trim, L.TrimMat)
	end
	return V3(0, 0, -3.6), CF(0, 0, -1.0), crown
end

WEAPON.Flail = function(add, h, L)
	local c, t = L.Item, L.Tier
	h.Size, h.Color, h.Material = V3(0.32, 0.32, 1.6), darker(c, 0.6), MAT.Wood
	add("Cap", V3(0.45, 0.45, 0.45), CF(0, 0, -0.9), L.Trim, L.TrimMat, BALL)
	for i = 1, 3 do
		add("Link", V3(0.22, 0.22, 0.22), CF(0, -0.15 * i, -0.95 - i * 0.4), IRON, MAT.Metal, BALL)
	end
	local ballP = add("FlailBall", V3(1.0, 1.0, 1.0), CF(0, -0.6, -2.7), c, t.Order >= 4 and MAT.Neon or MAT.Metal, BALL)
	for _, d in ipairs({ V3(0.48, 0, 0), V3(-0.48, 0, 0), V3(0, 0.48, 0), V3(0, -0.48, 0), V3(0, 0, -0.48) }) do
		add("Spike", V3(0.26, 0.26, 0.26), CF(V3(0, -0.6, -2.7) + d) * ANG(RAD(45), RAD(45), 0), L.Trim, L.TrimMat)
	end
	return V3(0, -0.6, -2.7), CF(0, 0, -0.9), ballP
end

local function polearm(kind)
	return function(add, h, L)
		local c, t = L.Item, L.Tier
		shaft(add, h, 3.6, kind == "Glaive" and darker(c, 0.5) or WOOD, MAT.Wood)
		local tz = -4.3
		add("Collar", V3(0.45, 0.45, 0.45), CF(0, 0, tz + 0.1), L.Trim, L.TrimMat, BALL)
		local headP
		if kind == "Trident" then
			add("Fork", V3(0.22, 1.3, 0.25), CF(0, 0, tz - 0.2), c, MAT.Metal)
			for _, y in ipairs({ -0.55, 0, 0.55 }) do
				local p = add("Prong", V3(0.16, 0.16, 1.2), CF(0, y, tz - 0.9), c, MAT.Metal)
				add("ProngTip", V3(0.16, 0.28, 0.28), CF(0, y, tz - 1.5) * ANG(RAD(45), 0, 0), lighter(c, 0.4), MAT.Metal)
				if y == 0 then headP = p end
			end
			return V3(0, 0, tz - 1.6), CF(0, 0, tz + 0.1), headP
		elseif kind == "Glaive" then
			headP = add("GlaiveBlade", V3(0.16, 0.85, 2.0), CF(0, -0.25, tz - 1.0), c, MAT.Metal)
			add("Edge", V3(0.2, 0.14, 2.0), CF(0, -0.68, tz - 1.0), lighter(c, 0.6), MAT.Metal)
			add("GlaiveTip", V3(0.16, 0.6, 0.6), CF(0, -0.25, tz - 2.0) * ANG(RAD(45), 0, 0), c, MAT.Metal)
			add("Hook", V3(0.16, 0.5, 0.5), CF(0, 0.35, tz - 0.4) * ANG(RAD(45), 0, 0), L.Trim, L.TrimMat)
			return V3(0, -0.25, tz - 2.2), CF(0, 0, tz + 0.1), headP
		end
		headP = add("SpearHead", V3(0.16, 0.65, 1.3), CF(0, 0, tz - 0.7), c, MAT.Metal)
		add("SpearTip", V3(0.16, 0.46, 0.46), CF(0, 0, tz - 1.35) * ANG(RAD(45), 0, 0), c, MAT.Metal)
		add("Spine", V3(0.2, 0.14, 1.2), CF(0, 0, tz - 0.7), t.Order >= 3 and L.Accent or lighter(c, 0.4), t.Order >= 3 and MAT.Neon or MAT.Metal)
		return V3(0, 0, tz - 1.6), CF(0, 0, tz + 0.1), headP
	end
end
WEAPON.Spear = polearm("Spear")
WEAPON.Trident = polearm("Trident")
WEAPON.Glaive = polearm("Glaive")

WEAPON.Scythe = function(add, h, L, item)
	local c, t = L.Item, L.Tier
	local short = has(item.Name or "", "Sickle")
	local len = short and 0.6 or 3.4
	shaft(add, h, len, darker(c, 0.45), MAT.Wood)
	local tz = -0.7 - len
	add("Collar", V3(0.45, 0.45, 0.45), CF(0, 0, tz), L.Trim, L.TrimMat, BALL)
	local s = short and 0.7 or 1
	local blade
	for i, seg in ipairs({ { -0.5, 0.0, 0 }, { -1.3, 0.25, 22 }, { -1.95, 0.75, 50 } }) do
		local p = add("Blade", V3(0.14, 0.95 * s, 0.6 * s), CF(0, seg[1] * s, tz - 0.2 + seg[2] * s) * ANG(RAD(-seg[3]), 0, 0), i == 1 and c or c:Lerp(WHITE, 0.1 * i), MAT.Metal)
		if i == 1 then blade = p end
	end
	add("Edge", V3(0.18, 1.6 * s, 0.12), CF(0, -1.1 * s, tz + 0.15 * s) * ANG(RAD(-15), 0, 0), t.Order >= 3 and L.Accent or lighter(c, 0.6), t.Order >= 3 and MAT.Neon or MAT.Metal)
	return V3(0, -1.6 * s, tz), CF(0, 0, tz), blade
end

WEAPON.Whip = function(add, h, L)
	local c = L.Item
	h.Size, h.Color, h.Material = V3(0.32, 0.32, 1.3), LEATHER, MAT.Fabric
	add("Cap", V3(0.4, 0.4, 0.4), CF(0, 0, -0.75), L.Trim, L.TrimMat, BALL)
	local last
	for i = 1, 5 do
		local d = 0.3 - i * 0.035
		last = add("Lash", V3(0.75, d, d), CF(0, -0.12 * i * i * 0.3, -0.75 - i * 0.7) * ANG(0, RAD(90), 0) * ANG(0, 0, RAD(i * 4)), c, MAT.Fabric, CYL)
	end
	add("Tip", V3(0.22, 0.22, 0.22), CF(0, -0.9, -4.3), L.Accent, L.AccentMat, BALL)
	return V3(0, -0.9, -4.3), CF(0, 0, -0.75), last
end

WEAPON.Staff = function(add, h, L, item)
	local c, t = L.Item, L.Tier
	local scepter = has(item.Name or "", "Scepter")
	local len = scepter and 1.6 or 3.2
	shaft(add, h, len, darker(c, 0.45), scepter and MAT.Metal or MAT.Wood)
	local tz = -0.7 - len
	add("Collar", V3(0.5, 0.5, 0.25), CF(0, 0, tz) * ANG(0, RAD(90), 0), L.Trim, L.TrimMat, CYL)
	for i = 0, 2 do
		add("Claw", V3(0.14, 0.14, 0.9), CF(0, 0, tz - 0.3) * ANG(0, 0, RAD(i * 120)) * CF(0, 0.35, -0.35) * ANG(RAD(-25), 0, 0), L.Trim, L.TrimMat)
	end
	local orb = add("Orb", V3(0.75, 0.75, 0.75), CF(0, 0, tz - 0.75), lighter(c, 0.25), MAT.Neon, BALL)
	if scepter then
		add("Crown", V3(0.9, 0.9, 0.12), CF(0, 0, tz - 0.3) * ANG(0, RAD(90), 0), GOLD, MAT.Metal, CYL)
	end
	return V3(0, 0, tz - 0.75), CF(0, 0, tz + 0.2), orb
end

WEAPON.Sling = function(add, h, L)
	local c = L.Item
	h.Size, h.Color, h.Material = V3(0.32, 0.32, 1.2), WOOD, MAT.Wood
	for _, s in ipairs({ -1, 1 }) do
		add("Fork", V3(0.25, 0.25, 0.9), CF(0, s * 0.35, -0.9) * ANG(s * RAD(25), 0, 0), WOOD, MAT.Wood)
	end
	add("Band", V3(0.06, 0.95, 0.06), CF(0, 0, -1.3), c, MAT.Fabric)
	local pebble = add("Pebble", V3(0.35, 0.35, 0.35), CF(0, 0.15, -1.3), Color3.fromRGB(150, 140, 130), MAT.Slate, BALL)
	return V3(0, 0, -1.4), CF(0, 0, 0.4), pebble
end

WEAPON.Boomerang = function(add, h, L)
	local c, t = L.Item, L.Tier
	h.Size, h.Color, h.Material = V3(0.25, 0.6, 1.2), c, SP
	local arm = add("Arm", V3(0.25, 0.6, 1.4), CF(0, -0.5, -0.9) * ANG(RAD(-60), 0, 0), c, SP)
	add("Elbow", V3(0.27, 0.62, 0.62), CF(0, 0, -0.55), t.Order >= 2 and L.Trim or darker(c, 0.8), SP)
	add("Stripe", V3(0.28, 0.15, 1.0), CF(0, -0.5, -0.9) * ANG(RAD(-60), 0, 0), L.Accent, L.AccentMat)
	return V3(0, -1.0, -1.2), CF(0, 0, -0.55), arm
end

-- forward builders: grip vertical at the origin, barrel along -Z above it.
WEAPON.Gun = function(add, h, L, item)
	local c, t = L.Item, L.Tier
	local name = item.Name or ""
	local pistol = has(name, "Pistol")
	local musket = has(name, "Musket")
	local energy = not pistol and not musket
	h.Size, h.Color, h.Material = V3(0.32, 0.95, 0.45), musket and WOOD or darker(c, 0.5), musket and MAT.Wood or SP
	local blen = pistol and 1.2 or (musket and 3.2 or 2.2)
	add("Body", V3(0.42, 0.6, 1.5), CF(0, 0.65, -0.35), c, musket and MAT.Wood or SP)
	local barrel = add("Barrel", V3(blen, 0.28, 0.28), CF(0, 0.75, -1.1 - blen / 2) * ANG(0, RAD(90), 0), musket and IRON or darker(c, 0.5), MAT.Metal, CYL)
	add("MuzzleRing", V3(0.2, 0.4, 0.4), CF(0, 0.75, -1.1 - blen) * ANG(0, RAD(90), 0), L.Trim, L.TrimMat, CYL)
	add("Sight", V3(0.12, 0.2, 0.25), CF(0, 1.02, -0.9), L.Trim, L.TrimMat)
	add("Trigger", V3(0.1, 0.3, 0.1), CF(0, 0.15, -0.3), IRON, MAT.Metal)
	if not pistol then
		add("Stock", V3(0.36, 0.6, 1.3), CF(0, 0.45, 0.95), musket and WOOD or darker(c, 0.6), musket and MAT.Wood or SP)
	end
	if energy or t.Glow then
		for i = 1, 2 do
			add("Coil", V3(0.15, 0.45, 0.45), CF(0, 0.75, -1.3 - i * blen * 0.25) * ANG(0, RAD(90), 0), L.Accent, MAT.Neon, CYL)
		end
		add("Cell", V3(0.46, 0.18, 0.7), CF(0, 0.7, -0.2), L.Accent, MAT.Neon)
	end
	return V3(0, 0.75, -1.2 - blen), CF(0, 1.0, -0.35), barrel
end

WEAPON.Blower = function(add, h, L)
	local c = L.Item
	h.Size, h.Color, h.Material = V3(0.3, 0.7, 0.4), darker(c, 0.6), MAT.Wood
	local tube = add("Tube", V3(3.0, 0.35, 0.35), CF(0, 0.45, -1.0) * ANG(0, RAD(90), 0), c, MAT.Wood, CYL)
	for _, z in ipairs({ -0.2, -1.4, -2.3 }) do
		add("Wrap", V3(0.15, 0.4, 0.4), CF(0, 0.45, z) * ANG(0, RAD(90), 0), L.Trim, L.TrimMat, CYL)
	end
	return V3(0, 0.45, -2.55), CF(0, 0.45, 0.45), tube
end

WEAPON.Launcher = function(add, h, L)
	local c, t = L.Item, L.Tier
	h.Size, h.Color, h.Material = V3(0.32, 0.9, 0.45), darker(c, 0.45), SP
	local tube = add("Tube", V3(2.8, 0.85, 0.85), CF(0, 0.8, -0.5) * ANG(0, RAD(90), 0), c, MAT.Metal, CYL)
	add("FrontRing", V3(0.35, 1.05, 1.05), CF(0, 0.8, -1.85) * ANG(0, RAD(90), 0), L.Trim, L.TrimMat, CYL)
	add("BackRing", V3(0.3, 0.95, 0.95), CF(0, 0.8, 0.85) * ANG(0, RAD(90), 0), darker(c, 0.6), MAT.Metal, CYL)
	add("Bore", V3(0.05, 0.65, 0.65), CF(0, 0.8, -2.03) * ANG(0, RAD(90), 0), BLACK, SP, CYL)
	add("Sight", V3(0.15, 0.35, 0.35), CF(0.35, 1.3, -0.6), L.Trim, L.TrimMat)
	add("FrontGrip", V3(0.25, 0.7, 0.3), CF(0, 0.2, -1.1), darker(c, 0.45), SP)
	if t.Order >= 3 then
		add("Glow", V3(0.15, 0.9, 0.9), CF(0, 0.8, -1.2) * ANG(0, RAD(90), 0), L.Accent, MAT.Neon, CYL)
	end
	return V3(0, 0.8, -2.1), CF(0, 1.25, -0.2), tube
end

WEAPON.Bow = function(add, h, L, item)
	local c, t = L.Item, L.Tier
	local name = item.Name or ""
	local total = has(name, "Longbow") and 4.6 or (has(name, "Shortbow") and 2.8 or 3.6)
	h.Size, h.Color, h.Material = V3(0.3, 0.8, 0.35), LEATHER, MAT.Fabric
	local lb = (total - 0.8) / 2
	local a = RAD(18)
	local tipY, tipZ = 0.4 + lb * math.cos(a), lb * math.sin(a)
	local limb
	for _, s in ipairs({ 1, -1 }) do
		limb = add("Limb", V3(0.22, lb, 0.3), CF(0, s * (0.4 + lb / 2 * math.cos(a)), lb / 2 * math.sin(a)) * ANG(s * a, 0, 0), c, MAT.Wood)
		add("LimbTip", V3(0.28, 0.28, 0.28), CF(0, s * tipY, tipZ), L.Trim, L.TrimMat, BALL)
	end
	add("String", V3(0.05, tipY * 2, 0.05), CF(0, 0, tipZ), t.Glow and L.Accent or Color3.fromRGB(245, 240, 225), t.Glow and MAT.Neon or SP)
	add("Arrow", V3(0.08, 0.08, 2.0), CF(0, 0.05, tipZ - 1.0), Color3.fromRGB(235, 220, 190), MAT.Wood)
	add("ArrowHead", V3(0.25, 0.08, 0.25), CF(0, 0.05, tipZ - 2.0) * ANG(0, RAD(45), 0), t.Order >= 3 and L.Accent or SILVER, t.Order >= 3 and MAT.Neon or MAT.Metal)
	return V3(0, 0.05, tipZ - 2.1), CF(0, 0, -0.2), limb
end

WEAPON.Crossbow = function(add, h, L)
	local c, t = L.Item, L.Tier
	h.Size, h.Color, h.Material = V3(0.3, 0.8, 0.4), WOOD, MAT.Wood
	local stock = add("Stock", V3(0.35, 0.38, 2.4), CF(0, 0.55, -0.5), c, MAT.Wood)
	for _, s in ipairs({ -1, 1 }) do
		add("Prod", V3(1.2, 0.2, 0.25), CF(s * 0.62, 0.6, -1.45) * ANG(0, -s * RAD(20), 0), darker(c, 0.6), MAT.Metal)
	end
	add("String", V3(2.2, 0.04, 0.04), CF(0, 0.6, -1.2), Color3.fromRGB(245, 240, 225), SP)
	add("Bolt", V3(0.08, 0.08, 1.5), CF(0, 0.78, -1.1), Color3.fromRGB(235, 220, 190), MAT.Wood)
	add("BoltHead", V3(0.22, 0.08, 0.22), CF(0, 0.78, -1.85) * ANG(0, RAD(45), 0), t.Order >= 3 and L.Accent or SILVER, t.Order >= 3 and MAT.Neon or MAT.Metal)
	add("Nose", V3(0.45, 0.45, 0.3), CF(0, 0.55, -1.75), L.Trim, L.TrimMat)
	return V3(0, 0.78, -2.0), CF(0, 0.55, 0.3), stock
end

-- Weapon Tool with a chunky handheld model (all parts welded to the Handle).
function ItemModels.BuildWeaponTool(item, mutationId: string?)
	local tool = Instance.new("Tool")
	tool.Name = item.Name
	tool.CanBeDropped = false
	tool.RequiresHandle = true
	tool.ToolTip = item.Name
	local L = look(item)
	local t = L.Tier
	local wtype = weaponType(item)
	local build = WEAPON[wtype] or (item.Kind == "Ranged" and WEAPON.Gun or WEAPON.Sword)
	local handle = Instance.new("Part")
	handle.Name = "Handle"
	handle.Size = V3(0.3, 0.3, 1.4)
	handle.CFrame = CFrame.new()
	handle.Color = WOOD
	handle.Material = MAT.Wood
	handle.CanCollide = false
	handle.CanQuery = false
	handle.Massless = true
	handle.TopSurface = Enum.SurfaceType.Smooth
	handle.BottomSurface = Enum.SurfaceType.Smooth
	handle.Parent = tool
	local function add(name, size, cf, color, material, shape)
		local p = Instance.new("Part")
		p.Name = name
		if shape then p.Shape = shape end
		p.Size = size
		p.CFrame = cf
		p.Color = color
		p.Material = material or SP
		p.CanCollide = false
		p.CanQuery = false
		p.CanTouch = false
		p.Massless = true
		p.CastShadow = size.Magnitude > 1.2
		p.TopSurface = Enum.SurfaceType.Smooth
		p.BottomSurface = Enum.SurfaceType.Smooth
		local w = Instance.new("WeldConstraint")
		w.Part0 = handle
		w.Part1 = p
		w.Parent = p
		p.Parent = tool
		return p
	end
	local muzzlePos, gemCF, fxPart = build(add, handle, L, item)
	if FORWARD[wtype] then
		tool.Grip = CFrame.new()
	else
		tool.Grip = CF(0, 0, handle.Size.Z * 0.2) * ANG(RAD(-90), 0, 0)
	end
	-- tier decoration
	if t.Order >= 3 and gemCF then
		local g = add("TierGem", V3(0.3, 0.3, 0.3), gemCF * CF(0.18, 0, 0) * ANG(RAD(45), RAD(45), 0), L.Accent, MAT.Neon)
		g.CastShadow = false
	end
	if t.Light then glowLight(fxPart or handle, L.Accent, 7) end
	if t.Particles then sparkles(fxPart or handle, L, 4 + t.Order * 0.4, 0.25) end
	local muzzle = Instance.new("Attachment")
	muzzle.Name = "Muzzle"
	muzzle.Position = muzzlePos or V3(0, 0, -2)
	muzzle.Parent = handle
	tool:SetAttribute("ItemId", item.Id)
	tool:SetAttribute("Kind", item.Kind)
	tool:SetAttribute("WeaponType", wtype)
	local m = mutationId and Mutations.ById[mutationId]
	if m then
		for _, p in ipairs(tool:GetChildren()) do
			if p:IsA("BasePart") and p.Material ~= MAT.Neon then p.Color = p.Color:Lerp(m.Color, 0.4) end
		end
		local pe = Instance.new("ParticleEmitter")
		pe.Name = "MutationFx"
		pe.Rate = 5
		pe.Lifetime = NumberRange.new(0.6, 1)
		pe.Speed = NumberRange.new(0.5, 1)
		pe.Size = NumberSequence.new(0.25, 0)
		pe.LightEmission = 0.8
		pe.Color = m.Id == "Rainbow" and rainbowSeq() or ColorSequence.new(m.Color)
		pe.Parent = fxPart or handle
	end
	return tool
end

-- Hitbox size an item will have when placed.
function ItemModels.Size(item): Vector3
	if item.Category == "Turret" then return GameConfig.Placement.TurretSize end
	if item.Kind == "Platform" then return Vector3.new(item.Footprint.X, (item.Height or 6) + 1, item.Footprint.Z) end
	return item.Footprint
end

return ItemModels
