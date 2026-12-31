-- TurretKit: what the new turrets are built with (docs/design-review/castle/TURRET-BUILD.md, "Writing a model and a show").
-- One ModuleScript per turret in Shared.TurretModels: return function(k) ... end. ItemModels.Build calls it for every item
-- with an Act, so placed turrets, the build ghost, the bag pictures and the drop animation all get the same look.
--
-- Where things are: x, y, z in studs from the middle of the foot, at scale 1 (Common); y is up, the front is -Z, the wall
--   (when it hangs on one) is behind it at +Z 2. The foot is 4 x 4 studs. Rarer turrets are scaled up as a whole afterwards
--   (item.ModelScale). Every part is given where it is in the resting model, whatever group it is in.
-- Groups: k:Group("Neck", "Head", x, y, z) is a set of parts that moves about the point x, y, z, carried by its parent group
--   (nil = the foot). Shows (Controllers.TurretShows) pose them. Three names mean something to the rest of the game:
--     "Head"   turns to the aim (TurretAimController); the gunner of a manned turret looks from it
--     "Barrel" (inside "Head") also tips up and down to the aim
--     every turret has a Head with a Muzzle, also one that never turns (Finish makes an invisible one)
--   A group is a Model with that name; its pivot is the Attachment "Pivot_<name>" on the Hitbox, so it costs no part.
-- Parts: nothing is queried or touched; big parts of the foot are solid; small ones cast no shadow.
-- Colours: k.C is the shared palette. An entry can be a list of shades: each part takes the next one, so a pile of stones
--   isn't one flat colour. The same turret always comes out the same.
-- Rarity: k:Trim, a band in the tier's colour round the foot, and nothing else (no crystals, no halo).

local Data = script.Parent.Parent:WaitForChild("Data")
local Rarities = require(Data:WaitForChild("Rarities"))
local GameConfig = require(Data:WaitForChild("GameConfig"))

local TurretKit = {}
TurretKit.__index = TurretKit

local SP = Enum.Material.SmoothPlastic
local NEON = Enum.Material.Neon
local CYL, BALL = Enum.PartType.Cylinder, Enum.PartType.Ball
local HALF = GameConfig.Placement.TurretSize.Y / 2 -- the hitbox is centred on the origin, the kit counts from the foot
local SOLID_FROM = 3   -- parts of the foot from this many cubic studs are solid
local SHADOW_FROM = 0.9 -- parts from this many cubic studs cast a shadow
local HEAD_Y = 2.6     -- where the eye and the muzzle are when a model has no Head

local function hex(...)
	local list = {}
	for i, h in ipairs({ ... }) do list[i] = Color3.fromHex(h) end
	return #list == 1 and list[1] or list
end

-- The palette: warm castle stone, wood, iron and gold, and bright toy colours. Take colours from here first; a turret's own
-- special colours are written in its module.
TurretKit.C = {
	Stone = hex("b3afa6", "a5a199", "bfbab0", "99958e"),
	DarkStone = hex("7d7a73", "8d8a82", "726f69"),
	Cut = hex("d8d0bf", "cdc5b3"),             -- pale cut stone: edges, caps
	Moss = hex("7fae4a", "6f9c3e"),
	Wood = hex("a0703f", "8f6236", "ad7b47", "97683a"),
	DarkWood = hex("6e4b26", "63431f"),
	PaleWood = hex("c99a62", "bb8a52"),
	Iron = hex("59616f", "4d5564"),
	DarkIron = hex("343b48"),
	Steel = hex("cfd8e6", "bcc7d8"),
	Gold = hex("e8b64c", "d9a23a"),
	Cream = hex("fff3df", "f4e6cd"),
	White = hex("fbf6ea"),
	Snow = hex("ffffff", "eef6ff", "e0ecf9"),
	Ice = hex("a9e2f7", "8fd0ee"),
	Ink = hex("2b2a33"),                       -- eyes, mouths, outlines: never pure black
	Red = hex("d9483b"), DarkRed = hex("a93329"),
	Orange = hex("ff8a2b"), Yellow = hex("ffd23a"),
	Green = hex("63a83c"), Blue = hex("3f78c4"), DarkBlue = hex("2c5590"),
	Sky = hex("5fa3d6"), Pink = hex("ff8fc4"), Purple = hex("9a5fe0"),
	Skin = hex("f2c095"),
}

