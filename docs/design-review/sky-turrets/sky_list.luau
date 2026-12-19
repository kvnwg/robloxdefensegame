-- [sky] list: every turret-looking model in workspace, where it is and what is under it
local RS = game:GetService("ReplicatedStorage")
local ok, Catalog = pcall(require, RS.Shared.Util.ItemCatalog)
local turretIds = {}
if ok and Catalog then
	for _, it in ipairs(Catalog.All) do
		if it.Category == "Turret" then turretIds[it.Id] = true end
	end
end
local function isTurret(m)
	if not m:IsA("Model") then return false end
	if m:GetAttribute("Category") == "Turret" or turretIds[m.Name] then return true end
	local head = m:FindFirstChild("Head")
	return head ~= nil and head:IsA("Model") and head.PrimaryPart ~= nil and head.PrimaryPart.Name == "YawPivot"
end
local params = RaycastParams.new()
params.FilterType = Enum.RaycastFilterType.Exclude
local placedFolder = workspace:FindFirstChild("Placed")
local n = 0
for _, m in ipairs(workspace:GetDescendants()) do
	if isTurret(m) and not (m.Parent and isTurret(m.Parent)) then
		n += 1
		local hb = m.PrimaryPart
		local cf, size = m:GetBoundingBox()
		local pos = hb and hb.Position or cf.Position
		local base = hb and (hb.Position.Y - hb.Size.Y / 2) or (cf.Y - size.Y / 2)
		local foot = base
		for _, p in ipairs(m:GetChildren()) do
			if p:IsA("BasePart") and p.Name == "Foundation" then foot = math.min(foot, p.Position.Y - p.Size.Y / 2) end
		end
		local ex = { m }
		for _, pl in ipairs(game:GetService("Players"):GetPlayers()) do
			if pl.Character then table.insert(ex, pl.Character) end
		end
		params.FilterDescendantsInstances = ex
		local hit = workspace:Raycast(Vector3.new(pos.X, base + 0.1, pos.Z), Vector3.new(0, -3000, 0), params)
		local under = hit and ("%.1f studs over %s"):format(math.max(0, foot - hit.Position.Y), hit.Instance:GetFullName())
			or "NOTHING under it"
		local who = (placedFolder and m:IsDescendantOf(placedFolder))
			and ("placed by the game, PlacedId " .. tostring(m:GetAttribute("PlacedId"))) or "NOT placed by the game"
		print(("[sky] %s | at (%.0f, %.0f, %.0f) | floor %.1f | %s | %s"):format(m:GetFullName(), pos.X, pos.Y, pos.Z, base, under, who))
	end
end
print(("[sky] %d turret-looking models in workspace"):format(n))
for _, name in ipairs({ "PullFx", "AssemblyFx", "ClientBuild", "ClientFx", "ArtKitPreview" }) do
	local f = workspace:FindFirstChild(name)
	if f then print(("[sky] workspace.%s holds %d things"):format(name, #f:GetChildren())) end
end
for _, c in ipairs(workspace:GetChildren()) do
	if c:IsA("Model") or c:IsA("BasePart") then
		local p = c:IsA("Model") and c:GetPivot().Position or c.Position
		print(("[sky] top level: %s (%s) at (%.0f, %.0f, %.0f)"):format(c.Name, c.ClassName, p.X, p.Y, p.Z))
	end
end
