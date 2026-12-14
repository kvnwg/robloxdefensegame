-- LobbyMuseum: the Item Index museum in the lobby is a showpiece (user decision 2026-12-14).
-- The hall behind the marble museum front (MapTools.LobbyCaves, "Museum" theme) shows only the
-- Lobby.Museum.ShowcaseCount rarest turrets, slowly turning on lit pedestals with a "1 in N" plaque.
-- Walking into the hall opens the Index menu on the HUD (ProgressMenuController.Open("Index")); it opens
-- again only after the player has walked back out.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Data = ReplicatedStorage.Shared.Data
local Lobby = require(Data.Lobby)
local Rarities = require(Data.Rarities)
local ItemCatalog = require(ReplicatedStorage.Shared.Util.ItemCatalog)
local ItemModels = require(ReplicatedStorage.Shared.Util.ItemModels)
local NumberFormat = require(ReplicatedStorage.Shared.Util.NumberFormat)
local UIKit = require(script.Parent.UIKit)

local LobbyMuseum = {}
local M = Lobby.Museum
local MAT = Enum.Material
local MARBLE = Color3.fromHex("ece6da")
local GOLD = Color3.fromHex("d9ad3c")

local function newPart(parent, props)
	local p = Instance.new(props.Class or "Part")
	props.Class = nil
	p.Anchored = true
	p.CanCollide = props.CanCollide or false
	props.CanCollide = nil
	p.CanQuery = false
	p.CanTouch = false
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	for k, v in pairs(props) do p[k] = v end
	p.Parent = parent
	return p
end

local function tierOf(item)
	for _, t in ipairs(Rarities.List) do
		if t.Id == item.Rarity then return t end
	end
	return Rarities.List[#Rarities.List]
end

local function showcaseItems()
	local list = {}
	for _, item in ipairs(ItemCatalog.All) do
		if item.Category == (M.ShowcaseCategory or "Turret") and not item.World then table.insert(list, item) end
	end
	table.sort(list, function(a, b) return a.Chance > b.Chance end)
	local out = {}
	for i = 1, math.min(M.ShowcaseCount or 2, #list) do out[i] = list[i] end
	return out
end

local function buildShowcase(folder, origin, item, x)
	local tier = tierOf(item)
	local h = M.PedestalHeight
	local base = origin * CFrame.new(x, 0, M.ShowcaseDepth)
	newPart(folder, { Name = "PedestalFoot", Size = Vector3.new(9, 1.2, 9), CFrame = base * CFrame.new(0, 0.6, 0), Color = MARBLE, Material = MAT.Marble, CanCollide = true })
	newPart(folder, {
		Name = "Pedestal", Shape = Enum.PartType.Cylinder, Size = Vector3.new(h - 2.4, 6, 6),
		CFrame = base * CFrame.new(0, 1.2 + (h - 2.4) / 2, 0) * CFrame.Angles(0, 0, math.rad(90)), Color = MARBLE, Material = MAT.Marble, CanCollide = true,
	})
	newPart(folder, { Name = "PedestalTop", Size = Vector3.new(8, 1.2, 8), CFrame = base * CFrame.new(0, h - 0.6, 0), Color = MARBLE, Material = MAT.Marble, CanCollide = true })
	newPart(folder, { Name = "GoldBand", Size = Vector3.new(8.2, 0.35, 8.2), CFrame = base * CFrame.new(0, h - 1.25, 0), Color = GOLD, Material = MAT.Foil, CastShadow = false })
	local ring = newPart(folder, {
		Name = "TierRing", Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.15, 7.4, 7.4),
		CFrame = base * CFrame.new(0, h + 0.08, 0) * CFrame.Angles(0, 0, math.rad(90)), Color = tier.Color, Material = MAT.Neon, CastShadow = false,
	})
	local light = Instance.new("PointLight")
	light.Color, light.Range, light.Brightness, light.Shadows = tier.Color, 12, 0.7, false
	light.Parent = ring
	local sparkle = Instance.new("ParticleEmitter")
	sparkle.Color = ColorSequence.new(tier.Color, Color3.new(1, 1, 1))
	sparkle.LightEmission = 1
	sparkle.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.35), NumberSequenceKeypoint.new(1, 0) })
	sparkle.Lifetime = NumberRange.new(1.4, 2.2)
	sparkle.Rate = 5
	sparkle.Speed = NumberRange.new(1, 2.5)
	sparkle.SpreadAngle = Vector2.new(25, 25)
	sparkle.EmissionDirection = Enum.NormalId.Right -- the cylinder's axis points up
	sparkle.Parent = ring

	-- plaque on the front of the pedestal, facing the entrance
	local plaque = newPart(folder, { Name = "Plaque", Size = Vector3.new(5.4, 2.6, 0.3), CFrame = base * CFrame.new(0, h * 0.55, -3.1), Color = Color3.fromHex("2a1d12"), Material = MAT.Wood })
	newPart(folder, { Name = "PlaqueFrame", Size = Vector3.new(5.8, 3, 0.2), CFrame = base * CFrame.new(0, h * 0.55, -3.0), Color = GOLD, Material = MAT.Foil, CastShadow = false })
	local g = Instance.new("SurfaceGui")
	g.Face = Enum.NormalId.Front
	g.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	g.PixelsPerStud = 40
	g.LightInfluence = 0
	g.MaxDistance = 120
	g.Parent = plaque
	UIKit.label(g, {
		Size = UDim2.fromScale(0.92, 0.5), Position = UDim2.fromScale(0.04, 0.06), Max = 34, Text = item.Name, TextColor3 = tier.Color,
	})
	UIKit.label(g, {
		Size = UDim2.fromScale(0.92, 0.36), Position = UDim2.fromScale(0.04, 0.58), Max = 28,
		Text = ("%s  ·  %s"):format(string.upper(tier.Name or tier.Id), NumberFormat.Odds(item.Chance)), TextColor3 = Color3.fromHex("f6ead0"),
	})

	-- the item itself, bigger than life, turning slowly
	local model = ItemModels.Build(item)
	if not model then return nil end
	for _, d in ipairs(model:GetDescendants()) do
		if d:IsA("BasePart") then
			d.Anchored = true
			d.CanCollide = false
			d.CanQuery = false
			d.CanTouch = false
			-- neon parts bloom into a white blob under the hall lights; show their colour instead
			if d.Material == MAT.Neon then d.Material = MAT.SmoothPlastic end
		elseif d:IsA("PointLight") or d:IsA("SpotLight") then
			d.Brightness *= 0.4
		end
	end
	model:ScaleTo(M.ShowcaseScale)
	local _, size = model:GetBoundingBox()
	model.Parent = folder
	return { Model = model, Base = base * CFrame.new(0, h + size.Y / 2 + 0.6, 0), Phase = x * 0.13 }