-- A little lighter (f > 0) or darker (f < 0).
function TurretKit.Tone(c: Color3, f: number): Color3
	return f >= 0 and c:Lerp(Color3.new(1, 1, 1), f) or c:Lerp(Color3.new(0, 0, 0), -f)
end

---------------------------------------------------------------- the kit object
local function new(root, item, y0)
	local k = setmetatable({ Root = root, Item = item, Y0 = y0, Groups = {}, Order = {}, Shades = {} }, TurretKit)
	local r = item and (Rarities.ById[item.Rarity] or (item.Chance and Rarities.FromChance(item.Chance))) or Rarities.List[1]
	k.Tier = r
	return k
end

-- the next shade of a palette entry (or the colour itself)
function TurretKit:Shade(c): Color3
	if typeof(c) == "Color3" then return c end
	local i = (self.Shades[c] or 0) % #c + 1
	self.Shades[c] = i
	return c[i]
end

function TurretKit:Parent(group: string?)
	if not group then return self.Root end
	return self.Groups[group] or error(string.format("TurretKit: no group %q (k:Group first)", tostring(group)), 3)
end

-- One part. size is what you see; axis (discs) = the way its flat faces look.
-- o = { rx, ry, rz (degrees, about its own middle), mat (Enum.Material), glow (true: Neon), transp, refl, solid, shadow }
local AXIS = { Y = CFrame.Angles(0, 0, math.pi / 2), X = CFrame.new(), Z = CFrame.Angles(0, math.pi / 2, 0) }
local function make(self, class, shape, group, name, x, y, z, size, colour, o, axis)
	o = o or {}
	local p = Instance.new(class)
	p.Name = name
	if shape then p.Shape = shape end
	p.Size = size
	local cf = CFrame.new(x, y + self.Y0, z)
	if o.rx or o.ry or o.rz then
		cf *= CFrame.Angles(math.rad(o.rx or 0), math.rad(o.ry or 0), math.rad(o.rz or 0))
	end
	p.CFrame = axis and cf * axis or cf
	p.Color = self:Shade(colour)
	p.Material = o.glow and NEON or o.mat or SP
	p.TopSurface, p.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
	p.Anchored, p.CanQuery, p.CanTouch = true, false, false
	local volume = size.X * size.Y * size.Z
	local solid = o.solid
	if solid == nil then solid = group == nil and volume >= SOLID_FROM and self.Loose ~= true end
	p.CanCollide = solid
	p.CastShadow = o.shadow == nil and volume >= SHADOW_FROM or o.shadow == true
	if o.transp then p.Transparency = o.transp end
	if o.refl then p.Reflectance = o.refl end
	p.Parent = self:Parent(group)
	return p
end

-- A block: middle at x, y, z; w (X), h (Y), d (Z).
function TurretKit:Box(group, name, x, y, z, w, h, d, colour, o)
	return make(self, "Part", nil, group, name, x, y, z, Vector3.new(w, h, d), colour, o)
end

-- A slope: full height at the back (+Z), nothing at the front.
function TurretKit:Wedge(group, name, x, y, z, w, h, d, colour, o)
	return make(self, "WedgePart", nil, group, name, x, y, z, Vector3.new(w, h, d), colour, o)
end

-- A disc or a round pole: across = its width, t = its thickness or length; o.axis "Y" (default, lying flat), "X" or "Z".
function TurretKit:Disc(group, name, x, y, z, across, t, colour, o)
	return make(self, "Part", CYL, group, name, x, y, z, Vector3.new(t, across, across), colour, o, AXIS[o and o.axis or "Y"])
end

function TurretKit:Ball(group, name, x, y, z, across, colour, o)
	return make(self, "Part", BALL, group, name, x, y, z, Vector3.new(across, across, across), colour, o)
end

