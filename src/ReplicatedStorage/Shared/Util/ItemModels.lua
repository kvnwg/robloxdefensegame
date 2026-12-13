-- ItemModels: builds chunky low-poly models for turrets and structures from their data.
-- Every model has an invisible PrimaryPart "Hitbox" the size of the footprint; the model is
-- placed by pivoting the Hitbox center. Turrets have a "Head" Model (rotated toward targets)
-- with a "Muzzle" attachment. Rooms and platforms have slot attachments "Slot_Roof_<n>" /
-- "Slot_Wall_<n>" on the Hitbox: WorldCFrame = where a turret's bottom-center sits, upright,
-- LookVector pointing outward.

local Data = script.Parent.Parent:WaitForChild("Data")
local GameConfig = require(Data:WaitForChild("GameConfig"))
local Mutations = require(Data:WaitForChild("Mutations"))

local ItemModels = {}

local function darker(c: Color3, f: number) return Color3.new(c.R * f, c.G * f, c.B * f) end

local function part(model, name, size, cf, color, material, shape)
	local p = Instance.new("Part")
	p.Name = name
	p.Size = size
	p.CFrame = cf
	p.Color = color
	p.Material = material or Enum.Material.SmoothPlastic
	p.Anchored = true
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	if shape then p.Shape = shape end
	p.Parent = model
	return p
end

local function hitbox(model, size)
	local h = Instance.new("Part")
	h.Name = "Hitbox"
	h.Size = size
	h.CFrame = CFrame.new()
	h.Transparency = 1
	h.CanCollide = false
	h.CanTouch = false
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

local function buildTurret(item, model)
	local size = GameConfig.Placement.TurretSize
	hitbox(model, size)
	local c = item.Color
	local y0 = -size.Y / 2
	part(model, "Base", Vector3.new(4, 1, 4), CFrame.new(0, y0 + 0.5, 0), darker(c, 0.55))
	part(model, "Stand", Vector3.new(2.4, 2.4, 2.4), CFrame.new(0, y0 + 2, 0) * CFrame.Angles(0, 0, math.rad(90)), darker(c, 0.75), nil, Enum.PartType.Cylinder)

	local head = Instance.new("Model")
	head.Name = "Head"
	local hy = y0 + 3.9
	local body = part(head, "Body", Vector3.new(2.6, 1.8, 2.6), CFrame.new(0, hy, 0), c)
	head.PrimaryPart = body
	local proj = item.Projectile
	local tipZ = -1.3
	if proj == "Cannonball" then
		part(head, "Barrel", Vector3.new(1.4, 1.4, 2.2), CFrame.new(0, hy + 0.1, -2), darker(c, 0.6))
		tipZ = -3.1
	elseif proj == "Arrow" then
		part(head, "Bow", Vector3.new(3.8, 0.4, 0.5), CFrame.new(0, hy + 0.4, -1.6), darker(c, 0.7))
		part(head, "Bolt", Vector3.new(0.3, 0.3, 2.4), CFrame.new(0, hy + 0.4, -2), Color3.fromRGB(240, 230, 210))
		tipZ = -3.2
	elseif proj == "Laser" or proj == "Beam" then
		part(head, "Barrel", Vector3.new(0.6, 0.6, 2.6), CFrame.new(0, hy + 0.2, -2.4), darker(c, 0.5))
		part(head, "Lens", Vector3.new(0.8, 0.8, 0.4), CFrame.new(0, hy + 0.2, -3.7), c, Enum.Material.Neon)
		tipZ = -3.9
	elseif proj == "Lightning" then
		part(head, "Coil", Vector3.new(1.4, 1.4, 1.4), CFrame.new(0, hy + 1.5, 0), c, Enum.Material.Neon, Enum.PartType.Ball)
		tipZ = 0
	elseif proj == "Frost" then
		for i = 0, 4 do
			local a = math.rad(i * 72)
			part(head, "Petal", Vector3.new(0.6, 1.6, 0.6), CFrame.new(0, hy + 1, 0) * CFrame.Angles(0, a, math.rad(35)) * CFrame.new(0, 0.6, 0), Color3.fromRGB(200, 245, 255), Enum.Material.Glass)
		end
		tipZ = 0
	elseif proj == "Rocket" then
		part(head, "TubeL", Vector3.new(0.9, 0.9, 2.4), CFrame.new(-0.7, hy + 0.3, -1.6), darker(c, 0.6))
		part(head, "TubeR", Vector3.new(0.9, 0.9, 2.4), CFrame.new(0.7, hy + 0.3, -1.6), darker(c, 0.6))
		tipZ = -2.9
	else
		part(head, "Barrel", Vector3.new(0.7, 0.7, 2.2), CFrame.new(0, hy + 0.1, -2.1), darker(c, 0.6))
		tipZ = -3.2
	end
	local muzzle = Instance.new("Attachment")
	muzzle.Name = "Muzzle"
	muzzle.Position = Vector3.new(0, (proj == "Lightning" or proj == "Frost") and 1.5 or 0.15, tipZ)
	muzzle.Parent = body
	head.Parent = model
