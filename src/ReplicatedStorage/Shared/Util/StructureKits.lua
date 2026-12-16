-- StructureKits: dress a code-built structure with a Creator Store model (user 2026-12-16: "also use roblox assets for
-- really nice structures that we can use"). Data: Data.StructureKits. Review: docs/design-review/structure-assets/.
--
-- The code-built model keeps everything the game relies on: the invisible Hitbox (PrimaryPart), the turret slot
-- Attachments, the solid parts monsters and players bump into (hidden, still colliding), fortress Cell folders, the
-- parts PlacementService cuts for passages and copies for rubble. The kit is only the look: a clone fitted into the
-- hitbox, anchored, never colliding, queried or touched. With the data off, no kit for the item, or the kit missing
-- from ReplicatedStorage, every call returns nil and the code-built look stays.
--
-- Hook (ItemModels; see docs/design-review/structure-assets/BRIEF.md "Wire in"):
--   ItemModels.Build, after the structure builder and before addMutationEffect (fortresses dress their rooms instead):
--     if item.Category == "Structure" and not item.Fortress then StructureKits.Dress(item, model, look(item)) end
--   buildFortress, right after buildRoom(fake, sub) (the room is still at the origin):
--     StructureKits.Dress(fake, sub, look(fake), cell.Keep and "Keep" or cell.Tower and "Tower" or "Room")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Data = script.Parent.Parent:WaitForChild("Data")
local Kits = require(Data:WaitForChild("StructureKits"))
local Rarities = require(Data:WaitForChild("Rarities"))

local StructureKits = {}

-- anything that does something; a stored kit is cleaned in Studio, this is the safety net
local DROP = { "LuaSourceContainer", "ClickDetector", "ProximityPrompt", "DragDetector", "Sound", "Humanoid" }

local function isDropped(d: Instance): boolean
	for _, cls in ipairs(DROP) do
		if d:IsA(cls) then return true end
	end
	return false
end

local function tierOrder(item): number
	local r = Rarities.ById and Rarities.ById[item.Rarity]
	return r and r.Order or 1
end

-- the entry at tier o, else the nearest tier below it
local function atTier(list, o: number): string?
	if type(list) ~= "table" then return nil end
	for k = o, 1, -1 do
		if list[k] then return list[k] end
	end
	return nil
end

local function specOf(name: string)
	return (Kits.Kits or {})[name] or {}
end

local function folder(): Instance?
	return ReplicatedStorage:FindFirstChild(Kits.Folder or "StructureKits")
end

local function template(name: string): Instance?
	local f = folder()
	return f and f:FindFirstChild(name)
end

-- palette key (or Color3) for a part: its own name in Paint, else the nearest ancestor's, up to the kit's root
local function paintKey(p: Instance, root: Instance, paint)
	local i: Instance? = p
	while i do
		local k = paint[i.Name]
		if k ~= nil then return k end
		if i == root then return nil end
		i = i.Parent
	end
	return nil
end

local function kept(name: string, keep): boolean
	for _, k in ipairs(keep) do
		if k == name then return true end
		if string.sub(k, -1) == "*" and string.sub(name, 1, #k - 1) == string.sub(k, 1, -2) then return true end
	end
	return false
end

-- Which kit dresses this item. role: nil for a whole structure, "Keep" / "Tower" / "Room" for a fortress room.
function StructureKits.Pick(item, role: string?): string?
	if not Kits.Enabled or type(item) ~= "table" then return nil end
	if role then
		return atTier((Kits.Fortress or {})[role], tierOrder(item))
	end
	local own = (Kits.Items or {})[item.Id]
	if own ~= nil then return own or nil end -- false: this item keeps its code-built look
	return atTier((Kits.ByKind or {})[item.Kind], tierOrder(item))
end

-- Uniform scale that fits a kit of bounding size `size` into a box of size `box` (spec: see Data.StructureKits).
function StructureKits.ScaleFor(size: Vector3, box: Vector3, spec): number
	spec = spec or {}
	local sx, sy, sz = math.max(size.X, 1e-3), math.max(size.Y, 1e-3), math.max(size.Z, 1e-3)
	local fit = spec.Fit or "Footprint"
	local s
	if fit == "Height" then
		s = box.Y / sy
	elseif fit == "Width" then
		s = box.X / sx
	elseif fit == "Depth" then
		s = box.Z / sz
	else
		s = math.min(box.X / sx, box.Z / sz)
	end
	s *= spec.Fill or 1
	local maxH = spec.MaxHeight or Kits.MaxHeight or 1.5
	if fit ~= "Height" and sy * s > box.Y * maxH then s = box.Y * maxH / sy end
	return math.clamp(s, spec.MinScale or 0.02, spec.MaxScale or 100)
end

-- Clone kit `name` and fit it into a box of size `box` centred on `at` (the box's floor is at -box.Y / 2 in its
-- frame), paint it from `palette` (ItemModels look()) and parent it to `parent`. Returns the clone, or nil when the
-- kit is missing or has no parts.
function StructureKits.Place(parent: Instance, name: string, box: Vector3, at: CFrame, palette): Model?
	local src = template(name)
	if not src then return nil end
	local spec = specOf(name)
	local clone: Model
	if src:IsA("Model") then
		clone = src:Clone()
	elseif src:IsA("BasePart") then
		clone = Instance.new("Model")
		src:Clone().Parent = clone
	else
		return nil
	end
	for _, d in ipairs(clone:GetDescendants()) do
		if d.Parent and isDropped(d) then d:Destroy() end
	end
	local parts = {}
	for _, d in ipairs(clone:GetDescendants()) do
		if d:IsA("BasePart") then table.insert(parts, d) end
	end
	if #parts == 0 then
		clone:Destroy()
		return nil
	end
	clone.Name = "Kit_" .. name
	clone:SetAttribute("Kit", name)

	-- measure in world axes: no PrimaryPart, a pivot with no turn, the kit turned by Yaw about it
	clone.PrimaryPart = nil
	local pos = clone:GetPivot().Position
	clone.WorldPivot = CFrame.new(pos)
	local yaw = spec.Yaw or 0
	if yaw % 360 ~= 0 then
		clone:PivotTo(CFrame.new(pos) * CFrame.Angles(0, math.rad(yaw), 0))
		clone.WorldPivot = CFrame.new(pos)
	end
	local _, size = clone:GetBoundingBox()
	local s = StructureKits.ScaleFor(size, box, spec)
	if math.abs(s - 1) > 1e-4 then clone:ScaleTo(clone:GetScale() * s) end

	-- bottom centre onto the box's floor centre (plus Lift / Offset), turned with `at`
	local bcf, bsize = clone:GetBoundingBox()
	local bottom = bcf.Position - Vector3.new(0, bsize.Y / 2, 0)
	clone:PivotTo(CFrame.new(-bottom) * clone:GetPivot())
	local off = spec.Offset or Vector3.zero
	clone:PivotTo(at * CFrame.new(off.X, -box.Y / 2 + (spec.Lift or 0) + off.Y, off.Z) * clone:GetPivot())

	local minVol = Kits.ShadowMinVolume or 4
	local paint = spec.Paint or Kits.Paint or {}
	for _, p in ipairs(parts) do
		p.Anchored = true
		p.CanCollide = false
		p.CanQuery = false
		p.CanTouch = false
		p.Massless = true
		p.CastShadow = p.CastShadow and p.Size.X * p.Size.Y * p.Size.Z > minVol
		if palette then
			local key = paintKey(p, clone, paint)
			local col = key
			if type(key) == "string" then col = palette[key] end
			if typeof(col) == "Color3" then
				p.Color = col
				local mat = spec.PaintMaterial and type(key) == "string" and palette[key .. "Mat"]
				if typeof(mat) == "EnumItem" then p.Material = mat end
			end
		end
	end
	clone.Parent = parent
	return clone
end

-- Hide the code-built look of `model`. Its parts stay where they are and keep colliding (and PlacementService still
-- finds them by name). Kept visible: kit clones, the PrimaryPart, Neon parts (KeepNeon), parts named in Keep and
-- parts with the attribute KitKeep. Returns how many parts it hid.
function StructureKits.HideCodeBuilt(model: Instance, spec): number
	spec = spec or {}
	local keep = spec.Keep or Kits.Keep or {}
	local keepNeon = Kits.KeepNeon ~= false
	if spec.KeepNeon ~= nil then keepNeon = spec.KeepNeon end
	local primary = model:IsA("Model") and model.PrimaryPart or nil
	local clones = {}
	for _, d in ipairs(model:GetDescendants()) do
		if d:IsA("Model") and d:GetAttribute("Kit") then table.insert(clones, d) end
	end
	local n = 0
	for _, d in ipairs(model:GetDescendants()) do
		if d:IsA("BasePart") and d ~= primary and d.Transparency < 1 and not d:GetAttribute("KitKeep")
			and not (keepNeon and d.Material == Enum.Material.Neon) and not kept(d.Name, keep) then
			local inKit = false
			for _, c in ipairs(clones) do
				if d:IsDescendantOf(c) then inKit = true break end
			end
			if not inKit then
				d:SetAttribute("KitT", d.Transparency)
				d.Transparency = 1
				d.CastShadow = false
				for _, x in ipairs(d:GetChildren()) do
					if x:IsA("Decal") or x:IsA("Texture") then
						x.Transparency = 1
					elseif x:IsA("SurfaceGui") then
						x.Enabled = false
					end
				end
				n += 1
			end
		end
	end
	return n
end

-- The hook: dress `model` (a whole structure, or a fortress room before it is moved into place) with its kit, fitted
-- to its PrimaryPart. `palette` is ItemModels look(item). Returns the kit clone, or nil (the code-built look stays).
function StructureKits.Dress(item, model: Model, palette, role: string?): Model?
	local name = StructureKits.Pick(item, role)
	if not name then return nil end
	local hb = model.PrimaryPart
	if not hb then return nil end
	local clone = StructureKits.Place(model, name, hb.Size, hb.CFrame, palette)
	if not clone then return nil end
	local spec = specOf(name)
	if (spec.Hide or "Visual") == "Visual" then StructureKits.HideCodeBuilt(model, spec) end
	model:SetAttribute("Kit", name)
	return clone
end

-- For the PC session (command bar): one line per stored kit with its size, parts, MeshParts, textured MeshParts
-- (Color does not tint those), parts under a TeamColor folder, and anything that should have been cleaned out.
function StructureKits.Report(): string
	local f = folder()
	if not f then
		local msg = "[StructureKits] no ReplicatedStorage." .. (Kits.Folder or "StructureKits")
		print(msg)
		return msg
	end
	local lines = {}
	for _, k in ipairs(f:GetChildren()) do
		local parts, meshes, textured, team, clean = 0, 0, 0, 0, 0
		for _, d in ipairs(k:GetDescendants()) do
			if d:IsA("BasePart") then
				parts += 1
				if d:IsA("MeshPart") then
					meshes += 1
					if d.TextureID ~= "" or d:FindFirstChildOfClass("SurfaceAppearance") then textured += 1 end
				end
				if paintKey(d, k, { TeamColor = true }) then team += 1 end
			elseif isDropped(d) then
				clean += 1
			end
		end
		local size = Vector3.zero
		if k:IsA("Model") and parts > 0 then
			local _, s = k:GetBoundingBox()
			size = s
		elseif k:IsA("BasePart") then
			size = k.Size
		end
		table.insert(lines, string.format("[StructureKits] %s  %.1f x %.1f x %.1f  parts %d  meshparts %d  textured %d"
			.. "  teamcolor %d  to-clean %d%s", k.Name, size.X, size.Y, size.Z, parts, meshes, textured, team, clean,
			(Kits.Kits or {})[k.Name] and "" or "  (not in Data.StructureKits.Kits)"))
	end
	if #lines == 0 then table.insert(lines, "[StructureKits] the folder is empty") end
	local out = table.concat(lines, "\n")
	print(out)
	return out
end

return StructureKits
