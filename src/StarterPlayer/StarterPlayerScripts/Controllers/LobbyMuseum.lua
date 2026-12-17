-- LobbyMuseum: fills the Item Index museum hall in the lobby (user request 2026-12-14, review
-- docs/design-review/lobby-museum). The hall itself (MapTools.LobbyPremium.Museum -> Lobby.Museum.Hall) is a dark
-- gallery; this client puts the exhibits in it and writes the labels:
--   Centerpiece      the rarest Lobby.Museum.ShowcaseCategory item, turning under glass, with a lectern label
--   Vitrine_<Tier>   the rarest item of that tier not shown yet (turrets first), with a black-and-gold label
--   Painting_<n>     world n's landscape (the same art as its lobby door, LobbyPortals.DrawArt) and a brass label
--   Feature          the rarity scale: one gem per tier
--   Front.Frieze     "HALL OF RARITIES" over the outside door
-- Walking a few steps into the hall opens the Index menu (ProgressMenuController.Open("Index")); walking back out
-- of the door closes it again (user request).
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

-- (perf 2026-12-17) whether something `radius` studs round `pos` can be on screen: within the camera's view cone
-- (plus 10 degrees) or round the camera; and how often to move it: every frame near, every 3rd or 4th far away
local viewFrame, viewPos, viewLook, viewCos = -1, Vector3.zero, Vector3.zAxis, 0
local function inView(cam, pos, radius)
	local f = workspace.DistributedGameTime -- the camera's cone is worked out once a frame, not once a thing
	if f ~= viewFrame then
		viewFrame = f
		local cf = cam.CFrame
		viewPos, viewLook = cf.Position, cf.LookVector
		local vp = cam.ViewportSize
		local half = math.atan(math.tan(math.rad(cam.FieldOfView) / 2) * math.sqrt(1 + (vp.X / math.max(vp.Y, 1)) ^ 2))
		viewCos = math.cos(math.min(half + 0.17, 1.55))
	end
	local d = pos - viewPos
	local dist = d.Magnitude
	if dist <= radius then return true, dist end
	return d:Dot(viewLook) > dist * viewCos - radius, dist
end
local function moveEvery(dist)
	return dist < 50 and 1 or (dist < 100 and 3 or 4)
end

local Data = ReplicatedStorage.Shared.Data
local Lobby = require(Data.Lobby)
local Rarities = require(Data.Rarities)
local Worlds = require(Data.Worlds)
local ItemCatalog = require(ReplicatedStorage.Shared.Util.ItemCatalog)
local ItemModels = require(ReplicatedStorage.Shared.Util.ItemModels)
local NumberFormat = require(ReplicatedStorage.Shared.Util.NumberFormat)
local UIKit = require(script.Parent.UIKit)
local RarityText = require(script.Parent.RarityText)

local LobbyMuseum = {}
local M = Lobby.Museum
local MAT = Enum.Material
local GOLD_TEXT = Color3.fromRGB(236, 200, 112)
local CREAM = Color3.fromRGB(246, 234, 208)
local INK = Color3.fromRGB(40, 28, 16)

