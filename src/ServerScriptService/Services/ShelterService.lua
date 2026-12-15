-- ShelterService: is a spot sheltered from weather? (CLAUDE.md D6: inside a fortress room, or under a
-- world's shade parts. A single wall does not count.)
--   inside the hitbox of a placed Room (workspace.Placed model with Kind = "Room"), or
--   a part above it (within 60 studs) that has the attribute Shade = true (or its model has).
local ShelterService = {}
local params = RaycastParams.new()
params.FilterType = Enum.RaycastFilterType.Include

local function inRoom(pos)
	local placed = workspace:FindFirstChild("Placed")
	if not placed then return false end
	for _, m in ipairs(placed:GetChildren()) do
		if (m:GetAttribute("Kind") == "Room" or m:GetAttribute("Fortress")) and m.PrimaryPart then
			local hb = m.PrimaryPart
			local rel = hb.CFrame:PointToObjectSpace(pos)
			local s = hb.Size / 2 + Vector3.new(0.5, 2, 0.5)
			if math.abs(rel.X) <= s.X and math.abs(rel.Y) <= s.Y and math.abs(rel.Z) <= s.Z then return true end
		end
	end
	return false
end

local function shaded(pos)
	local list = {}
	local decor = workspace:FindFirstChild("Map") and workspace.Map:FindFirstChild("Decor")
	if decor then table.insert(list, decor) end
	if workspace:FindFirstChild("Placed") then table.insert(list, workspace.Placed) end
	params.FilterDescendantsInstances = list
	local hit = workspace:Raycast(pos + Vector3.new(0, 2, 0), Vector3.new(0, 60, 0), params)
	if not hit then return false end
	local inst = hit.Instance
	while inst and inst ~= workspace do
		if inst:GetAttribute("Shade") then return true end
		inst = inst.Parent
	end
	return false
end

function ShelterService:IsSheltered(pos)
	return inRoom(pos) or shaded(pos)
end

function ShelterService:PlayerSheltered(player)
	local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
	return root ~= nil and self:IsSheltered(root.Position)
end

return ShelterService
