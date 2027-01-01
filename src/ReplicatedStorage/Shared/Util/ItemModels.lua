-- ItemModels: procedural chunky low-poly models for turrets and structures.
-- Look = archetype (turret Projectile / structure Kind) + item Color + material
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
--   * ItemModels.Bracket: what holds a turret that hangs on a side of a structure or stands on the top of a wall (free
--     mounts, GameConfig.Placement.Mounts; PlacementRules.BracketFor puts it in the turret's own model).
--   * War bells and launch pads (Kind "Bell" / "LaunchPad", Data.Gadgets): built by Util.GadgetModels (a "Bell" Model swung
--     about the Hitbox's "BellPivot" Attachment; a "Plate" Model that springs up), StructureFxController animates them.
--   * Spiked rings (Kind "Spikes", GameConfig.Spikes; lanterns were removed 2026-12-16): spikes leaning out all round a
--     low base ring, a gap at the front (-Z) for players; the hitbox is the square round the ring (item.Round: the server
--     treats it as a disc). Spike points are pyramids of four CornerWedgeParts (buildSpikes).
--   * Axe arches, lightning fences and flame braziers (Data.Traps): Util.TrapModels (axe blades welded to an anchored
--     "BladeRoot<n>" that clients swing; fence arc Attachments "ArcA_<i>" / "ArcB_<i>"; a brazier's "FlameAt").
--   * Fortresses (item.Fortress, GameConfig.Placement.Fortress): rare walls, barricades and rooms are a grid of rooms,
--     each built by buildRoom into a Folder "Cell_<n>" (attribute Cell); roof slots carry attribute Cell. Corner rooms of
--     big grids are towers, a boxed-in room is the keep (taller). PlacementService knocks the rooms down one by one.
--     Model attribute Deck: the plain rooms' roof height above the floor, where other pieces stack (Util.FortressDeck).
--     ItemModels.FortressCell rebuilds one room, cut down to the deck with a flat roof while a piece stands on it.
--   * Turret size grows with rarity (item.ModelScale, Data.TurretDesigns): built at scale 1, then Model:ScaleTo.
--     Epic+ turrets listed in Data.TurretDesigns are built by Util.TurretDesigns (steampunk / fantasy / sci-fi /
--     cosmic signature designs). Models with attribute Spin (deg/s, SpinAxis) or Bob (studs) are animated by
--     TurretAimController.
--   * Special rooms of the castle (Util.RoomRules Of: only with GameConfig.Castle.On and Combos): a wall, room, barricade or
--     platform that is one now looks like it, in its own style, with its cook, its bellows, its sails ... (buildCastleRoom)
--   * The new turrets (item.Act, 2026-12-31): Shared.TurretModels.<Id> builds the look with Util.TurretKit; model attribute
--     Act; Attachments "Pivot_<group>" on the Hitbox; Controllers.TurretShowController poses them.

local Data = script.Parent.Parent:WaitForChild("Data")
local GameConfig = require(Data:WaitForChild("GameConfig"))
local Mutations = require(Data:WaitForChild("Mutations"))
local Rarities = require(Data:WaitForChild("Rarities"))
local TurretDesigns = require(script.Parent:WaitForChild("TurretDesigns"))
local TurretKit = require(script.Parent:WaitForChild("TurretKit"))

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
	return a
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

-- Head (yaw) model with its YawPivot at height hy, its Barrel (pitch) model and pivotAt(y, z), which puts the
-- Barrel's PitchPivot at (0, hy + y, z) and returns its CFrame.
local function newHead(hy)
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
	return head, barrel, pivotAt, yaw
end

-- helpers handed to Util.TurretDesigns (it can't require this module)
local KIT = {
	part = part, cylY = cylY, cylZ = cylZ, cylX = cylX, ball = ball, crystal = crystal, point = point,
	darker = darker, lighter = lighter, sparkles = sparkles, glowLight = glowLight, rainbowSeq = rainbowSeq,
	newHead = newHead,
	C = { WHITE = WHITE, GOLD = GOLD, SILVER = SILVER, IRON = IRON, BLACK = BLACK, WOOD = WOOD, LEATHER = LEATHER, RAINBOW = RAINBOW },
}

local function buildTurret(item, model)
	local size = GameConfig.Placement.TurretSize
	hitbox(model, size)
	if item.Act and TurretKit.Build(item, model) then return end -- a new turret: its own look (Shared.TurretModels.<Id>)
	local L = look(item)
	local t = L.Tier
	local c = item.Color
	local y0 = -size.Y / 2
	-- signature designs for rare turrets (Data.TurretDesigns)
	local design = item.Design
	if design and TurretDesigns.Builders[design.Design] then
		TurretDesigns.Build(design, { Model = model, Item = item, L = L, Y0 = y0, Size = size, K = KIT })
		return
	end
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
	local head, barrel, pivotAt, yaw = newHead(hy)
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

-- A room's door by the room's width and height: how wide the opening is and how high it is. Its sill is DOOR_SILL
-- above the room's floor (the floor slab). Also read by the free mounts: no turret in front of a door.
local DOOR_SILL = 0.6
local function doorSize(X: number, Y: number): (number, number)
	return X >= 24 and 6 or 4, math.min(X >= 24 and 8 or 6, Y - 1.2 - 1.5)
end
-- -> the opening's width and its top edge above the floor the room stands on
function ItemModels.Door(width: number, height: number): (number, number)
	local w, h = doorSize(width, height)
	return w, DOOR_SILL + h
end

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

-- Fortress review (2026-12-16, docs/design-review/fortresses/): towers and the keep get an overhanging parapet on
-- corbels and a hanging banner, the room carrying the light gets a crown of crystals from Celestial up, and the
-- whole grid stands on one stepped skirt, so a grid of rooms reads as one castle instead of a row of houses.
local FORT_LOOK = {
	TowerShade = 0.45,     -- tower walls this far towards the frame colour
	Parapet = { Out = 0.7, H = 1.3, Corbels = 3 },
	Banner = { Width = 0.3, MaxLen = 7, LenFrac = 0.45, FrontMax = 10, FrontFrac = 0.6, DarkWall = 0.35, Back = 0.28 },
	Crown = { From = 8, Radius = 0.3, Lift = 3.2, Size = 1.1 },
	Skirt = { Out = 1.1, H = 0.8 },
}

local function lum(c) return 0.299 * c.R + 0.587 * c.G + 0.114 * c.B end
-- the banner cloth: the bright tier colour (a dark backing frames it on light walls; a dark tier colour is lifted on
-- a dark wall, where the backing doesn't show)
local function bannerColor(t, L)
	local c = t.Rainbow and RAINBOW[1] or (t.Order >= 2 and t.Color or lighter(L.Item, 0.3))
	if lum(L.Main) < FORT_LOOK.Banner.DarkWall and lum(c) < 0.45 then c = lighter(c, 0.4) end
	return c
end

-- a cloth banner hanging flat against a wall: n = the wall's outward normal (local), at (along, top..bottom)
local function hangBanner(model, L, n, wallOut, along, top, len, w)
	local t = L.Tier
	local col = bannerColor(t, L)
	local alongX = n.Z ~= 0 -- the wall runs along X when its normal is along Z
	local function at(y, out) -- a point on the wall face, out studs in front of it
		local d = wallOut + out
		return alongX and CF(along, y, n.Z * d) or CF(n.X * d, y, along)
	end
	local thin = function(a, b) return alongX and V3(a, b, 0.14) or V3(0.14, b, a) end
	local back = FORT_LOOK.Banner.Back
	part(model, "BannerBack", thin(w + 2 * back, len + back), at(top - len / 2 + back / 2, 0.03), darker(L.Frame, 0.45), SP, SMALL)
	if t.Rainbow then
		local nr = #RAINBOW
		for i, rc in ipairs(RAINBOW) do
			local s0 = top - (i - 1) * len / nr
			part(model, "Banner", thin(w, len / nr + 0.02), at(s0 - len / nr / 2, 0.1), rc, SP, SMALL)
		end
		col = RAINBOW[nr]
	else
		part(model, "Banner", thin(w, len), at(top - len / 2, 0.1), col, SP, SMALL)
	end
	-- pointed tail: a square turned 45 degrees, half of it below the cloth
	local tipCf = at(top - len, 0.1) * (alongX and ANG(0, 0, RAD(45)) or ANG(RAD(45), 0, 0))
	part(model, "BannerTip", thin(w * 0.7071, w * 0.7071), tipCf, col, SP, SMALL)
	local bw = (w + 2 * back) * 0.7071
	local turn = alongX and ANG(0, 0, RAD(45)) or ANG(RAD(45), 0, 0)
	part(model, "BannerBackTip", thin(bw, bw), at(top - len - back * 0.7, 0.03) * turn, darker(L.Frame, 0.45), SP, SMALL)
	part(model, "BannerBand", thin(w, 0.35), at(top - 0.45, 0.13), L.Trim, L.TrimMat, SMALL)
	part(model, "BannerBand", thin(w, 0.25), at(top - len + 0.5, 0.13), L.Trim, L.TrimMat, SMALL)
	local rod = alongX and V3(w + 0.9, 0.32, 0.32) or V3(0.32, 0.32, w + 0.9)
	part(model, "BannerRod", rod, at(top + 0.05, 0.2), L.Trim, L.TrimMat, SMALL)
	-- the emblem: glowing white on a deep cloth, the dark backing colour on a bright one
	local bright = lum(t.Rainbow and RAINBOW[3] or col) > 0.6
	point(model, "BannerEmblem", math.min(w * 0.42, 1.6), 0.12, at(top - len * 0.45, 0.2) * (alongX and CF() or ANG(0, RAD(90), 0)),
		bright and darker(L.Frame, 0.45) or WHITE, bright and SP or MAT.Neon, SMALL)
end

-- a fortress room's own decoration: parapet + banner on towers and the keep, a crown over the lit room (fortress
-- rooms carry no pillar crystals: on every room of a 3 x 3 grid they read as birthday candles)
local function fortressCell(model, L, cell, X, Y, Z, wallH, topY, side)
	local FX = FORT_LOOK
	local t = L.Tier
	local y0, top = -Y / 2, Y / 2
	if cell.Tower or cell.Keep then
		local P = FX.Parapet
		local o, h = P.Out, P.H
		local cy = top - 0.4 - h / 2 + 0.3
		for _, b in ipairs({
			{ V3(X + 2 * o, h, 1.1), CF(0, cy, Z / 2 + o - 0.55) }, { V3(X + 2 * o, h, 1.1), CF(0, cy, -(Z / 2 + o - 0.55)) },
			{ V3(1.1, h, Z + 2 * o - 2.2), CF(X / 2 + o - 0.55, cy, 0) }, { V3(1.1, h, Z + 2 * o - 2.2), CF(-(X / 2 + o - 0.55), cy, 0) },
		}) do
			part(model, "Parapet", b[1], b[2], L.Trim, L.TrimMat)
		end
		-- corbels under the overhang
		local cby = cy - h / 2 - 0.45
		local pw = math.clamp(X * 0.12, 1.6, 3.2)
		for _, a in ipairs(spread(-X / 2 + pw, X / 2 - pw, P.Corbels)) do
			for _, sz in ipairs({ -1, 1 }) do
				part(model, "Corbel", V3(0.8, 0.9, o + 0.3), CF(a, cby, sz * (Z / 2 + o / 2 - 0.15)), L.Frame, L.FrameMat, SMALL)
			end
		end
		for _, a in ipairs(spread(-Z / 2 + pw, Z / 2 - pw, P.Corbels)) do
			for _, sx in ipairs({ -1, 1 }) do
				part(model, "Corbel", V3(o + 0.3, 0.9, 0.8), CF(sx * (X / 2 + o / 2 - 0.15), cby, a), L.Frame, L.FrameMat, SMALL)
			end
		end
		-- the banner: on a tower's outer side wall, on the keep's front above the rooms before it
		local B = FX.Banner
		local w = math.max(2.4, X * B.Width)
		local btop = cy - h / 2 - 1.0
		if cell.Keep then
			local len = math.min(B.MaxLen, btop - (y0 + (cell.RoomH or Y * 0.62) + 0.4))
			if len > 2 then hangBanner(model, L, V3(0, 0, -1), Z / 2 - 0.3, 0, btop, len, w) end
		elseif side then
			local len = math.min(B.MaxLen, Y * B.LenFrac)
			hangBanner(model, L, V3(side, 0, 0), X / 2 - 0.3, Z * 0.12, btop, len, w)
			-- and a tall one on the door wall, on the corner's side of the door (seen from the front)
			local doorW = X >= 24 and 6 or 4
			local a0, a1 = doorW / 2 + 0.9, X / 2 - pw - 0.3
			local fw = math.min(w, a1 - a0)
			if fw >= 1.6 then
				local flen = math.min(B.FrontMax, Y * B.FrontFrac)
				hangBanner(model, L, V3(0, 0, -1), Z / 2 - 0.3, side * (a0 + a1) / 2, btop, flen, fw)
			end
		end
	end
	local C = FX.Crown
	if cell.Light and t.Order >= C.From then
		crystalRing(model, L, t.Order - 2, X * C.Radius, topY + C.Lift, C.Size)
	end
end

local function buildRoom(item, model)
	local fp = item.Footprint
	local hb = hitbox(model, fp)
	local L = look(item)
	local t = L.Tier
	local cell = item._Cell -- a room of a fortress: only its lead rooms carry the flag, light and sparkles
	local lead = not cell or cell.Lead
	-- a fortress room cut down to the deck under a stacked piece: a flat roof with nothing on it (no storey, pillar tops,
	-- battlements, flag, parapet, banners or crown), so nothing pokes into the piece above
	local decked = cell ~= nil and cell.Decked == true
	local FX = FORT_LOOK
	if cell and cell.Tower then L.Main = L.Main:Lerp(L.Frame, FX.TowerShade) end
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
	local doorW, doorH = doorSize(X, Y)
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
	local cy = decked and top - 0.4 or top - 0.3 -- (a decked room's cornice ends flush with its roof)
	for _, b in ipairs({
		{ V3(bx, 0.8, band), CF(0, cy, wz) }, { V3(bx, 0.8, band), CF(0, cy, -wz) },
		{ V3(band, 0.8, bz), CF(-wx, cy, 0) }, { V3(band, 0.8, bz), CF(wx, cy, 0) },
	}) do
		part(model, "Cornice", b[1], b[2], L.Trim, L.TrimMat)
	end

	-- corner pillars (logs for wood) with caps
	local pillarH = decked and Y or Y + (wood and 1.8 or 1.0)
	local px, pz = X / 2 - pw / 2, Z / 2 - pw / 2
	local caps = {}
	for _, s in ipairs({ { 1, 1 }, { -1, 1 }, { 1, -1 }, { -1, -1 } }) do
		local pcf = CF(s[1] * px, y0 + pillarH / 2, s[2] * pz)
		if wood then
			cylY(model, "Pillar", pw, pillarH, pcf, L.Frame, MAT.Wood, SOLID)
		else
			part(model, "Pillar", V3(pw, pillarH, pw), pcf, L.Frame, L.FrameMat, SOLID)
			if not decked then
				local cap = part(model, "PillarCap", V3(pw + 0.4, 0.5, pw + 0.4), CF(s[1] * px, y0 + pillarH + 0.25, s[2] * pz), L.Trim, L.TrimMat)
				table.insert(caps, cap)
			end
		end
	end

	-- roof edge decoration
	local topY = top
	if decked then
		-- (nothing on a decked roof)
	elseif L.Top == "Rail" or L.Top == "Leaf" then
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
	if L.Top == "Crystal" and not cell then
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

	-- flag on a back corner (a fortress: tall banners on its towers and keep)
	if lead then
		local fx, fzz = -px, pz
		local poleY = y0 + pillarH + (wood and 0 or 0.5)
		local poleH = cell and (cell.Keep and 7 or 5) or 3.6
		cylY(model, "FlagPole", cell and 0.35 or 0.25, poleH, CF(fx, poleY + poleH / 2, fzz), SILVER, MAT.Metal, SMALL)
		local fw = cell and 3.2 or 2.0
		part(model, "Flag", V3(0.1, cell and 2.0 or 1.3, fw), CF(fx, poleY + poleH - (cell and 1.1 or 0.7), fzz - fw / 2 - 0.05),
			cell and (t.Rainbow and RAINBOW[math.floor(math.abs(cell.X * 3 + cell.Z)) % #RAINBOW + 1] or bannerColor(t, L))
				or (t.Order >= 2 and t.Color or lighter(L.Item, 0.3)), MAT.Fabric, SMALL)
	end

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
	if t.Light and (not cell or cell.Light) then glowLight(emblem, L.Accent, 16) end
	if t.Particles and lead then sparkles(model:FindFirstChild("Roof"), L, 4 + t.Order * 0.5, 0.6) end
	if t.Crystals > 0 and not cell then
		for i, cap in ipairs(caps) do
			if i > t.Crystals then break end
			local col = t.Rainbow and RAINBOW[(i - 1) % #RAINBOW + 1] or L.Accent
			crystal(model, "TierCrystal", 0.6, 1.3, cap.CFrame * CF(0, 3.2, 0) * ANG(0, 0, RAD(12)), col, MAT.Neon, SMALL)
		end
	end
	if t.Halo and not cell then
		part(model, "Halo", V3(X - 2, 0.12, 0.25), CF(0, topY + 0.1, 0), L.Accent, MAT.Neon, SMALL)
	end
	if cell and not decked then fortressCell(model, L, cell, X, Y, Z, wallH, topY, item._Side) end
end

-- One room of a fortress: a Folder "Cell_<idx>" (attribute Cell) at its place in the fortress's own frame, moved by
-- frame (the fortress hitbox's CFrame; nil = at the origin). decked: cut down to the deck with a flat roof (buildRoom).
-- Returns the folder (not parented) and the room's roof slot CFrame in the fortress's frame.
local function fortressRoom(item, idx, decked, frame)
	local F = item.Fortress
	local cell = F.Cells[idx]
	local roomH = F.Deck
	if not roomH then -- (the plain rooms' height)
		for _, k in ipairs(F.Cells) do
			if not k.Tower and not k.Keep then roomH = math.min(roomH or k.H, k.H) end
		end
	end
	local h = decked and math.min(cell.H, roomH or cell.H) or cell.H
	local sub = Instance.new("Model")
	-- a corner tower's banner hangs on its outer side wall (+X or -X in the room's own frame, which a half turn flips)
	local side
	if cell.Tower then
		local sw = cell.X < 0 and -1 or 1
		side = (cell.Face == 180) and -sw or sw
	end
	local over = { RoomH = roomH }
	if decked then over.Decked, over.Lead = true, false end
	local fake = setmetatable({ Footprint = V3(F.Cell, h, F.Cell), TurretSlots = { Roof = 1, Wall = 0 },
		_Cell = setmetatable(over, { __index = cell }), _Side = side }, { __index = item })
	buildRoom(fake, sub)
	frame = frame or CFrame.identity
	sub:PivotTo(frame * CF(cell.X, -item.Footprint.Y / 2 + h / 2, cell.Z) * ANG(0, RAD(cell.Face or 0), 0))
	local shb = sub.PrimaryPart
	local slotCF
	for _, a in ipairs(shb:GetChildren()) do
		if a:IsA("Attachment") then slotCF = frame:ToObjectSpace(a.WorldCFrame) end
	end
	shb:Destroy()
	local folder = Instance.new("Folder")
	folder.Name = "Cell_" .. idx
	folder:SetAttribute("Cell", idx)
	for _, ch in ipairs(sub:GetChildren()) do ch.Parent = folder end
	sub:Destroy()
	return folder, slotCF
end

-- Fortress: one room per cell (item.Fortress from ItemCatalog), doors facing out, joined by a low curtain wall walk.
local function buildFortress(item, model)
	local F = item.Fortress
	local fp = item.Footprint
	local hb = hitbox(model, fp)
	local y0 = -fp.Y / 2
	model:SetAttribute("Deck", F.Deck) -- where other pieces stack (Util.FortressDeck)
	for idx in ipairs(F.Cells) do
		local folder, slotCF = fortressRoom(item, idx, false)
		local s = slot(hb, "Slot_Roof_" .. idx, slotCF)
		s:SetAttribute("Cell", idx)
		folder.Parent = model
	end
	-- one stepped skirt around the whole grid (stays when rooms fall: it is the castle's footing)
	local L = look(item)
	local S = FORT_LOOK.Skirt
	local X, Z, o = fp.X, fp.Z, S.Out
	local col, mat = darker(L.Frame, 0.85), L.Base
	for _, b in ipairs({
		{ V3(X + 2 * o, S.H, o), CF(0, y0 + S.H / 2, Z / 2 + o / 2) }, { V3(X + 2 * o, S.H, o), CF(0, y0 + S.H / 2, -(Z / 2 + o / 2)) },
		{ V3(o, S.H, Z), CF(X / 2 + o / 2, y0 + S.H / 2, 0) }, { V3(o, S.H, Z), CF(-(X / 2 + o / 2), y0 + S.H / 2, 0) },
	}) do
		part(model, "Skirt", b[1], b[2], col, mat)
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
	-- turret spots on the deck (user request 2026-12-14 "place a turret on any platform"): a grid sized to the
	-- deck (2x2 up to 16 studs, 3x3 from 19) plus the centre on even grids. A big turret takes the centre and
	-- blocks the spots it covers (PlacementRules.SlotPlacement checks overlaps), small ones fill the grid.
	local nx, nz = X >= 19 and 3 or 2, Z >= 19 and 3 or 2
	local k = 0
	for ix = 1, nx do
		for iz = 1, nz do
			k += 1
			slot(hb, "Slot_Roof_" .. k, CF((ix - 0.5) * X / nx - X / 2, size.Y / 2, (iz - 0.5) * Z / nz - Z / 2))
		end
	end
	if nx % 2 == 0 or nz % 2 == 0 then
		slot(hb, "Slot_Roof_" .. (k + 1), CF(0, size.Y / 2, 0))
	end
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

---------------------------------------------------------------- spiked rings

-- one CornerWedgePart (collides only with o.solid): its apex stands over its local (+X, -Z) corner, as in the
-- pyramids of Util.TurretDesigns and the lobby kit (built and checked in Studio)
local function cornerWedge(parent, name, size, cf, color, material, o)
	o = o or {}
	local p = Instance.new("CornerWedgePart")
	p.Name = name
	p.Size = size
	p.CFrame = cf
	p.Color = color
	p.Material = material or SP
	p.Anchored = true
	p.CanCollide = o.solid == true
	p.CanQuery = false
	p.CanTouch = false
	p.CastShadow = o.shadow ~= false and size.X * size.Y * size.Z > 4
	p.Parent = parent
	return p
end

-- square pyramid: base w x w centred on cf, apex h up cf's Y (four corner wedges whose apex corners meet in the
-- middle, the layout of Util.TurretDesigns' pyramid)
local QUAD = { { 1, 1, 90 }, { -1, 1, 0 }, { 1, -1, 180 }, { -1, -1, -90 } }
local GLOW = 0.38 -- Legendary+ spiked rings: the share of each point (from its end) that glows
local function pyramid(parent, name, w, h, cf, color, material, o)
	local a = w / 2
	for _, q in ipairs(QUAD) do
		cornerWedge(parent, name, V3(a, h, a), cf * CF(q[1] * a / 2, h / 2, q[2] * a / 2) * ANG(0, RAD(q[3]), 0), color, material, o)
	end
end

-- the same small wobble (-1..1) every time a ring is built
local function wobble(i, k)
	local x = math.sin(i * 12.9898 + k * 78.233) * 43758.5453
	return (x - math.floor(x)) * 2 - 1
end

-- base ring and spike colours and materials by style
local function spikeLook(L, c, o)
	local st = L.Style
	local k = { Base = L.Frame, BaseMat = MAT.Slate, Shaft = c, ShaftMat = SP, Tip = lighter(c, 0.45), TipMat = SP }
	if st == "Wood" then -- sharpened stakes on a ring of logs: fresh pale points (Common), iron-capped (Uncommon)
		k.BaseMat, k.ShaftMat, k.Tip, k.TipMat = MAT.Wood, MAT.Wood, lighter(c, 0.38), MAT.Wood
		if o >= 2 then k.Tip, k.TipMat = Color3.fromRGB(150, 156, 170), MAT.Metal end
	elseif st == "Metal" then -- iron spikes on a stone ring (Rare), on an iron one from Epic
		k.ShaftMat, k.TipMat = MAT.Metal, MAT.Metal
		if o <= 3 then k.Base = Color3.fromRGB(128, 122, 116) else k.BaseMat = MAT.DiamondPlate end
	elseif st == "Ice" then
		k.Base, k.BaseMat, k.Shaft, k.ShaftMat, k.Tip, k.TipMat = Color3.fromRGB(236, 244, 255), MAT.Snow, L.Main, MAT.Ice, lighter(c, 0.6), MAT.Ice
	elseif st == "Bone" then -- horns on dark rock
		k.Shaft, k.Tip = L.Main, lighter(c, 0.6)
	elseif st == "Plant" then -- thorns on roots
		k.Base, k.BaseMat, k.Tip = WOOD, MAT.Wood, lighter(c, 0.3)
	elseif st == "Magma" then -- obsidian on basalt
		k.Base, k.BaseMat, k.Shaft, k.ShaftMat = L.Main, MAT.Basalt, L.Frame, MAT.Basalt
		k.Tip, k.TipMat = lighter(L.Frame, 0.12), MAT.Basalt -- basalt points, so the lava at their ends stands out
	elseif st == "Marble" then
		k.BaseMat, k.ShaftMat, k.TipMat = MAT.Marble, MAT.Marble, MAT.Marble
	else -- crystal: a dark base from Celestial up, so the glowing points stand out
		k.BaseMat = SP
		if o >= 8 then k.Base = darker(c, 0.3) end
	end
	-- Legendary+: the end of every point glows in the tier colour. Only the end: a whole Neon point read as a ring of
	-- glowing cones (a crown) in the Studio review of 2026-12-17, not as blades.
	if o >= 5 then k.Glow = L.Accent end
	-- Epic+: a band round every spike in the tier colour (gold where that would vanish on the spike; lava for magma)
	k.Band, k.BandMat = L.Tier.Color, MAT.Metal
	if st == "Magma" then
		k.Band, k.BandMat = L.Accent, MAT.Neon
	elseif math.abs(lum(L.Tier.Color) - lum(k.Shaft)) < 0.12 then
		k.Band = GOLD
	end
	return k
end

-- Spiked ring (Kind "Spikes", user request 2026-12-16 "u can add some structures that might damage them though, like
-- a large spiked ring"): chunky spikes leaning out all round a low base ring, with a gap at the front (-Z) for players
-- (GameConfig.Spikes.DoorWidth). Common/Uncommon: sharpened stakes on a ring of logs; from Rare: spikes on a plinth
-- ring (iron on stone, bone on rock, ice on snow, ...); Epic+: a band round every spike in the tier colour;
-- Legendary+: points with glowing ends and a light; Mythic+: an inner ring of small glowing shards and sparkles; Divine+:
-- floating crystals. Each spike is a square shaft turned 45 degrees with a 4-sided point (pyramid); only the shafts
-- and the base collide. The size comes from the ring's own odds (GameConfig.Spikes via ItemCatalog: 14 studs across
-- for the Thorn Ring up to 75 for the Endless Thornwheel); bigger rings get thicker spikes, more of them round the rim
-- and a deeper plinth. Everything stays inside the footprint. StructureEffectService does the damage.
-- A spiked ring's measurements (studs, in the ring's frame), shared by buildSpikes and ItemModels.SpikeClear.
-- wood: stakes on logs (style Wood); o: the tier's order.
local function spikeGeom(item, wood: boolean, o: number)
	local g = { wood = wood, o = o }
	local fp = item.Footprint
	local D, H = fp.X, fp.Y
	g.D, g.H, g.R, g.y0 = D, H, D / 2, -H / 2
	g.door = (GameConfig.Spikes or {}).DoorWidth or 4.5
	local big = math.max(0, D - 35) -- studs across past the old largest ring (36): the big rings since 2026-12-17
	local sw = math.clamp(0.07 * D + 0.45, 1.1, 2.9 + big * 0.03) * (wood and 0.8 or 1) -- spike thickness (square, turned 45 degrees)
	local half = sw * 0.7071                                                -- half its width across the corners
	local tilt, tiltVar = RAD(wood and 20 or 24), RAD(3)                   -- spikes lean out by this much
	g.sw, g.half, g.tilt, g.tiltVar = sw, half, tilt, tiltVar
	-- base: logs for stakes (driven into the ground through them), else a low plinth ring the spikes stand on
	local baseH = wood and sw * 1.15 or math.clamp(0.1 * H + 0.4, 0.9, 1.5 + big * 0.015)
	g.baseH = baseH
	g.baseTop = wood and (g.y0 + baseH * 0.92) or (g.y0 + baseH)
	g.footY = wood and (g.y0 - 0.2) or (g.baseTop - 0.25)
	-- the tallest, least tilted spike reaches the top of the footprint
	g.len = ((g.y0 + H - 0.15) - g.footY) / (1.04 * math.cos(tilt - tiltVar))
	g.tipFor = function(l) return wood and math.min(sw * 2.2, l * 0.45) or l * 0.58 end -- the point
	local lMax = g.len * 1.04
	local sinMax, cosMin = math.sin(tilt + tiltVar), math.cos(tilt + tiltVar)
	local apexOut = lMax * sinMax
	local cornerOut = (lMax - g.tipFor(lMax)) * sinMax + half * cosMin
	g.ks = sw * 0.6 -- Mythic+ inner shards
	local ringOut = wood and baseH * 0.5 or half + 0.45
	g.rs = g.R - 0.15 - math.max(apexOut, cornerOut, ringOut) -- where the spikes stand
	-- base ring in pieces round the ring, leaving the door: a straight way in DoorWidth wide (its end pieces' inner
	-- corners are what come closest to it). Angles are in the ring's frame; the door's middle is at -90 degrees (-Z).
	g.rIn = wood and g.rs or g.rs - half - 0.45 - (o >= 6 and (g.ks * 1.5 + 0.1) or 0)
	g.rOut = wood and g.rs or g.rs + half + 0.45
	g.rc, g.ringW = (g.rIn + g.rOut) / 2, g.rOut - g.rIn
	g.inner = wood and g.rc - baseH / 2 or g.rIn
	-- the open middle (user request 2026-12-17, "i should be able to place turrets withjin spike rings"): inside the
	-- base ring (a log's or a plinth piece's inner face; the pieces are chords, so their middles come closest) and the
	-- feet of the spikes, which lean outwards from there
	local edge = wood and math.min(g.rc + 0.1 - baseH / 2, g.rs - half) or math.min(g.rIn, g.rs - half)
	g.clear = math.max(0, edge - ((GameConfig.Spikes or {}).InnerMargin or 0.3))
	return g
end

-- The radius of a spiked ring's open middle (studs from its centre): a ground turret whose whole footprint lies within
-- it can stand inside the ring (PlacementRules). Its floating tier crystals ride over the rim, so the middle is clear.
local clearCache = {}
function ItemModels.SpikeClear(item): number
	local r = clearCache[item]
	if r then return r end
	local o = (Rarities.ById[item.Rarity] or Rarities.List[1]).Order or 1
	r = spikeGeom(item, styleOf(item) == "Wood", o).clear
	clearCache[item] = r
	return r
end

local function buildSpikes(item, model)
	local fp = item.Footprint
	hitbox(model, fp)
	local L = look(item)
	local t = L.Tier
	local o = t.Order
	local c = item.Color or Color3.fromRGB(200, 200, 200)
	local k = spikeLook(L, c, o)
	local wood = L.Style == "Wood"
	local g = spikeGeom(item, wood, o)
	local H, R, y0, door = g.H, g.R, g.y0, g.door
	local sw, half, tilt, tiltVar = g.sw, g.half, g.tilt, g.tiltVar
	local baseH, baseTop, footY, len, tipFor = g.baseH, g.baseTop, g.footY, g.len, g.tipFor
	local ks, rs, rOut, rc, ringW, inner = g.ks, g.rs, g.rOut, g.rc, g.ringW, g.inner
	model:SetAttribute("RingClear", g.clear) -- for anyone looking (PlacementRules computes it from the item)
	local function pieceLen(da) return wood and 2 * rc * math.sin(da / 2) + baseH * 0.5 or 2 * rOut * math.sin(da / 2) + 0.04 end
	local phi, nseg, da = math.asin(math.min(1, door / 2 / inner)), 5, 1
	for _ = 1, 60 do
		nseg = math.clamp(math.ceil((2 * math.pi - 2 * phi) * rc / 3.4), 5, 28)
		da = (2 * math.pi - 2 * phi) / nseg
		local psi = phi + da / 2
		if inner * math.sin(psi) - pieceLen(da) / 2 * math.cos(psi) >= door / 2 + 0.05 then break end
		phi += 0.01
	end
	local b0 = -math.pi / 2 + phi
	for j = 1, nseg do
		local a = b0 + (j - 0.5) * da
		local u = V3(math.cos(a), 0, math.sin(a))
		local tan = V3(-u.Z, 0, u.X)
		if wood then
			local cf = CFrame.fromMatrix(V3(u.X * (rc + 0.1), y0 + baseH * 0.42, u.Z * (rc + 0.1)), tan, Vector3.yAxis)
			part(model, "Log", V3(pieceLen(da), baseH, baseH), cf, j % 2 == 0 and darker(k.Base, 0.9) or k.Base, MAT.Wood, { solid = true, shape = CYL })
		else
			local cf = CFrame.fromMatrix(V3(u.X * rc, y0 + baseH / 2, u.Z * rc), tan, Vector3.yAxis)
			part(model, "Base", V3(pieceLen(da), baseH, ringW), cf, j % 2 == 0 and darker(k.Base, 0.94) or k.Base, k.BaseMat, SOLID)
		end
	end

	-- spikes: evenly round the ring; the door's two stand on the end pieces, clear of the way in
	local doorHalf = math.max(math.asin(math.min(1, (door / 2 + half) / rs)), phi + half / rs)
	local arc = 2 * math.pi - 2 * doorHalf
	local n = math.clamp(math.floor(arc * rs / (sw * (wood and 1.8 or 1.63))) + 1, 6, 40) -- nearly touching at the foot
	local a0 = -math.pi / 2 + doorHalf
	local function angleOf(i) return a0 + (i - 1) * arc / (n - 1) end

	for i = 1, n do
		local a = angleOf(i)
		local u = V3(math.cos(a), 0, math.sin(a))
		local l = len * (i % 2 == 0 and 0.86 or 1) * (1 + 0.04 * wobble(i, 1))
		local tipH = tipFor(l)
		local ls = l - tipH
		local frame = CFrame.fromMatrix(V3(u.X * rs, footY, u.Z * rs), u, Vector3.yAxis)
			* ANG(0, 0, -(tilt + tiltVar * wobble(i, 2))) * ANG(RAD(3) * wobble(i, 4), 0, 0)
		local twist = ANG(0, RAD(45 + 7 * wobble(i, 3)), 0)
		local rainbow = t.Rainbow and RAINBOW[(i - 1) % #RAINBOW + 1]
		local shaft = wood and (i % 2 == 0 and darker(c, 0.88) or c) or k.Shaft
		part(model, "Spike", V3(sw, ls, sw), frame * CF(0, ls / 2, 0) * twist, shaft, k.ShaftMat, SOLID)
		pyramid(model, "SpikeTip", sw, tipH, frame * CF(0, ls, 0) * twist, k.Tip, k.TipMat, SMALL)
		if k.Glow then -- the glowing end: the point's top GLOW share, its base 20% wider so its faces stand proud
			local g = GLOW
			pyramid(model, "SpikeGlow", sw * g * 1.2, tipH * g, frame * CF(0, ls + tipH * (1 - g), 0) * twist,
				rainbow or k.Glow, MAT.Neon, SMALL)
		end
		if o >= 4 then -- a ferrule where the point starts
			local bh = math.max(0.35, ls * 0.18)
			part(model, "SpikeBand", V3(sw + 0.3, bh, sw + 0.3), frame * CF(0, ls - bh * 0.5, 0) * twist,
				rainbow or k.Band, rainbow and MAT.Neon or k.BandMat, SMALL)
		end
		-- Mythic+: a small glowing shard between this spike and the next, inside the ring
		if o >= 6 and i < n then
			local am = a + arc / (n - 1) / 2
			local um = V3(math.cos(am), 0, math.sin(am))
			local hs = ((y0 + H - 0.15) - baseTop) * 0.5 * (1 + 0.1 * wobble(i, 5))
			local ri = rs - half - ks * 0.75
			local cf = CFrame.fromMatrix(V3(um.X * ri, baseTop - 0.1, um.Z * ri), um, Vector3.yAxis) * ANG(0, RAD(-45), 0)
			cornerWedge(model, "Shard", V3(ks, hs, ks), cf * CF(0, hs / 2, 0), rainbow or k.Glow or k.Tip, k.Glow and MAT.Neon or k.TipMat, SMALL)
		end
	end

	if t.Light then glowLight(model.PrimaryPart, L.Accent, math.min(R + 4, 32)) end
	if t.Particles then sparkles(model.PrimaryPart, L, 3 + o * 0.5, 0.45) end
	-- the tier crystals float over the rim: the middle is open for turrets (2026-12-17; they floated at 0.45 x rs)
	if t.Crystals > 0 then crystalRing(model, L, t.Crystals, rs, y0 + H + 1.2, 0.6) end
end

-- War bells and launch pads (Data.Gadgets) are built by Util.GadgetModels with these helpers and this look.
local GADGET_KIT = {
	part = part, cylX = cylX, cylY = cylY, cylZ = cylZ, ball = ball, crystal = crystal, pyramid = pyramid,
	cornerWedge = cornerWedge, hitbox = hitbox, look = look, sparkles = sparkles, glowLight = glowLight,
	crystalRing = crystalRing, darker = darker, lighter = lighter, lum = lum,
	RAINBOW = RAINBOW, WHITE = WHITE, GOLD = GOLD, SILVER = SILVER, IRON = IRON, BLACK = BLACK, WOOD = WOOD,
	SOLID = SOLID, SMALL = SMALL,
}

-- Axe arches, lightning fences and flame braziers (Data.Traps) are built by Util.TrapModels with these helpers
local TrapModels = require(script.Parent:WaitForChild("TrapModels"))
local TRAP_KIT = {
	part = part, cylX = cylX, cylY = cylY, cylZ = cylZ, ball = ball, crystal = crystal, point = point,
	cornerWedge = cornerWedge, pyramid = pyramid, hitbox = hitbox, look = look, darker = darker, lighter = lighter,
	lum = lum, sparkles = sparkles, glowLight = glowLight, crystalRing = crystalRing, rainbowSeq = rainbowSeq,
	C = { WHITE = WHITE, GOLD = GOLD, SILVER = SILVER, IRON = IRON, BLACK = BLACK, WOOD = WOOD, RAINBOW = RAINBOW },
}

---------------------------------------------------------------- mutation look

-- the mutation's colour wash over the visible parts of container (Golden turns them to polished metal)
local function tintPart(p, m)
	if p.Transparency < 1 and p.Material ~= Enum.Material.Neon then
		p.Color = p.Color:Lerp(m.Color, 0.35)
		if m.Id == "Golden" then p.Material = Enum.Material.Metal p.Reflectance = 0.15 end
	end
end
local function tint(container, hb, mutationId)
	local m = mutationId and Mutations.ById[mutationId]
	if not m then return end
	for _, p in ipairs(container:GetDescendants()) do
		if p:IsA("BasePart") and p ~= hb then tintPart(p, m) end
	end
end
-- the same wash on one loose part (what a new turret throws: TurretFx.Pools)
function ItemModels.TintPart(p, mutationId: string?)
	local m = mutationId and Mutations.ById[mutationId]
	if m then tintPart(p, m) end
end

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
	tint(model, hb, mutationId)
end

-- Builders kept in their own modules get the same helpers and look (Util.BarracksModels).
local BARRACKS_KIT = {
	part = part, cylX = cylX, cylY = cylY, cylZ = cylZ, ball = ball, crystal = crystal, point = point, hitbox = hitbox,
	look = look, hangBanner = hangBanner, bannerColor = bannerColor, sparkles = sparkles, glowLight = glowLight,
	crystalRing = crystalRing, spread = spread, darker = darker, lighter = lighter,
	RAINBOW = RAINBOW, WHITE = WHITE, GOLD = GOLD, SILVER = SILVER, IRON = IRON, BLACK = BLACK, WOOD = WOOD,
	LEATHER = LEATHER, SOLID = SOLID, SMALL = SMALL,
}
local function buildBarracks(item, model)
	require(script.Parent:WaitForChild("BarracksModels")).Build(item, model, BARRACKS_KIT)
end

-- What it is with the castle on: a Kitchen, a Forge ... in a few boxes, like the ghost in your hand (Controllers.CastleGhost). For pictures and
-- the reveal only: Services.CastleService builds the real one.
local function buildCastleRoom(item, model, kind, R)
	local Util = script.Parent
	local RoomModels = require(Util:WaitForChild("RoomModels"))
	local Parts = require(Data:WaitForChild("CastleParts"))
	local cells = Parts.Build.Shapes[R.Shape].Cells
	hitbox(model, V3(cells[1], cells[2], cells[3]) * Parts.Cube)
	local serves = require(Util:WaitForChild("RoomRules")).Serves(item)
	local function draw(list)
		for _, b in ipairs(list) do
			local p = b.Kind == "Wedge" and Instance.new("WedgePart") or nil
			if p then
				p.Name, p.Size, p.CFrame, p.Color, p.Material, p.Anchored = "Wedge", b.Size, b.CFrame, b.Color, SP, true
				p.CanCollide, p.CanQuery, p.CanTouch = false, false, false
				p.Parent = model
			else
				part(model, "Box", b.Size, b.CFrame, b.Color, b.Glow and MAT.Neon or SP, { transp = b.Clear })
			end
		end
	end
	draw(require(Util:WaitForChild("CastleSketch")).Of(R.Shape, item.Id, { Room = true }))
	draw(RoomModels.Boxes(kind, RoomModels.Picture(kind, serves, item.Id)))
end

-- Returns a Model (not parented) centered on the origin, or nil for unknown categories.
function ItemModels.Build(item, mutationId: string?)
	local model = Instance.new("Model")
	model.Name = item.Id
	if item.Category == "Turret" then
		buildTurret(item, model)
	elseif item.Category == "Structure" then
		local k = item.Kind
		local room, R = require(script.Parent:WaitForChild("RoomRules")).Of(item)
		if room then buildCastleRoom(item, model, room, R)
		elseif item.Fortress then buildFortress(item, model)
		elseif k == "Barracks" then buildBarracks(item, model)
		elseif k == "Room" then buildRoom(item, model)
		elseif k == "Platform" then buildPlatform(item, model)
		elseif k == "Wall" then buildWall(item, model)
		elseif k == "Barricade" then buildBarricade(item, model)
		elseif k == "Spikes" then buildSpikes(item, model)
		elseif k == "Bell" or k == "LaunchPad" then require(script.Parent:WaitForChild("GadgetModels")).Build(item, model, GADGET_KIT)
		elseif TrapModels.Kinds[k] then TrapModels.Build(item, model, TRAP_KIT)
		else
			hitbox(model, item.Footprint)
			part(model, "Block", item.Footprint, CFrame.new(), item.Color, SP, SOLID)
		end
	else
		model:Destroy()
		return nil
	end
	addMutationEffect(model, mutationId)
	local s = item.Category == "Turret" and item.ModelScale or 1
	if s ~= 1 then
		model:ScaleTo(s)
		for _, d in ipairs(model:GetDescendants()) do
			if d:IsA("Light") then d.Range = math.min(d.Range * s, 60) end -- ScaleTo leaves light ranges alone
		end
	end
	return model
end

-- One room of a placed fortress built again (PlacementService decks: cut down to the deck while a piece stands on it,
-- full height again once it goes), with the fortress's mutation colours. frame = the fortress hitbox's CFrame now.
-- Returns the Folder "Cell_<idx>" (not parented, parts in place) and the room's roof slot CFrame in the fortress's frame.
function ItemModels.FortressCell(item, mutationId: string?, idx: number, decked: boolean, frame: CFrame)
	if not (item and item.Fortress and item.Fortress.Cells[idx]) then return nil end
	local folder, slotCF = fortressRoom(item, idx, decked, frame)
	tint(folder, nil, mutationId)
	return folder, slotCF
end

---------------------------------------------------------------- brackets

-- The bracket that holds a turret on a structure (free mounts, user request 2026-12-31, "let turrets stick to sides of
-- walls"): a shelf as wide as the turret's foot on two corbels (struts on wooden structures), in the structure's own
-- colours, so a bigger turret gets a bigger bracket. At most 8 parts, nothing solid, no lights.
--   turretItem, hostItem; face = "+X", "-X", "+Z", "-Z" (it hangs there, its back at the wall) or "Top" (it stands on
--   something thinner than itself: corbels on both sides)
--   o = { Width = studs of wall behind it (corbels stay on it), Off = studs between the turret's back and the wall,
--     Thick = how thick the structure is (Top) }
-- Returns a Model "Bracket" (not parented) round the turret's floor: its pivot is the middle of the floor, the shelf's
-- top at 0, the wall towards +Z.
function ItemModels.Bracket(turretItem, hostItem, face: string, o)
	o = o or {}
	local B = GameConfig.Placement.Mounts.Bracket
	local foot = ItemModels.Size(turretItem).X
	local L = look(hostItem)
	local wood = L.Style == "Wood"
	local model = Instance.new("Model")
	model.Name = "Bracket"
	local S = math.clamp(foot * B.Shelf, B.ShelfMin, B.ShelfMax) -- (as MountMath.Drop)
	local C = math.clamp(foot * B.Corbel, B.CorbelMin, B.CorbelMax)
	local wide = o.Width or foot
	local w = math.min(math.clamp(foot * 0.16, 0.7, 1.4), wide * 0.45) -- a corbel's width
	local sx = math.max(math.min(foot * 0.3, wide / 2 - w / 2 - 0.05), w / 2)
	local dark = darker(L.Frame, 0.85)
	local shelfMat = wood and MAT.WoodPlanks or L.FrameMat
	if face == "Top" then
		local T = math.min(o.Thick or foot, foot)
		part(model, "Shelf", V3(foot, S, foot), CF(0, -S / 2, 0), L.Frame, shelfMat)
		for _, f in ipairs({ -1, 1 }) do
			part(model, "Lip", V3(foot + 0.3, S * 0.6, 0.35), CF(0, -S * 0.5, f * foot / 2), L.Trim, L.TrimMat, SMALL)
		end
		-- a block down onto the wall (its battlements are lower than its hitbox), and beams across it that step back
		-- to the wall on both sides
		local deep = S + C * 0.8
		part(model, "Saddle", V3(math.min(foot * 0.8, wide - 0.2), deep, T * 0.9), CF(0, -S * 0.5 - deep / 2, 0), dark, L.FrameMat)
		for _, s in ipairs({ -1, 1 }) do
			part(model, "Corbel", V3(w, C / 2, foot * 0.84), CF(s * sx, -S - C / 4, 0), dark, L.FrameMat, SMALL)
			part(model, "Corbel", V3(w, C / 2, T + (foot - T) * 0.45), CF(s * sx, -S - C * 0.75, 0), dark, L.FrameMat, SMALL)
		end
	else
		local off = o.Off or 0
		local back = foot / 2 + off -- the wall's face
		local into = B.Into
		part(model, "Shelf", V3(foot, S, foot + off + into), CF(0, -S / 2, (off + into) / 2), L.Frame, shelfMat)
		part(model, "Lip", V3(foot + 0.3, S * 0.6, 0.35), CF(0, -S * 0.5, -foot / 2), L.Trim, L.TrimMat, SMALL)
		-- a plate on the wall behind it
		part(model, "WallPlate", V3(math.min(foot * 0.85, wide), S + C + 0.3, 0.6), CF(0, -(S + C + 0.3) / 2 - 0.02, back + 0.15), L.Trim, L.TrimMat, SMALL)
		for _, s in ipairs({ -1, 1 }) do
			if wood then
				-- a post on the wall and a strut from its foot out to the shelf
				local run = foot * 0.72 + off
				part(model, "Post", V3(w * 0.8, C + 0.1, 0.5), CF(s * sx, -S - C / 2, back - 0.3), dark, MAT.Wood, SMALL)
				part(model, "Strut", V3(w * 0.7, w * 0.7, math.sqrt(run * run + C * C)), CF(s * sx, -S - C / 2, back - run / 2) * ANG(math.atan2(C, run), 0, 0), L.Frame, MAT.Wood, SMALL)
			else
				local a, b = foot * 0.74 + off + into, foot * 0.4 + off + into
				part(model, "Corbel", V3(w, C / 2, a), CF(s * sx, -S - C / 4, back + into - a / 2), dark, L.FrameMat, SMALL)
				part(model, "Corbel", V3(w, C / 2, b), CF(s * sx, -S - C * 0.75, back + into - b / 2), dark, L.FrameMat, SMALL)
			end
		end
		if L.Tier.Order >= 3 then
			part(model, "AccentStrip", V3(foot * 0.6, 0.14, 0.08), CF(0, -S * 0.5, -foot / 2 - 0.2), L.Accent, L.AccentMat, SMALL)
		end
	end
	model.WorldPivot = CF()
	return model
end

-- Hitbox size an item will have when placed.
function ItemModels.Size(item): Vector3
	if item.Category == "Turret" then return GameConfig.Placement.TurretSize * (item.ModelScale or 1) end
	if item.Kind == "Platform" then return Vector3.new(item.Footprint.X, (item.Height or 6) + 1, item.Footprint.Z) end
	return item.Footprint
end

return ItemModels