local function tierOf(id)
	return Rarities.ById and Rarities.ById[id] or Rarities.List[#Rarities.List]
end
local function tierName(t) return string.upper(t.Name or t.Id) end

-- exhibits: the rarest items first, nothing twice
local used = {}
local function rarest(filter)
	local best
	for _, item in ipairs(ItemCatalog.All) do
		if not used[item.Id] and not item.World and filter(item) and (not best or item.Chance > best.Chance) then best = item end
	end
	if best then used[best.Id] = true end
	return best
end

local function surface(part, ppsOrSize, light)
	local g = Instance.new("SurfaceGui")
	g.Face = Enum.NormalId.Front
	if typeof(ppsOrSize) == "Vector2" then
		g.SizingMode = Enum.SurfaceGuiSizingMode.FixedSize
		g.CanvasSize = ppsOrSize
	else
		g.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
		g.PixelsPerStud = ppsOrSize
	end
	g.LightInfluence = light or 0
	g.MaxDistance = 160
	g.Parent = part
	return g
end

-- the item model, sized to fit its case and standing on the slot
local function mount(folder, item, slot)
	local model = ItemModels.Build(item)
	if not model then return nil end
	for _, d in ipairs(model:GetDescendants()) do
		if d:IsA("BasePart") then
			d.Anchored, d.CanCollide, d.CanQuery, d.CanTouch = true, false, false, false
			-- neon parts bloom into a white blob under the case lights; show their colour instead
			if d.Material == MAT.Neon then d.Material = MAT.SmoothPlastic end
		elseif d:IsA("PointLight") or d:IsA("SpotLight") then
			d.Brightness *= 0.4
		end
	end
	local _, size = model:GetBoundingBox()
	local fitW, fitH = slot:GetAttribute("FitW") or 3, slot:GetAttribute("FitH") or 4
	local k = math.min(fitW / math.max(0.1, math.sqrt(size.X ^ 2 + size.Z ^ 2)), fitH / math.max(0.1, size.Y))
	model:ScaleTo(model:GetScale() * k)
	local box
	box, size = model:GetBoundingBox()
	local offset = model:GetPivot():ToObjectSpace(box) -- bounding box centre seen from the pivot
	-- one anchored root carries the rest on welds, so turning it each frame moves one part, not every part
	local root = model.PrimaryPart or model:FindFirstChildWhichIsA("BasePart", true)
	if not root then return nil end
	for _, d in ipairs(model:GetDescendants()) do
		if d:IsA("BasePart") and d ~= root then
			d.Anchored = false
			local w = Instance.new("WeldConstraint")
			w.Part0, w.Part1 = root, d
			w.Parent = d
		end
	end
	local rootOff = model:GetPivot():ToObjectSpace(root.CFrame)
	model.Parent = folder
	return { Model = model, Root = root, RootOff = rootOff,
		Base = slot.CFrame * CFrame.new(0, size.Y / 2 + 0.05, 0), Offset = offset:Inverse() }
end

local function exhibitLabel(plaque, item, center)
	local tier = tierOf(item.Rarity)
	local g = surface(plaque, 60, 0)
	if center then
		UIKit.label(g, { Size = UDim2.fromScale(0.9, 0.2), Position = UDim2.fromScale(0.05, 0.08), Max = 30, Body = true, NoStroke = true,
			Text = "THE RAREST TURRET", TextColor3 = GOLD_TEXT })
		RarityText.Apply(UIKit.label(g, { Size = UDim2.fromScale(0.9, 0.34), Position = UDim2.fromScale(0.05, 0.3), Max = 60, Text = item.Name,
			TextColor3 = tier.Color }), tier.Id, { Full = true })
		UIKit.label(g, { Size = UDim2.fromScale(0.9, 0.22), Position = UDim2.fromScale(0.05, 0.68), Max = 36, Body = true, NoStroke = true,
			Text = ("%s  ·  %s"):format(tierName(tier), NumberFormat.Odds(item.Chance)), TextColor3 = CREAM })
	else
		RarityText.Apply(UIKit.label(g, { Size = UDim2.fromScale(0.9, 0.24), Position = UDim2.fromScale(0.05, 0.08), Max = 30, Text = tierName(tier),
			TextColor3 = tier.Color }), tier.Id, { Full = true })
		UIKit.label(g, { Size = UDim2.fromScale(0.9, 0.32), Position = UDim2.fromScale(0.05, 0.35), Max = 44, Body = true, NoStroke = true,
			Text = item.Name, TextColor3 = CREAM })
		UIKit.label(g, { Size = UDim2.fromScale(0.9, 0.22), Position = UDim2.fromScale(0.05, 0.7), Max = 30, Body = true, NoStroke = true,
			Text = NumberFormat.Odds(item.Chance), TextColor3 = GOLD_TEXT })
	end
end

-- the rarity scale over the drape: two rows of five tiers, each a gem with its name and odds beside it
local function rarityScale(panel)
	local g = surface(panel, 50, 0.2)
	UIKit.label(g, { Size = UDim2.fromScale(0.8, 0.2), Position = UDim2.fromScale(0.1, 0.05), Max = 64, Text = "THE RARITY SCALE",
		TextColor3 = GOLD_TEXT })
	for i, t in ipairs(Rarities.List) do
		local col, row = (i - 1) % 5, math.floor((i - 1) / 5)
		local cx, cy = 0.03 + col * 0.19, 0.3 + row * 0.34
		local gem = Instance.new("Frame")
		gem.AnchorPoint = Vector2.new(0.5, 0.5)
		gem.Size = UDim2.fromScale(0.04, 0.04)
		gem.SizeConstraint = Enum.SizeConstraint.RelativeXX
		gem.Position = UDim2.fromScale(cx + 0.03, cy + 0.13)
		gem.Rotation = 45
		gem.BackgroundColor3 = t.Color
		gem.BorderSizePixel = 0
		gem.Parent = g
		local s = Instance.new("UIStroke")
		s.Color, s.Thickness = GOLD_TEXT, 3
		s.Parent = gem
		-- one fixed text size for every tier (scaled text made the long names smaller than the short ones)
		RarityText.Apply(UIKit.label(g, { Size = UDim2.fromScale(0.15, 0.15), Position = UDim2.fromScale(cx + 0.065, cy + 0.02), TextScaled = false, TextSize = 22,
			NoStroke = true, Text = tierName(t), TextColor3 = t.Color:Lerp(Color3.new(1, 1, 1), 0.2), TextXAlignment = Enum.TextXAlignment.Left }), t.Id)
		UIKit.label(g, { Size = UDim2.fromScale(0.15, 0.11), Position = UDim2.fromScale(cx + 0.065, cy + 0.17), TextScaled = false, TextSize = 19,
			Body = true, NoStroke = true, Text = NumberFormat.Odds(t.MinChance or 2), TextColor3 = CREAM, TextXAlignment = Enum.TextXAlignment.Left })
	end
end

local function paintings(folder)
	local LobbyPortals = require(script.Parent.LobbyPortals)
	if not LobbyPortals.DrawArt then return end
	for _, m in ipairs(folder:GetChildren()) do
		local w = Worlds.List[m:GetAttribute("Order") or 0]
		local canvas = m:FindFirstChild("Canvas")
		if w and canvas then
			local g = surface(canvas, LobbyPortals.ArtSize, M.PaintingLight)
			g.Brightness = M.PaintingBrightness
			local ring = LobbyPortals.DrawArt(g, w, Lobby.Portals[w.Id] or {})
			if ring then ring.Visible = false end
			local plaque = m:FindFirstChild("Plaque")
			if plaque then
				local pg = surface(plaque, 60, 0.6)
				UIKit.label(pg, { Size = UDim2.fromScale(0.9, 0.56), Position = UDim2.fromScale(0.05, 0.06), Max = 40, NoStroke = true,
					Text = string.upper(w.Name), TextColor3 = INK })
				UIKit.label(pg, { Size = UDim2.fromScale(0.9, 0.32), Position = UDim2.fromScale(0.05, 0.62), Max = 26, Body = true, NoStroke = true,
					Text = "World " .. (w.Order or 0), TextColor3 = INK })
			end
		end
	end
end

function LobbyMuseum.Setup(ctx)
	local museum = ctx.Lobby:WaitForChild("Museum", 30)
	if not museum then return end
	local origin = museum:GetAttribute("Origin")
	if typeof(origin) ~= "CFrame" then return end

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
	local rainbow = {} -- parts (and their lights) of rainbow tiers, cycled through the hues
	local function addRainbow(part)
		if part then table.insert(rainbow, { Part = part, Light = part:FindFirstChildOfClass("PointLight") }) end
	end
	local hall = museum:WaitForChild("Hall", 20)
	if hall then
		local folder = Instance.new("Folder")
		folder.Name = "Showcase"
		folder.Parent = museum
		local exhibits = hall:WaitForChild("Exhibits", 10)
		local cat = M.ShowcaseCategory or "Turret"
		local center = exhibits and exhibits:WaitForChild("Centerpiece", 10)
		if center then
			local item = rarest(function(i) return i.Category == cat end)
			local slot = center:FindFirstChild("Slot")
			if item and slot then
				local tier = tierOf(item.Rarity)
				local ring = center:FindFirstChild("TierRing")
				if ring then
					ring.Color = tier.Color
					local l = ring:FindFirstChildOfClass("PointLight")
					if l then l.Color = tier.Color end
					if tier.Rainbow then addRainbow(ring) end
				end
				local s = mount(folder, item, slot)
				if s then s.Phase = 0 table.insert(shows, s) end
				local plaque = center:FindFirstChild("Plaque")
				if plaque then exhibitLabel(plaque, item, true) end
			end
		end
		if exhibits then
			for i, t in ipairs(Rarities.List) do
				local v = exhibits:FindFirstChild("Vitrine_" .. t.Id)
				local slot = v and v:FindFirstChild("Slot")
				if v and t.Rainbow then addRainbow(v:FindFirstChild("TierPad")) end
				if slot then
					local item = rarest(function(it) return it.Rarity == t.Id and it.Category == cat end)
						or rarest(function(it) return it.Rarity == t.Id end)
					if item then
						local s = mount(folder, item, slot)
						if s then s.Phase = i * 0.9 table.insert(shows, s) end
						local plaque = v:FindFirstChild("Plaque")
						if plaque then exhibitLabel(plaque, item, false) end
					end
				end
			end
		end
		local pf = hall:FindFirstChild("Paintings")
		if pf then task.spawn(paintings, pf) end
		local feature = hall:FindFirstChild("Feature")
		local panel = feature and feature:FindFirstChild("RarityPanel")
		if panel then rarityScale(panel) end
		local front = hall:FindFirstChild("Front")
		local frieze = front and front:FindFirstChild("Frieze")
		if frieze then
			local g = surface(frieze, 50, 0.4)
			UIKit.label(g, { Size = UDim2.fromScale(0.96, 0.8), Position = UDim2.fromScale(0.02, 0.1), Max = 70, NoStroke = true,
				Text = "HALL  OF  RARITIES", TextColor3 = Color3.fromRGB(150, 112, 46) })
		end
	end

	-- the exhibits turn slowly (only while someone is near enough to see them)
	local t0 = os.clock()
	local here = origin.Position
	local roots, cframes = {}, {}
	for i, s in ipairs(shows) do roots[i] = s.Root end
	-- the exhibits' middle and reach, for the view check
	local mid, reach = here, 12
	if #shows > 0 then
		local sum = Vector3.zero
		for _, s in ipairs(shows) do sum += s.Base.Position end
		mid = sum / #shows
		for _, s in ipairs(shows) do reach = math.max(reach, (s.Base.Position - mid).Magnitude + 12) end
	end
	local frame = 0
	local conn
	conn = RunService.RenderStepped:Connect(function()
		if not ctx.Alive() or not museum.Parent then conn:Disconnect() return end
		local cam = workspace.CurrentCamera
		if not cam or (cam.CFrame.Position - here).Magnitude > (M.AnimateWithin or 160) then return end
		local seen, dist = inView(cam, mid, reach)
		frame += 1
		if not seen or frame % moveEvery(dist) ~= 0 then return end
		local t = os.clock() - t0
		if frame % 3 == 0 then -- the slow hue cycle needs no more than ~20 steps a second (each light change costs)
			for i, r in ipairs(rainbow) do
				local c = Color3.fromHSV((t * 0.12 + i * 0.3) % 1, 0.6, 1)
				r.Part.Color = c
				if r.Light then r.Light.Color = c end
			end
		end
		for i, s in ipairs(shows) do
			cframes[i] = s.Base * CFrame.new(0, math.sin(t * 1.2 + s.Phase) * (M.Bob or 0.25), 0)
				* CFrame.Angles(0, t * M.SpinSpeed + s.Phase, 0) * s.Offset * s.RootOff
		end
		if #roots > 0 then
			workspace:BulkMoveTo(roots, cframes, Enum.BulkMoveMode.FireCFrameChanged)
		end
	end)

	-- a few steps into the hall opens the Index menu; walking back out of the door closes it
	local player = Players.LocalPlayer
	local inside = false
	task.spawn(function()
		local ProgressMenuController = require(script.Parent.ProgressMenuController)
		local z = M.OpenZone
		while ctx.Alive() and museum.Parent do
			task.wait(0.2)
			local char = player.Character
			local root = char and char:FindFirstChild("HumanoidRootPart")
			local now = false
			if root then
				local p = origin:PointToObjectSpace(root.Position)
				local inBox = math.abs(p.X) <= z.HalfWidth + 2 and p.Z <= z.To + 2 and math.abs(p.Y) <= z.Height
				if inside then
					now = inBox and p.Z >= (z.LeaveZ or z.From)
				else
					now = inBox and math.abs(p.X) <= z.HalfWidth and p.Z >= z.From and p.Z <= z.To
				end
			end
			if now and not inside and ProgressMenuController.Open then
				ProgressMenuController.Open("Index")
			elseif inside and not now and ProgressMenuController.Close then
				ProgressMenuController.Close("Index")
			end
			inside = now
		end
	end)
end

return LobbyMuseum
