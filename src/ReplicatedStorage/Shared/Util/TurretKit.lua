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
--   turn = { rx, ry, rz }: the group's own axes are turned like that (an arm that points out to the side: its Y runs along it,
--   so a show can stretch it with Long). Its parts are still given where they are in the resting model.
-- Parts: nothing is queried or touched; big parts of the foot are solid; small ones cast no shadow.
-- Colours: k.C is the shared palette. An entry can be a list of shades: each part takes the next one, so a pile of stones
--   isn't one flat colour. The same turret always comes out the same.
-- Rarity: its size (item.ModelScale), k:Trim round the foot, which gets richer with the tier, and what it is made of: a
--   Common is plain wood and stone, a Rare is painted, from Epic there is gold. Never crystals or a halo.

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

-- Everything written after this comes out f times as big, seen from the point x, y, z (parts, groups, the muzzle); k:Zoom()
-- ends it. For a figure that turns out too small or too big on its foot.
function TurretKit:Zoom(f: number?, x: number?, y: number?, z: number?)
	self.Zoomed = f and { F = f, X = x or 0, Y = y or 0, Z = z or 0 } or nil
end
function TurretKit:At(x: number, y: number, z: number): (number, number, number)
	local o = self.Zoomed
	if not o then return x, y, z end
	return o.X + (x - o.X) * o.F, o.Y + (y - o.Y) * o.F, o.Z + (z - o.Z) * o.F
end

-- Everything written after this comes out turned about the point x, y, z (parts, groups with their axes, the muzzle); k:Tilt()
-- ends it. Write a cup standing upright, then lean the whole of it. Degrees, as in o.rx, o.ry, o.rz.
function TurretKit:Tilt(x: number?, y: number?, z: number?, rx: number?, ry: number?, rz: number?)
	self.Tilted = x and CFrame.new(x, y, z) * CFrame.Angles(math.rad(rx or 0), math.rad(ry or 0), math.rad(rz or 0)) * CFrame.new(-x, -y, -z) or nil
end
-- ... and turned on by ry degrees about the leaning upright through that point (the staves of a leaning cup)
function TurretKit:Turn(x: number, y: number, z: number, ry: number)
	self.Tilted = (self.Tilted or CFrame.identity) * CFrame.new(x, y, z) * CFrame.Angles(0, math.rad(ry), 0) * CFrame.new(-x, -y, -z)
end
function TurretKit:Lean(cf: CFrame): CFrame
	return CFrame.new(0, self.Y0, 0) * (self.Tilted and self.Tilted * cf or cf)
end

-- One part. size is what you see; axis (discs) = the way its flat faces look.
-- o = { rx, ry, rz (degrees, about its own middle), mat (Enum.Material), glow (true: Neon), transp, refl, solid, shadow }
local AXIS = { Y = CFrame.Angles(0, 0, math.pi / 2), X = CFrame.new(), Z = CFrame.Angles(0, math.pi / 2, 0) }
local function make(self, class, shape, group, name, x, y, z, size, colour, o, axis)
	o = o or {}
	local p = Instance.new(class)
	p.Name = name
	if shape then p.Shape = shape end
	x, y, z = self:At(x, y, z)
	if self.Zoomed then size *= self.Zoomed.F end
	p.Size = size
	local cf = CFrame.new(x, y, z)
	if o.rx or o.ry or o.rz then
		cf *= CFrame.Angles(math.rad(o.rx or 0), math.rad(o.ry or 0), math.rad(o.rz or 0))
	end
	cf = self:Lean(cf)
	p.CFrame = axis and cf * axis or cf
	local c = self:Shade(colour)
	p.Color = self.Paint and self.Paint(c) or c -- (Paint: a copy's things, in its painter's colours; TurretFx.Stage)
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

-- A round thing made of cubes (a boulder, a snowball, a melon), its edges and corners stepped off (6 parts).
function TurretKit:Lump(group, name, x, y, z, across, colour, o)
	local a, b, c = across, across * 0.9, across * 0.52
	local w = across * 0.66
	-- (each a hair smaller than the one before: two of them in one plane, in two shades, would flicker)
	local b2, b3 = b * 0.985, b * 0.97
	self:Box(group, name, x, y, z, b, b, w, colour, o)
	self:Box(group, name, x, y, z, b2, w, b2, colour, o)
	self:Box(group, name, x, y, z, w, b3, b3, colour, o)
	self:Box(group, name, x, y, z, a, c, c, colour, o)
	self:Box(group, name, x, y, z, c, a, c, colour, o)
	return self:Box(group, name, x, y, z, c, c, a, colour, o)
end