end

function LobbyMuseum.Setup(ctx)
	local museum = ctx.Lobby:WaitForChild("Museum", 30)
	if not museum then return end
	local origin = museum:GetAttribute("Origin")
	if typeof(origin) ~= "CFrame" then return end
	local folder = Instance.new("Folder")
	folder.Name = "Showcase"
	folder.Parent = museum

	-- the old collection board is replaced by the HUD menu
	for _, name in ipairs({ "CollectionBoard", "BoardFrame" }) do
		local p = museum:FindFirstChild(name)
		if p then
			for _, d in ipairs(p:GetDescendants()) do
				if d:IsA("SurfaceGui") then d.Enabled = false end
			end
			if p:IsA("BasePart") then p.Transparency = 1; p.CanCollide = false end
		end
	end

	local shows = {}
	local items = showcaseItems()
	for i, item in ipairs(items) do
		local x = (i - (#items + 1) / 2) * M.ShowcaseSpacing
		local s = buildShowcase(folder, origin, item, x)
		if s then table.insert(shows, s) end
	end

	local t0 = os.clock()
	local conn
	conn = RunService.RenderStepped:Connect(function()
		if not ctx.Alive() or not folder.Parent then conn:Disconnect() return end
		local t = os.clock() - t0
		for _, s in ipairs(shows) do
			s.Model:PivotTo(s.Base * CFrame.new(0, math.sin(t * 1.2 + s.Phase) * 0.5, 0) * CFrame.Angles(0, t * M.SpinSpeed + s.Phase, 0))
		end
	end)

	-- walking into the hall opens the Index menu
	local player = Players.LocalPlayer
	local inside = false
	task.spawn(function()
		local ProgressMenuController = require(script.Parent.ProgressMenuController)
		while ctx.Alive() and folder.Parent do
			task.wait(0.2)
			local char = player.Character
			local root = char and char:FindFirstChild("HumanoidRootPart")
			local now = false
			if root then
				local p = origin:PointToObjectSpace(root.Position)
				local z = M.OpenZone
				now = math.abs(p.X) <= z.HalfWidth and p.Z >= z.From and p.Z <= z.To and math.abs(p.Y) <= z.Height
			end
			if now and not inside and ProgressMenuController.Open then
				ProgressMenuController.Open("Index")
			end
			inside = now
		end
	end)
end

return LobbyMuseum