end

local function roomSlots(hb, fp, roofCount, wallCount)
	local top = fp.Y / 2
	local roofSpots = {
		{ 0, 0 }, { -fp.X / 4, 0 }, { fp.X / 4, 0 }, { 0, fp.Z / 4 },
	}
	if roofCount >= 2 then roofSpots = { { -fp.X / 4, -fp.Z / 4 }, { fp.X / 4, fp.Z / 4 }, { fp.X / 4, -fp.Z / 4 }, { -fp.X / 4, fp.Z / 4 } } end
	for i = 1, math.min(roofCount, #roofSpots) do
		slot(hb, "Slot_Roof_" .. i, CFrame.new(roofSpots[i][1], top, roofSpots[i][2]))
	end
	-- wall slots on ledges: sides (+X, -X) and back (+Z); the front (-Z) has the door
	local faces = {
		CFrame.new(fp.X / 2 + 1.5, 0, 0) * CFrame.Angles(0, math.rad(-90), 0),
		CFrame.new(-fp.X / 2 - 1.5, 0, 0) * CFrame.Angles(0, math.rad(90), 0),
		CFrame.new(0, 0, fp.Z / 2 + 1.5) * CFrame.Angles(0, math.rad(180), 0),
		CFrame.new(fp.X / 2 + 1.5, 0, fp.Z / 4) * CFrame.Angles(0, math.rad(-90), 0),
		CFrame.new(-fp.X / 2 - 1.5, 0, fp.Z / 4) * CFrame.Angles(0, math.rad(90), 0),
		CFrame.new(fp.X / 4, 0, fp.Z / 2 + 1.5) * CFrame.Angles(0, math.rad(180), 0),
	}
	local ledgeY = -fp.Y / 2 + fp.Y * 0.45
	for i = 1, math.min(wallCount, #faces) do
		slot(hb, "Slot_Wall_" .. i, CFrame.new(0, ledgeY, 0) * faces[i])
	end
end

local function buildRoom(item, model)
	local fp = item.Footprint
	local hb = hitbox(model, fp)
	local c = item.Color
	local y0, t = -fp.Y / 2, 1
	local mat = Enum.Material.WoodPlanks
	if string.find(item.Id, "Stone") or string.find(item.Id, "Keep") then mat = Enum.Material.Cobblestone end
	if string.find(item.Id, "Crystal") then mat = Enum.Material.Glass end
	part(model, "Floor", Vector3.new(fp.X, 0.6, fp.Z), CFrame.new(0, y0 + 0.3, 0), darker(c, 0.7), mat)
	local wallH = fp.Y - 1.2
	local wy = y0 + 0.6 + wallH / 2
	part(model, "WallBack", Vector3.new(fp.X, wallH, t), CFrame.new(0, wy, fp.Z / 2 - t / 2), c, mat)
	part(model, "WallL", Vector3.new(t, wallH, fp.Z), CFrame.new(-fp.X / 2 + t / 2, wy, 0), c, mat)
	part(model, "WallR", Vector3.new(t, wallH, fp.Z), CFrame.new(fp.X / 2 - t / 2, wy, 0), c, mat)
	local doorW, doorH = 4, math.min(6, wallH - 1)
	local sideW = (fp.X - doorW) / 2
	part(model, "WallF1", Vector3.new(sideW, wallH, t), CFrame.new(-fp.X / 2 + sideW / 2, wy, -fp.Z / 2 + t / 2), c, mat)
	part(model, "WallF2", Vector3.new(sideW, wallH, t), CFrame.new(fp.X / 2 - sideW / 2, wy, -fp.Z / 2 + t / 2), c, mat)
	part(model, "Lintel", Vector3.new(doorW, wallH - doorH, t), CFrame.new(0, y0 + 0.6 + doorH + (wallH - doorH) / 2, -fp.Z / 2 + t / 2), c, mat)
	part(model, "Roof", Vector3.new(fp.X, 0.6, fp.Z), CFrame.new(0, fp.Y / 2 - 0.3, 0), darker(c, 0.6), mat)
	local slots = item.TurretSlots or {}
	roomSlots(hb, fp, slots.Roof or 0, slots.Wall or 0)
	for _, a in ipairs(hb:GetChildren()) do
		if a:IsA("Attachment") and string.find(a.Name, "Slot_Wall") then
			part(model, "Ledge", Vector3.new(4.4, 0.6, 3.2), a.CFrame * CFrame.new(0, -0.3, 0.1), darker(c, 0.5), mat)
		end
	end
end

local function buildPlatform(item, model)
	local fp = item.Footprint
	local h = item.Height or 6
	local size = Vector3.new(fp.X, h + 1, fp.Z)
	local hb = hitbox(model, size)
	local c = item.Color
	local y0 = -size.Y / 2
	for _, sx in ipairs({ -1, 1 }) do
		for _, sz in ipairs({ -1, 1 }) do
			part(model, "Post", Vector3.new(1.2, h, 1.2), CFrame.new(sx * (fp.X / 2 - 0.8), y0 + h / 2, sz * (fp.Z / 2 - 0.8)), darker(c, 0.7), Enum.Material.Wood)
		end
	end
	part(model, "Deck", Vector3.new(fp.X, 1, fp.Z), CFrame.new(0, y0 + h + 0.5, 0), c, Enum.Material.WoodPlanks)
	-- ladder steps on the front so players can climb up
	for i = 1, math.floor(h / 1.5) do
		part(model, "Step", Vector3.new(3, 0.4, 0.6), CFrame.new(0, y0 + i * 1.5, -fp.Z / 2 - 0.4), darker(c, 0.85), Enum.Material.Wood)
	end
	slot(hb, "Slot_Roof_1", CFrame.new(-fp.X / 4, size.Y / 2, 0))
	slot(hb, "Slot_Roof_2", CFrame.new(fp.X / 4, size.Y / 2, 0))
end

local function buildSimple(item, model)
	local fp = item.Footprint
	hitbox(model, fp)
	local c = item.Color
	local y0 = -fp.Y / 2
	local kind = item.Kind
	if kind == "Wall" then
		local posts = math.max(2, math.floor(fp.X / 4) + 1)
		for i = 0, posts - 1 do
			local x = -fp.X / 2 + 0.4 + i * (fp.X - 0.8) / (posts - 1)
			part(model, "Post", Vector3.new(0.8, fp.Y, math.max(0.8, fp.Z)), CFrame.new(x, 0, 0), darker(c, 0.7), Enum.Material.Wood)
		end
		local mat = string.find(item.Id, "Stone") and Enum.Material.Cobblestone or Enum.Material.WoodPlanks
		part(model, "RailTop", Vector3.new(fp.X, fp.Y * 0.3, fp.Z * 0.7), CFrame.new(0, fp.Y * 0.25, 0), c, mat)
		part(model, "RailLow", Vector3.new(fp.X, fp.Y * 0.3, fp.Z * 0.7), CFrame.new(0, -fp.Y * 0.2, 0), c, mat)
	elseif kind == "Barricade" then
		local n = math.max(1, math.floor(fp.X / 3))
		for i = 0, n - 1 do
			local x = -fp.X / 2 + (i + 0.5) * fp.X / n
			part(model, "Bale", Vector3.new(fp.X / n - 0.2, fp.Y * 0.55, fp.Z), CFrame.new(x, y0 + fp.Y * 0.275, 0), c, Enum.Material.Grass)
		end
		part(model, "BaleTop", Vector3.new(fp.X * 0.6, fp.Y * 0.45, fp.Z * 0.9), CFrame.new(0, y0 + fp.Y * 0.775, 0), darker(c, 0.9), Enum.Material.Grass)
	elseif kind == "Mine" then
		part(model, "Plate", Vector3.new(fp.Y * 0.5, fp.X, fp.Z), CFrame.new(0, y0 + fp.Y * 0.25, 0) * CFrame.Angles(0, 0, math.rad(90)), Color3.fromRGB(70, 70, 75), Enum.Material.Metal, Enum.PartType.Cylinder)
		for i = 0, 3 do
			local a = math.rad(i * 90 + 45)
			part(model, "Spike", Vector3.new(0.4, fp.Y * 0.8, 0.4), CFrame.new(math.cos(a) * fp.X * 0.25, y0 + fp.Y * 0.6, math.sin(a) * fp.Z * 0.25), c, Enum.Material.Metal)
		end
	elseif kind == "Lantern" then
		part(model, "Stem", Vector3.new(fp.X * 0.35, fp.Y * 0.65, fp.Z * 0.35), CFrame.new(0, y0 + fp.Y * 0.325, 0), Color3.fromRGB(235, 230, 210))
		local cap = part(model, "Cap", Vector3.new(fp.X * 1.3, fp.Y * 0.4, fp.Z * 1.3), CFrame.new(0, y0 + fp.Y * 0.8, 0), c, Enum.Material.Neon, Enum.PartType.Ball)
		local light = Instance.new("PointLight")
		light.Color = c
		light.Range = math.min(60, (item.LightRadius or 30) * 0.6)
		light.Brightness = 2
		light.Parent = cap
	else
		part(model, "Block", fp, CFrame.new(), c)
	end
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
		pe.Color = ColorSequence.new({
			ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 80, 80)),
			ColorSequenceKeypoint.new(0.33, Color3.fromRGB(255, 240, 80)),
			ColorSequenceKeypoint.new(0.66, Color3.fromRGB(80, 200, 255)),
			ColorSequenceKeypoint.new(1, Color3.fromRGB(200, 80, 255)),
		})
	else
		pe.Color = ColorSequence.new(m.Color)
	end
	if m.Id == "Shadow" then pe.LightEmission = 0 pe.Size = NumberSequence.new(0.8, 0) end
	if m.Id == "Void" then pe.Rate = 14 end
	pe.Parent = hb
	for _, p in ipairs(model:GetDescendants()) do
		if p:IsA("BasePart") and p ~= hb and p.Material ~= Enum.Material.Neon then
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
		if item.Kind == "Room" then buildRoom(item, model)
		elseif item.Kind == "Platform" then buildPlatform(item, model)
		else buildSimple(item, model) end
	else
		model:Destroy()
		return nil
	end
	if item.Kind == "Lantern" then
		-- glowing lamp on top; the Darkness mechanic reads LightRadius
		local lamp = Instance.new("Part")
		lamp.Name = "Lamp"
		lamp.Shape = Enum.PartType.Ball
		lamp.Material = Enum.Material.Neon
		lamp.Color = Color3.fromRGB(255, 220, 140)
		lamp.Size = Vector3.new(2, 2, 2)
		lamp.Anchored, lamp.CanCollide = true, false
		local _, size = model:GetBoundingBox()
		lamp.CFrame = model:GetPivot() + Vector3.new(0, size.Y / 2 + 1, 0)
		local light = Instance.new("PointLight")
		light.Range = math.min(60, item.LightRadius or 35)
		light.Brightness = 2
		light.Color = lamp.Color
		light.Parent = lamp
		lamp.Parent = model
	end
	addMutationEffect(model, mutationId)
	return model