---------------------------------------------------------------- bits that come back in many models
-- A block with a paler, slightly smaller cap on top: the bevel of the game's kits (2 parts). y is its middle, cap included.
function TurretKit:Slab(group, name, x, y, z, w, h, d, colour, o)
	local c = self:Shade(colour)
	local cap = math.clamp(h * 0.28, 0.12, 0.4)
	local inset = math.clamp(math.min(w, d) * 0.1, 0.12, 0.4)
	local tilt = CFrame.Angles(math.rad(o and o.rx or 0), math.rad(o and o.ry or 0), math.rad(o and o.rz or 0))
	local a, b = tilt * Vector3.new(0, -cap / 2, 0), tilt * Vector3.new(0, h / 2 - cap / 2, 0)
	local p = self:Box(group, name, x + a.X, y + a.Y, z + a.Z, w, h - cap, d, c, o)
	self:Box(group, name .. "Cap", x + b.X, y + b.Y, z + b.Z, w - inset, cap, d - inset, o and o.cap or TurretKit.Tone(c, 0.22), o)
	return p
end

-- A round thing made of cubes (a boulder, a snowball, a melon): a cube with a longer block through it each way (4 parts).
function TurretKit:Lump(group, name, x, y, z, across, colour, o)
	local d, s, c = across, across * 0.66, across * 0.84
	self:Box(group, name, x, y, z, c, c, c, colour, o)
	self:Box(group, name, x, y, z, d, s, s, colour, o)
	self:Box(group, name, x, y, z, s, d, s, colour, o)
	return self:Box(group, name, x, y, z, s, s, d, colour, o)
end

-- A mirror ball: layers of blocks turned against each other, so few parts show many facets. turns blocks a layer show
-- 4 x turns facets; colours take turns.
function TurretKit:Facets(group, name, x, y, z, across, layers, turns, colour, o)
	local r = across / 2
	for i = 1, layers do
		local a = (i - 0.5) / layers * math.pi
		local h = r * (math.cos((i - 1) / layers * math.pi) - math.cos(i / layers * math.pi))
		local ly = r * (math.cos((i - 1) / layers * math.pi) + math.cos(i / layers * math.pi)) / 2
		local w = 2 * r * math.sin(a) * 0.98
		-- facets about as wide as high: fewer turns near the poles
		local n = math.max(1, math.floor(turns * math.sin(a) + 0.35))
		-- the side of a block whose corners reach w, so the layer is round whatever n is
		local side = n > 1 and w * math.cos(math.pi / (4 * n)) or w * 0.86
		for t = 1, n do
			self:Box(group, name, x, y + ly, z, side, h, side * math.tan(math.pi / (4 * n)) * (n > 1 and 1 or 1), colour, { ry = (t - 1) * 90 / n + i * 11, glow = o and o.glow, refl = o and o.refl, mat = o and o.mat })
			if n > 1 then
				self:Box(group, name, x, y + ly, z, side * math.tan(math.pi / (4 * n)), h, side, colour, { ry = (t - 1) * 90 / n + i * 11, glow = o and o.glow, refl = o and o.refl, mat = o and o.mat })
			end
		end
	end
end

-- Both sides at once: fn(1) for +X and fn(-1) for -X; multiply every x (and ry, rz) by s.
function TurretKit:Mirror(fn)
	fn(1)
	fn(-1)
end

-- n things in a circle: fn(i, angle in degrees, x, z) at radius r.
function TurretKit:Round(n: number, r: number, fn, from: number?)
	for i = 1, n do
		local a = (from or 0) + (i - 1) / n * 360
		fn(i, a, math.sin(math.rad(a)) * r, math.cos(math.rad(a)) * r)
	end
end

-- The rarity sign: a band in the tier's colour round the foot (2 parts; round = true: 1). y = its middle; w, d = the block
-- it goes round (it stands out 0.1). Infinite gets two colours.
function TurretKit:Trim(y: number, w: number, d: number, o)
	o = o or {}
	local h = o.h or 0.28
	local c = self.Tier.Color
	local c2 = self.Tier.Rainbow and Color3.fromRGB(255, 120, 200) or c
	if self.Tier.Rainbow then c = Color3.fromRGB(110, 230, 255) end
	if o.round then
		return self:Disc(nil, "TierTrim", 0, y, 0, w + 0.2, h, c, { solid = false, shadow = false })
	end
	-- a cross of two bars: the corners stay open and show the foot
	local cut = math.min(w, d) * 0.12
	self:Box(nil, "TierTrim", 0, y, 0, w + 0.2, h, d - cut * 2, c, { solid = false, shadow = false })
	return self:Box(nil, "TierTrim", 0, y, 0, w - cut * 2, h, d + 0.2, c2, { solid = false, shadow = false })
