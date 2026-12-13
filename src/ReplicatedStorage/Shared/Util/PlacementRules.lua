-- PlacementRules: shared placement math, used by the server to decide and by the client to
-- preview. Placed things always stand level: the hitbox sits on the highest ground under the
-- footprint and a foundation fills the gap down to the lowest ground.
--   GroundPlacement(item, x, z, rotationDeg, ignore) -> result | nil, reason
--     result = { CFrame (hitbox center), Size, Top, MinGround, FoundationHeight }
--   SlotPlacement(item, hostModel, slotName) -> result | nil, reason
--   SnapRoom(item, x, z, rotationDeg) -> x, z, rotationDeg

local RS = game:GetService("ReplicatedStorage")
local Data = script.Parent.Parent:WaitForChild("Data")
local GameConfig = require(Data:WaitForChild("GameConfig"))
local ItemModels = require(script.Parent:WaitForChild("ItemModels"))

local P = GameConfig.Placement
local PlacementRules = {}

local rayParams = RaycastParams.new()
rayParams.FilterType = Enum.RaycastFilterType.Include
rayParams.FilterDescendantsInstances = { workspace.Terrain }

function PlacementRules.GroundHeight(x: number, z: number): number?
	local hit = workspace:Raycast(Vector3.new(x, 400, z), Vector3.new(0, -800, 0), rayParams)
	return hit and hit.Position.Y or nil
end

local function spawnPoints()
	local list = {}
	local rs = RS:FindFirstChild("RunState")
	if rs then
		for name, v in pairs(rs:GetAttributes()) do
			if typeof(v) == "Vector3" and string.sub(name, 1, 8) == "SpawnPos" then table.insert(list, v) end
		end
	end
	return list
end

local function overlapParams()
	local list = {}
	local placed = workspace:FindFirstChild("Placed")
	if placed then table.insert(list, placed) end
	local map = workspace:FindFirstChild("Map")
	if map then
		for _, n in ipairs({ "Core", "Gates", "CoopShop" }) do
			local c = map:FindFirstChild(n)
			if c then table.insert(list, c) end
		end
	end
	local op = OverlapParams.new()
	op.FilterType = Enum.RaycastFilterType.Include
	op.FilterDescendantsInstances = list
	return op
end

-- True if the box overlaps another placed thing, the Core, a gate or the co-op shop.
function PlacementRules.Overlaps(cf: CFrame, size: Vector3, ignore): boolean
	local parts = workspace:GetPartBoundsInBox(cf, size - Vector3.new(0.3, 0.3, 0.3), overlapParams())
	for _, p in ipairs(parts) do
		if not (ignore and p:IsDescendantOf(ignore)) then return true end
	end
	return false
end

function PlacementRules.GroundPlacement(item, x: number, z: number, rot: number, ignore)
	if item.Category == "Turret" and not table.find(item.Mounts or {}, "Ground") then
		return nil, "This turret must go on a room or platform"
	end
	if x ~= x or z ~= z or rot ~= rot then return nil, "Bad position" end
	local size = ItemModels.Size(item)
	if Vector2.new(x, z).Magnitude > P.MaxRadius then return nil, "Too far from the Core" end
	for _, sp in ipairs(spawnPoints()) do
		if Vector2.new(x - sp.X, z - sp.Z).Magnitude < P.SpawnClearance then return nil, "Too close to an enemy gate" end
	end
	local rotCF = CFrame.Angles(0, math.rad(rot), 0)
	local hx, hz = size.X / 2, size.Z / 2
	local top, low = -math.huge, math.huge
	for _, o in ipairs({ { 0, 0 }, { -hx, -hz }, { hx, -hz }, { -hx, hz }, { hx, hz }, { 0, -hz }, { 0, hz }, { -hx, 0 }, { hx, 0 } }) do
		local w = rotCF * Vector3.new(o[1], 0, o[2])
		local gy = PlacementRules.GroundHeight(x + w.X, z + w.Z)
		if not gy then return nil, "No ground here" end
		top = math.max(top, gy)
		low = math.min(low, gy)
	end
	if top - low > P.MaxFoundation then return nil, "Too steep here" end
	local cf = CFrame.new(x, top + size.Y / 2, z) * rotCF
	if PlacementRules.Overlaps(cf, size, ignore) then return nil, "Something is in the way" end
	return { CFrame = cf, Size = size, Top = top, MinGround = low, FoundationHeight = top - low }
end

-- Slot attachment on a placed room/platform; slot type from the name (Slot_Roof_1 / Slot_Wall_2).
function PlacementRules.SlotPlacement(item, host, slotName: string)
	if item.Category ~= "Turret" then return nil, "Only turrets go in slots" end
	if typeof(host) ~= "Instance" or type(slotName) ~= "string" then return nil, "No slot there" end
	local hb = host.PrimaryPart
	local a = hb and hb:FindFirstChild(slotName)
	if not a or not a:IsA("Attachment") then return nil, "No slot there" end
	local slotType = string.match(slotName, "^Slot_(%a+)_")
	if not table.find(item.Mounts or {}, slotType) then return nil, item.Name .. " can't be mounted on a " .. string.lower(slotType or "?") end
	if host:GetAttribute("Used_" .. slotName) then return nil, "That slot is taken" end
	local size = ItemModels.Size(item)
	return { CFrame = a.WorldCFrame * CFrame.new(0, size.Y / 2, 0), Size = size, FoundationHeight = 0 }
end

-- Snaps a room edge to edge next to the nearest placed room (same rotation) when close.
function PlacementRules.SnapRoom(item, x: number, z: number, rot: number)
	local placed = workspace:FindFirstChild("Placed")
	if not placed or item.Kind ~= "Room" then return x, z, rot end
	local size = ItemModels.Size(item)
	local bestPos, bestRot, bestD = nil, nil, math.huge
	for _, m in ipairs(placed:GetChildren()) do
		if m:GetAttribute("Kind") == "Room" and m.PrimaryPart then
			local hcf = m.PrimaryPart.CFrame
			local hs = m.PrimaryPart.Size
			local lp = hcf:PointToObjectSpace(Vector3.new(x, hcf.Y, z))
			for _, side in ipairs({ { 1, 0 }, { -1, 0 }, { 0, 1 }, { 0, -1 } }) do
				local off = Vector3.new(side[1] * (hs.X + size.X) / 2, 0, side[2] * (hs.Z + size.Z) / 2)
				local d = (Vector3.new(lp.X, 0, lp.Z) - off).Magnitude
				if d < bestD then
					bestD = d
					-- keep the new room's floor level with the host's floor
					bestPos = hcf:PointToWorldSpace(off - Vector3.new(0, hs.Y / 2 - size.Y / 2, 0))
					local _, ry = hcf:ToEulerAnglesYXZ()
					bestRot = math.deg(ry)
				end
			end
		end
	end
	if bestPos and bestD < math.max(size.X, size.Z) / 2 + P.RoomSnapDistance then
		return bestPos.X, bestPos.Z, bestRot
	end
	return x, z, rot
end

return PlacementRules