end

-- Weapon Tool with a chunky Handle. Melee: blade/club along the grip; Ranged: bow or sling.
function ItemModels.BuildWeaponTool(item, mutationId: string?)
	local tool = Instance.new("Tool")
	tool.Name = item.Name
	tool.CanBeDropped = false
	tool.RequiresHandle = true
	tool.ToolTip = item.Name
	local c = item.Color
	local handle = Instance.new("Part")
	handle.Name = "Handle"
	handle.Size = Vector3.new(0.5, 0.5, 2)
	handle.Color = darker(c, 0.6)
	handle.Material = Enum.Material.Wood
	handle.CanCollide = false
	handle.Massless = true
	handle.Parent = tool
	local function add(name, size, offset, color, material, shape)
		local p = Instance.new("Part")
		p.Name = name
		p.Size = size
		p.Color = color
		p.Material = material or Enum.Material.SmoothPlastic
		p.CanCollide = false
		p.Massless = true
		if shape then p.Shape = shape end
		p.CFrame = handle.CFrame * offset
		local w = Instance.new("WeldConstraint")
		w.Part0 = handle
		w.Part1 = p
		w.Parent = p
		p.Parent = tool
		return p
	end
	if item.Kind == "Melee" then
		local len = math.clamp((item.Stats.Range or 6) * 0.6, 2.5, 6)
		local wide = string.find(item.Id, "Club") or string.find(item.Id, "Hammer") or string.find(item.Id, "Mace")
		add("Head", wide and Vector3.new(1.2, 1.2, len) or Vector3.new(0.25, 0.9, len), CFrame.new(0, 0, -1 - len / 2), c, wide and Enum.Material.Wood or Enum.Material.Metal)
		add("Guard", Vector3.new(0.4, 1.4, 0.3), CFrame.new(0, 0, -1), darker(c, 0.5), Enum.Material.Metal)
		tool.Grip = CFrame.new(0, 0, 0.6) * CFrame.Angles(math.rad(-90), 0, 0)
	else
		add("Body", Vector3.new(0.4, 2.6, 0.4), CFrame.new(0, 0, -0.6), c, Enum.Material.Wood)
		add("Tip", Vector3.new(0.6, 0.6, 0.6), CFrame.new(0, 1.3, -0.6), darker(c, 0.7), Enum.Material.Neon, Enum.PartType.Ball)
		tool.Grip = CFrame.new(0, 0, 0)
	end
	local muzzle = Instance.new("Attachment")
	muzzle.Name = "Muzzle"
	muzzle.Position = Vector3.new(0, 0, -2)
	muzzle.Parent = handle
	tool:SetAttribute("ItemId", item.Id)
	tool:SetAttribute("Kind", item.Kind)
	local m = mutationId and Mutations.ById[mutationId]
	if m then
		for _, p in ipairs(tool:GetChildren()) do
			if p:IsA("BasePart") then p.Color = p.Color:Lerp(m.Color, 0.4) end
		end
		local pe = Instance.new("ParticleEmitter")
		pe.Rate = 5
		pe.Lifetime = NumberRange.new(0.6, 1)
		pe.Speed = NumberRange.new(0.5, 1)
		pe.Size = NumberSequence.new(0.25, 0)
		pe.LightEmission = 0.8
		pe.Color = ColorSequence.new(m.Color)
		pe.Parent = handle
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