end

---------------------------------------------------------------- groups, muzzle, light
local function pivotPart(parent, name, cf)
	local p = Instance.new("Part")
	p.Name = name
	p.Size = Vector3.new(0.2, 0.2, 0.2)
	p.CFrame = cf
	p.Transparency = 1
	p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = true, false, false, false, false
	p.Parent = parent
	return p
end

-- A part that moves about x, y, z, carried by parent (another group's name; nil: the foot). Returns its name.
function TurretKit:Group(name: string, parent: string?, x: number, y: number, z: number)
	if self.Groups[name] then error("TurretKit: two groups called " .. name, 2) end
	local m = Instance.new("Model")
	m.Name = name
	m:SetAttribute("Group", true)
	local cf = CFrame.new(x, y + self.Y0, z)
	if not self.Loose then
		local a = Instance.new("Attachment")
		a.Name = "Pivot_" .. name
		a.CFrame = cf
		a.Parent = self.Root.PrimaryPart
		if name == "Head" then
			m.PrimaryPart = pivotPart(m, "YawPivot", cf)
			m:SetAttribute("NoPitch", true)
		elseif name == "Barrel" and parent == "Head" then
			m.PrimaryPart = pivotPart(m, "PitchPivot", cf)
			self.Groups.Head:SetAttribute("NoPitch", nil)
		end
	end
	m.Parent = self:Parent(parent)
	self.Groups[name] = m
	table.insert(self.Order, name)
	return name
end

-- Where its shots leave (at rest).
function TurretKit:Muzzle(x: number, y: number, z: number)
	self.MuzzleAt = Vector3.new(x, y + self.Y0, z)
end

-- Only for a turret that glows by nature (a lamp, lava, a disco ball). One a turret at most.
function TurretKit:Light(part: BasePart, range: number, brightness: number, colour)
	local l = Instance.new("PointLight")
	l.Range, l.Brightness, l.Color, l.Shadows = range, brightness, self:Shade(colour), false
	l.Parent = part
	return l
end

---------------------------------------------------------------- building
local function modules()
	return script.Parent.Parent:FindFirstChild("TurretModels")
end

-- Does this turret have a look of its own?
function TurretKit.Has(id: string): boolean
	local folder = modules()
	return folder ~= nil and folder:FindFirstChild(id) ~= nil
end

-- Builds item's look into model, which has its Hitbox already (ItemModels). false: no module, the caller builds something.
function TurretKit.Build(item, model): boolean
	local folder = modules()
	local module = folder and folder:FindFirstChild(item.Id)
	if not module then return false end
	local k = new(model, item, -HALF)
	require(module)(k)
	if not k.Groups.Head then k:Group("Head", nil, 0, HEAD_Y, 0) end
	local yaw = k.Groups.Head.PrimaryPart
	local muzzle = Instance.new("Attachment")
	muzzle.Name = "Muzzle"
	muzzle.CFrame = CFrame.new((k.MuzzleAt or yaw.CFrame.Position + Vector3.new(0, 0, -2)) - yaw.CFrame.Position)
	muzzle.Parent = yaw
	model:SetAttribute("Act", true) -- its show poses it (TurretShowController), not the old turrets' controllers
	return true
end

-- A loose thing a show throws, rolls or carries (a boulder, a slice of toast), written with the same kit round its own
-- middle. Returns a list of { Part, Off = where it is from the middle }: the parts have no parent yet.
function TurretKit.Prop(build, item)
	local folder = Instance.new("Folder")
	local k = new(folder, item, 0)
	k.Loose = true
	build(k)
	local list = {}
	for _, p in ipairs(folder:GetDescendants()) do
		if p:IsA("BasePart") then table.insert(list, { Part = p, Off = p.CFrame, Size = p.Size }) end
	end
	for _, e in ipairs(list) do e.Part.Parent = nil end
	folder:Destroy()
	return list
end

return TurretKit