-- A mirror ball: rows of facets with dark joints between them. Each facet pair is one block through the middle of a round
-- core. around = facets in a row (even): a row is around / 2 parts, the top and bottom rows are one disc; the core is one
-- more. Rows are turned half a facet against each other, colours take turns.
function TurretKit:Facets(group, name, x, y, z, across, rows, around, colour, core, o)
	local r = across / 2
	local h = across / rows
	self:Ball(group, name .. "Core", x, y, z, across * 0.94, core, o)
	for i = 1, rows do
		local ly = r - (i - 0.5) * h
		local in_ = math.max(math.abs(ly) - h * 0.3, 0) -- (a little out of the core at the row's inner edge too)
		local w = 2 * math.sqrt(r * r - in_ * in_)
		if i == 1 or i == rows then
			self:Disc(group, name, x, y + ly, z, w, h * 0.88, colour, o)
			continue
		end
		local wide = w * math.tan(math.pi / around) * 0.88
		for t = 1, around / 2 do
			local e = o and table.clone(o) or {}
			e.ry = (t - 1) * 360 / around + (i % 2) * 180 / around
			self:Box(group, name, x, y + ly, z, w, h * 0.88, wide, colour, e)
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

-- The rarity sign, richer with the tier (TURRET-BUILD.md "Rarity"), round the foot and nowhere else:
--   Common    a thin band in the tier's colour (2 parts)
--   Uncommon  a thicker one
--   Rare      and a pale stone lip over it (4)
--   Epic      the lip is gold, a gold block on every corner (8)
--   Legendary and rarer: a second gold lip under the band (10)
--   Mythic    and rarer: 8 lamps on the band that light up one after another (TurretShowController; 18). Infinite: all colours
-- y = the middle of the band; w, d = the block it goes round (it stands out 0.1 to 0.2). It wants 0.35 studs above and below.
-- o.round: the foot is a disc w across (bands are discs, half the parts).
local LAMPS = "TierLamp"
function TurretKit:Trim(y: number, w: number, d: number, o)
	if self.Item.Bare then return end -- (a copy stands on its painter's foot, which has the trim)
	o = o or {}
	local order = self.Tier.Order
	local flat = { solid = false, shadow = false }
	local colour = self.Tier.Color
	if self.Tier.Rainbow then colour = Color3.fromRGB(120, 225, 255) end
	local gold = TurretKit.C.Gold[1]
	-- one band: two crossed bars leave the foot's corners open (a disc when round)
	local function band(name, at, h, out, c)
		if o.round then
			self:Disc(nil, name, 0, at, 0, w + out * 2, h, c, flat)
		else
			local cut = math.min(w, d) * 0.11
			self:Box(nil, name, 0, at, 0, w + out * 2, h, d - cut * 2, c, flat)
			self:Box(nil, name, 0, at, 0, w - cut * 2, h, d + out * 2, c, flat)
		end
	end
	local h = order == 1 and 0.16 or 0.3
	band("TierTrim", y, h, 0.1, colour)
	if order >= 3 then band("TierLip", y + h / 2 + 0.07, 0.14, 0.16, order >= 4 and gold or TurretKit.C.Cut[1]) end
	if order >= 5 then band("TierLip", y - h / 2 - 0.07, 0.14, 0.16, gold) end
	if order >= 4 then
		local cx, cz = w / 2 - 0.16, d / 2 - 0.16
		if o.round then cx, cz = cx * 0.71, cz * 0.71 end
		for _, sx in ipairs({ -1, 1 }) do
			for _, sz in ipairs({ -1, 1 }) do
				self:Box(nil, "TierCorner", sx * cx, y + 0.02, sz * cz, 0.5, h + 0.45, 0.5, gold, { solid = false, shadow = false, ry = o.round and sx * sz * 45 or 0 })
			end
		end
	end
	if order >= 6 then
		for i = 1, 8 do
			local a = (i - 0.5) / 8 * math.pi * 2
			local x, z
			if o.round then
				x, z = math.sin(a) * (w / 2 + 0.12), math.cos(a) * (d / 2 + 0.12)
			else -- two on every side
				local m = math.max(math.abs(math.sin(a)), math.abs(math.cos(a)))
				x, z = math.sin(a) / m * (w / 2 + 0.12), math.cos(a) / m * (d / 2 + 0.12)
			end
			local p = self:Box(nil, LAMPS, x, y, z, 0.34, 0.34, 0.34, self.Tier.Rainbow and Color3.fromHSV(i / 8, 0.6, 1) or TurretKit.Tone(colour, 0.55),
				{ glow = true, solid = false, shadow = false, ry = o.round and math.deg(a) or 0 })
			p:SetAttribute("N", i)
		end
	end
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
function TurretKit:Group(name: string, parent: string?, x: number, y: number, z: number, turn)
	if self.Groups[name] then error("TurretKit: two groups called " .. name, 2) end
	local m = Instance.new("Model")
	m.Name = name
	m:SetAttribute("Group", true)
	x, y, z = self:At(x, y, z)
	local cf = CFrame.new(x, y, z)
	if turn then cf *= CFrame.Angles(math.rad(turn.rx or 0), math.rad(turn.ry or 0), math.rad(turn.rz or 0)) end
	cf = self:Lean(cf)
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
	if self.Loose then self.Pivots[m] = { Name = name, Outer = parent, At = cf } end
	self.Groups[name] = m
	table.insert(self.Order, name)
	return name
end

-- Where its shots leave (at rest).
function TurretKit:Muzzle(x: number, y: number, z: number)
	x, y, z = self:At(x, y, z)
	self.MuzzleAt = self:Lean(CFrame.new(x, y, z)).Position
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
-- middle. Returns a list of { Part, Off = where it is from the middle }: the parts have no parent yet. Its groups (k:Group, for
-- s:Actor) are in list.Groups, outer ones first: { Name, Outer, At = the pivot from the middle }; a part's own one is its Group.
function TurretKit.Prop(build, item)
	local folder = Instance.new("Folder")
	local k = new(folder, item, 0)
	k.Loose, k.Pivots = true, {}
	build(k)
	local list = { Groups = {} }
	for _, p in ipairs(folder:GetDescendants()) do
		if p:IsA("BasePart") then
			local g = k.Pivots[p.Parent]
			table.insert(list, { Part = p, Off = p.CFrame, Size = p.Size, Group = g and g.Name })
		end
	end
	for _, name in ipairs(k.Order) do table.insert(list.Groups, k.Pivots[k.Groups[name]]) end
	for _, e in ipairs(list) do e.Part.Parent = nil end
	folder:Destroy()
	return list
end

return TurretKit
