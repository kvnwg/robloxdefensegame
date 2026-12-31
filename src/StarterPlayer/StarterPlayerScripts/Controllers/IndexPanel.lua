-- IndexPanel: the Item Index (reference pass). A dark window with a blue header (book icon, "Index",
-- collected count, red X) holding a 4-column grid of square tiles: each tile is a live 3D model of the
-- item (Util.ItemModels) in a ViewportFrame that slowly sways and bobs, a rarity-coloured border
-- (UIKit.rarityFrame, animated for Mythic+) and "1 in N" at the bottom-left. Uncollected items are dark
-- silhouettes. Left: mutation tabs (None / Golden / Rainbow / Shadow / Void) showing that mutation's
-- collection (profile Index.ItemMutations[mutId][itemId]). Right: filter buttons (All / Turrets /
-- Structures / Rewards) and a Luck toggle (odds at your current Luck). Hover or tap a tile for a card
-- with name, tier, stats, odds and times rolled. Tunables in Data.UI.Index.
-- Performance: models are built lazily (Data.UI.Index.BuildsPerFrame) only for tiles in the scroll
-- window, and one RenderStepped loop (connected only while open) animates the visible tiles' cameras.
-- API (ProgressMenuController): IndexPanel.Build(gui) -> { Frame, Refresh, Close }.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local UIKit = require(script.Parent.UIKit)
local RarityText = require(script.Parent.RarityText)
local ProfileController = require(script.Parent.ProfileController)
local Shared = ReplicatedStorage:WaitForChild("Shared")
local ItemCatalog = require(Shared.Util.ItemCatalog)
local ItemModels = require(Shared.Util.ItemModels)
local RoomRules = require(Shared.Util.RoomRules)
local ItemStats = require(Shared.Util.ItemStats)
local BarracksMath = require(Shared.Util.BarracksMath)
local NumberFormat = require(Shared.Util.NumberFormat)
local Rarities = require(Shared.Data.Rarities)
local Mutations = require(Shared.Data.Mutations)
local Traits = require(Shared.Data.Traits)
local IndexRewards = require(Shared.Data.IndexRewards)
local CFG = require(Shared.Data.UI).Index
local TAB = require(Shared.Data.UI).Theme.Tab -- idle / active tab look shared with every menu (PanelKit.tabStyle)
local HEADERS = require(Shared.Data.UI).Theme.Headers
local BAG = require(Shared.Data.UI).Bag -- the tier stage colours shared with the bag cards

local player = Players.LocalPlayer
local IndexPanel = {}

local CATEGORIES = {
	{ Id = "Turret", Label = "Turrets", Icon = "Turret", Color = UIKit.Orange },
	{ Id = "Structure", Label = "Structures", Icon = "Structure", Color = UIKit.Green },
}
local SHOWN = { Turret = true, Structure = true }

local FILTERS = {
	{ Id = "Turret", Icon = "Turret", Color = UIKit.Orange, Tip = "Turrets" },
	{ Id = "Structure", Icon = "Structure", Color = UIKit.Green, Tip = "Structures" },
	{ Id = "Rewards", Icon = "Trophy", Color = UIKit.Yellow, Tip = "Index rewards: complete sections for permanent Luck" },
}

-- None first, then mutations from most common to rarest
local TABS = { { Id = nil, Label = "None", Color = CFG.NoneTabColor } }
do
	local list = table.clone(Mutations.List)
	table.sort(list, function(a, b) return a.Chance < b.Chance end)
	for _, m in ipairs(list) do
		table.insert(TABS, { Id = m.Id, Label = m.Name, Color = m.Color, Mutation = m })
	end
end

local function itemsOf(category)
	local list = {}
	for _, it in ipairs(ItemCatalog.All) do
		if it.Category == category then
			table.insert(list, it)
		end
	end
	table.sort(list, function(a, b)
		if a.Chance ~= b.Chance then return a.Chance < b.Chance end
		return a.Name < b.Name
	end)
	return list
end

local function indexData()
	local p = ProfileController.Get()
	return p.Index or {}
end

local function countFor(idx, itemId, mutId)
	if mutId then
		local bucket = idx.ItemMutations and idx.ItemMutations[mutId]
		return (bucket and bucket[itemId]) or 0
	end
	return (idx.Items and idx.Items[itemId]) or 0
end

-- found/total for one IndexRewards entry (same rules as ProgressionService).
local function rewardProgress(r, idx)
	local found, total = 0, 0
	local function count(list, seen)
		for _, e in ipairs(list) do
			total += 1
			if seen and (seen[e.Id] or 0) > 0 then found += 1 end
		end
	end
	if r.Kind == "Category" then
		local pool = {}
		for _, it in ipairs(itemsOf(r.Category)) do
			if it.World == nil then table.insert(pool, it) end
		end
		count(pool, idx.Items)
	elseif r.Kind == "Mutations" then
		count(Mutations.List, idx.Mutations)
	elseif r.Kind == "Traits" then
		count(Traits.List, idx.Traits)
	elseif r.Kind == "WorldExclusives" then
		local list = {}
		for _, it in ipairs(ItemCatalog.All) do
			if it.World == r.World and SHOWN[it.Category] then table.insert(list, it) end
		end
		count(list, idx.Items)
	end
	return found, total
end

local function rewardShown(r)
	if r.Kind == "Category" then
		return SHOWN[r.Category] == true and #itemsOf(r.Category) > 0
	end
	return true
end

-- AABB of the visible parts of a model (the invisible Hitbox would make small models look tiny).
local function visualBounds(model)
	local minV, maxV
	for _, p in ipairs(model:GetDescendants()) do
		if p:IsA("BasePart") and p.Transparency < 0.95 then
			local cf, s = p.CFrame, p.Size * 0.5
			local rx, ry, rz = cf.RightVector, cf.UpVector, cf.LookVector
			local ext = Vector3.new(
				math.abs(rx.X) * s.X + math.abs(ry.X) * s.Y + math.abs(rz.X) * s.Z,
				math.abs(rx.Y) * s.X + math.abs(ry.Y) * s.Y + math.abs(rz.Y) * s.Z,
				math.abs(rx.Z) * s.X + math.abs(ry.Z) * s.Y + math.abs(rz.Z) * s.Z
			)
			local lo, hi = cf.Position - ext, cf.Position + ext
			minV = minV and minV:Min(lo) or lo
			maxV = maxV and maxV:Max(hi) or hi
		end
	end
	if not minV then
		local cf, size = model:GetBoundingBox()
		return cf.Position, size
	end
	return (minV + maxV) * 0.5, maxV - minV
end

local STRIP = { "ParticleEmitter", "Light", "Beam", "Trail", "Sound", "BaseScript", "Fire", "Smoke", "Sparkles" }

function IndexPanel.Build(gui)
	local PW, PH, HH = CFG.PanelWidth, CFG.PanelHeight, CFG.HeaderHeight
	local PAD, GAP, COLS, BORDER = CFG.Padding, CFG.TileGap, CFG.Columns, CFG.TileBorder

	local state = {
		Tab = TABS[1],
		Filter = "Turret", -- no "All" filter (user request 2026-12-13)
		LuckOdds = false,
		Selected = nil,
		Pinned = false,
		Stacked = false,
	}

	---------------------------------------------------------------- frame
	local root = UIKit.new("Frame", {
		Name = "IndexPanel", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), Visible = false, ZIndex = 2,
	}, gui)
	local layout = UIKit.new("Frame", {
		Name = "Layout", BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(PW, PH), ZIndex = 2,
	}, root)
	local fitScale = UIKit.new("UIScale", { Name = "FitScale" }, layout)
	local body = UIKit.new("Frame", { Name = "Body", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), ZIndex = 2 }, layout)

	local panel = UIKit.new("Frame", {
		Name = "Panel", BackgroundColor3 = CFG.PanelColor, Size = UDim2.fromOffset(PW, PH), Active = true, ZIndex = 2,
	}, body)
	local TW = require(game:GetService("ReplicatedStorage").Shared.Data.UI).Theme.Window
	UIKit.corner(panel, TW.Radius)
	UIKit.stroke(panel, TW.OutlineThickness, TW.Outline)
	UIKit.shadow(panel, TW.ShadowOffset, TW.Radius + 2)

	-- blue header bar (UI theme: PanelKit.header), progress count on the right before the X
	local header, _, closeBtn = require(script.Parent.PanelKit).header(panel, { Title = "INDEX", Icon = "Index", Color = "Index", Height = HH, ZIndex = 3 })
	-- (a fixed width since the title bar carries the Index | Stats | Quests tabs on its left: ProgressMenuController)
	local progressLabel = UIKit.label(header, {
		Name = "Progress", Text = "", AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -(HH + 8), 0, 14),
		Size = UDim2.new(0, CFG.ProgressWidth or 92, 1, -28), TextXAlignment = Enum.TextXAlignment.Right,
		TextColor3 = Color3.new(1, 1, 1), Max = 18, ZIndex = 7,
	})
	do
		local st = progressLabel:FindFirstChild("TextStroke")
		if st then st.Color = header:GetAttribute("ThemeColor"):Lerp(Color3.new(0, 0, 0), 0.58); st.Thickness = 2 end
	end

	-- scrolling grid
	local scroll = UIKit.new("ScrollingFrame", {
		Name = "Grid", BackgroundTransparency = 1, BorderSizePixel = 0,
		Position = UDim2.fromOffset(PAD, HH + 6), Size = UDim2.fromOffset(PW - PAD * 2, PH - HH - 6 - PAD),
		ScrollBarThickness = 4, ScrollBarImageColor3 = UIKit.T.Color.Line,
		ScrollingDirection = Enum.ScrollingDirection.Y, CanvasSize = UDim2.new(), ZIndex = 3,
		ElasticBehavior = Enum.ElasticBehavior.WhenScrollable,
	}, panel)
	local usable = (PW - PAD * 2) - 6 - 4 - BORDER * 2
	local T = math.floor((usable - (COLS - 1) * GAP) / COLS)

	---------------------------------------------------------------- tooltip card
	local tip = UIKit.new("Frame", {
		Name = "Tooltip", BackgroundColor3 = Color3.fromRGB(28, 28, 33), Size = UDim2.fromOffset(CFG.TooltipWidth, 0),
		AutomaticSize = Enum.AutomaticSize.Y, Visible = false, ZIndex = 20, Active = false,
	}, body)
	UIKit.corner(tip, 10)
	local tipStroke = UIKit.stroke(tip, 3, UIKit.Blue)
	local tipScale = UIKit.new("UIScale", {}, tip)
	UIKit.new("UIPadding", {
		PaddingLeft = UDim.new(0, 12), PaddingRight = UDim.new(0, 12), PaddingTop = UDim.new(0, 8), PaddingBottom = UDim.new(0, 10),
	}, tip)
	UIKit.new("UIListLayout", { Padding = UDim.new(0, 2), SortOrder = Enum.SortOrder.LayoutOrder }, tip)
	local function tipLine(order, h, max, color, body_)
		return UIKit.label(tip, {
			LayoutOrder = order, Size = UDim2.new(1, 0, 0, h), Max = max, TextColor3 = color or UIKit.White,
			TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 21, Body = body_,
		})
	end
	local tipName = tipLine(1, 28, 26)
	local tipTier = tipLine(2, 22, 20)
	local tipMut = tipLine(3, 18, 16)
	local divider = UIKit.new("Frame", {
		LayoutOrder = 4, BackgroundColor3 = Color3.fromRGB(70, 74, 100), BorderSizePixel = 0,
		Size = UDim2.new(1, 0, 0, 2), ZIndex = 21,
	}, tip)
	local tipStats = {}
	for i = 1, 4 do
		local l = tipLine(4 + i, 18, 16, UIKit.Muted, true)
		-- one size for every line (fillTip fits them): each scaled to fit its own row, a long line read smaller than
		-- the short ones round it (Studio check 2026-12-17, a bell's and a pad's lines)
		l.TextScaled = false
		l.TextSize = CFG.TooltipStatSize or 14
		l.AutomaticSize = Enum.AutomaticSize.Y
		tipStats[i] = l
	end
	local divider2 = divider:Clone()
	divider2.LayoutOrder = 9
	divider2.Parent = tip
	local tipOdds = tipLine(10, 24, 22)
	local tipRolled = tipLine(11, 18, 15, UIKit.Muted, true)

	---------------------------------------------------------------- tiles
	local tilesByCat = {}
	local allTiles = {}
	local headers = {}
	local visible = {}

	local function currentLuck()
		return math.max(1, tonumber(player:GetAttribute("Luck")) or 1)
	end

	local function oddsFor(item)
		local n = item.Chance
		local m = state.Tab.Mutation
		if m then n *= m.Chance end
		if state.LuckOdds then n = math.max(1, n / currentLuck()) end
		return n
	end

	local function sectionHeader(cat)
		local h = UIKit.new("Frame", {
			Name = "Header_" .. cat.Id, BackgroundTransparency = 1, Size = UDim2.fromOffset(usable + BORDER * 2, CFG.SectionHeaderHeight), ZIndex = 4,
		}, scroll)
		UIKit.icon(h, cat.Icon, { Size = UDim2.fromOffset(CFG.SectionHeaderHeight - 4, CFG.SectionHeaderHeight - 4), Position = UDim2.fromOffset(0, 1), ZIndex = 5 })
		local l = UIKit.label(h, {
			Name = "Text", Text = cat.Label, Position = UDim2.fromOffset(CFG.SectionHeaderHeight + 2, 2),
			Size = UDim2.new(1, -(CFG.SectionHeaderHeight + 2), 1, -4), TextXAlignment = Enum.TextXAlignment.Left,
			TextColor3 = cat.Color, Max = 20, ZIndex = 5,
		})
		headers[cat.Id] = { Frame = h, Label = l }
	end

	local select -- forward

	local function makeTile(item)
		local btn = UIKit.new("TextButton", {
			Name = item.Id, Text = "", AutoButtonColor = false, BackgroundColor3 = Color3.new(1, 1, 1), BorderSizePixel = 0,
			Size = UDim2.fromOffset(T, T), ZIndex = 4, Selectable = true,
		}, scroll)
		UIKit.corner(btn, 10)
		local fill = UIKit.new("UIGradient", { Name = "Fill", Rotation = 90 }, btn)
		local st = UIKit.stroke(btn, BORDER, UIKit.Stroke)
		UIKit.rarityFrame(btn, item.Rarity, { Stroke = st, Thickness = BORDER })
		local sc = UIKit.new("UIScale", {}, btn)
		UIKit.growFx(btn, sc)
		local vp = UIKit.new("ViewportFrame", {
			Name = "View", BackgroundTransparency = 1, Position = UDim2.fromOffset(3, 3), Size = UDim2.new(1, -6, 1, -6),
			Ambient = CFG.Ambient, LightColor = Color3.new(1, 1, 1), LightDirection = CFG.LightDirection, ZIndex = 5,
			Visible = false,
		}, btn)
		local cam = Instance.new("Camera")
		cam.FieldOfView = CFG.Fov
		cam.Parent = vp
		vp.CurrentCamera = cam
		local breathe = UIKit.new("UIScale", { Name = "Breathe" }, vp)
		UIKit.centerPivot(vp)
		local q = UIKit.label(btn, {
			Name = "Unknown", Text = "?", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.42),
			Size = UDim2.fromScale(0.4, 0.4), TextColor3 = Color3.fromRGB(85, 88, 115), Max = 44, ZIndex = 6, Visible = false,
		})
		local odds = UIKit.label(btn, {
			Name = "Odds", Text = "", Position = UDim2.new(0, 6, 1, -22), Size = UDim2.new(1, -10, 0, 18),
			TextXAlignment = Enum.TextXAlignment.Left, Max = 16, ZIndex = 7,
		})
		-- the item's tier is always shown (user request 2026-12-14: "wherever an item is, always have its rarity shown")
		local tr = UIKit.rarity(item.Rarity)
		local tierTag = UIKit.label(btn, {
			Name = "Tier", Text = string.upper((tr and (tr.Name or tr.Id)) or tostring(item.Rarity)), Position = UDim2.new(0, 6, 0, 4),
			Size = UDim2.new(1, -10, 0, 14), TextXAlignment = Enum.TextXAlignment.Left, Max = 12, ZIndex = 7,
		})
		RarityText.Apply(tierTag, item.Rarity)
		local tile = {
			Item = item, Button = btn, Viewport = vp, Camera = cam, Breathe = breathe, Scale = sc, Odds = odds, Unknown = q, Fill = fill,
			Phase = math.random() * math.pi * 2, Count = 0, NeedsModel = true,
		}
		btn.MouseEnter:Connect(function()
			if UserInputService.TouchEnabled and not UserInputService.MouseEnabled then return end
			if not state.Pinned then select(tile, false) end
		end)
		btn.MouseLeave:Connect(function()
			if not state.Pinned and state.Selected == tile then select(nil) end
		end)
		btn.SelectionGained:Connect(function() select(tile, false) end)
		btn.Activated:Connect(function()
			if state.Selected == tile and state.Pinned then
				select(nil)
			else
				select(tile, true)
			end
		end)
		table.insert(allTiles, tile)
		return tile
	end

	for _, cat in ipairs(CATEGORIES) do
		sectionHeader(cat)
		tilesByCat[cat.Id] = {}
		for _, item in ipairs(itemsOf(cat.Id)) do
			table.insert(tilesByCat[cat.Id], makeTile(item))
		end
	end

	-- rewards list (Rewards filter)
	local rewardsFrame = UIKit.new("Frame", {
		Name = "Rewards", BackgroundTransparency = 1, Size = UDim2.fromOffset(usable + BORDER * 2, 0), Visible = false, ZIndex = 4,
		AutomaticSize = Enum.AutomaticSize.Y, Position = UDim2.fromOffset(0, 4),
	}, scroll)
	UIKit.new("UIListLayout", { Padding = UDim.new(0, 8), SortOrder = Enum.SortOrder.LayoutOrder }, rewardsFrame)

	---------------------------------------------------------------- models + animation
	local function clearModel(tile)
		if tile.Model then
			tile.Model:Destroy()
			tile.Model = nil
		end
		tile.ModelKey = nil
		tile.NeedsModel = true
	end

	local function buildModel(tile)
		tile.NeedsModel = false
		local mutId = state.Tab.Id
		local ok, model = pcall(ItemModels.Build, tile.Item, mutId)
		if not ok or typeof(model) ~= "Instance" then
			if not ok then warn("[IndexPanel] model build failed for " .. tile.Item.Id .. ": " .. tostring(model)) end
			return
		end
		for _, d in ipairs(model:GetDescendants()) do
			for _, cls in ipairs(STRIP) do
				if d:IsA(cls) then
					d:Destroy()
					break
				end
			end
		end
		local center, size = visualBounds(model)
		local radius = math.max(size.Magnitude * 0.5, 0.5)
		tile.Center = center - Vector3.new(0, radius * 0.08, 0)
		tile.Radius = radius
		tile.Dist = radius / math.sin(math.rad(CFG.Fov * 0.5)) * CFG.FitPadding
		tile.ModelKey = mutId or "None"
		model.Parent = tile.Viewport
		tile.Model = model
		-- the camera stays at rest: Roblox draws about one ViewportFrame a frame, in turn, so cameras moved every
		-- frame only update once a round (choppy with a screen of tiles); the tile moves in 2D instead (animate)
		local yaw, p = math.rad(CFG.BaseYaw), math.rad(CFG.Pitch)
		local offset = Vector3.new(math.sin(yaw) * math.cos(p), math.sin(p), -math.cos(yaw) * math.cos(p)) * tile.Dist
		tile.Camera.CFrame = CFrame.lookAt(tile.Center + offset, tile.Center)
	end

	local clock = 0
	local function animate(tile) -- a 2D sway, bob and breathe of the tile's view
		local ph, vp = tile.Phase, tile.Viewport
		vp.Rotation = CFG.SwayDegrees * (CFG.TiltPerSway or 0.3) * math.sin(clock * CFG.SwaySpeed + ph)
		local bob = math.sin(clock * CFG.BobSpeed + ph * 1.7) * CFG.BobFraction * 2 * vp.AbsoluteSize.Y
		vp.Position = UDim2.fromOffset(3, 3 + bob)
		tile.Breathe.Scale = 1 + CFG.BreatheFraction * math.sin(clock * CFG.BreatheSpeed + ph * 0.6)
	end

	local function updateVisible()
		local top = scroll.AbsolutePosition.Y
		local bottom = top + scroll.AbsoluteSize.Y
		for _, tile in ipairs(allTiles) do
			local btn = tile.Button
			local inView = false
			if btn.Visible and root.Visible and scroll.Visible then -- the grid hides on the Stats and Quests tabs
				local y, h = btn.AbsolutePosition.Y, btn.AbsoluteSize.Y
				inView = y + h >= top - h * 0.5 and y <= bottom + h * 0.5
			end
			tile.Viewport.Visible = inView
			visible[tile] = inView or nil
		end
	end

	local recheck = 0
	local function step(dt)
		clock += dt
		recheck += dt
		if recheck > 0.3 then
			recheck = 0
			updateVisible()
		end
		local builds = 0
		for tile in pairs(visible) do
			if tile.NeedsModel and builds < CFG.BuildsPerFrame then
				builds += 1
				buildModel(tile)
			end
			if tile.Model then animate(tile) end
		end
	end

	---------------------------------------------------------------- state -> UI
	local function refreshTile(tile, idx)
		local item = tile.Item
		local n = countFor(idx, item.Id, state.Tab.Id)
		tile.Count = n
		local have = n > 0
		tile.Viewport.ImageColor3 = have and Color3.new(1, 1, 1) or CFG.SilhouetteColor
		tile.Unknown.Visible = not have
		local m = state.Tab.Mutation
		-- a stage in the tier colour (tinted toward the mutation on its tab), darker while not rolled yet
		local TS = CFG.TileStage or {}
		local dark = (have and TS.Have) or TS.Missing or { 0.38, 0.8 }
		local tint = (BAG.StageTint or {})[item.Rarity] or UIKit.tierColor(item.Rarity)
		local black = Color3.new(0, 0, 0)
		if tint == "Rainbow" then
			local rv = TS.RainbowValue or { 0.62, 0.4 }
			tile.Fill.Color = UIKit.rainbowSequence(0.02, 0.85, 0.75, have and rv[1] or rv[2])
		else
			if m then tint = tint:Lerp(m.Color, CFG.MutationTint) end
			tile.Fill.Color = ColorSequence.new(tint:Lerp(black, dark[1]), tint:Lerp(black, dark[2]))
		end
		tile.Odds.Text = NumberFormat.Odds(oddsFor(item))
		tile.Odds.TextColor3 = have and UIKit.T.Color.Text or UIKit.T.Color.TextFaint
		-- uncollected: the rarity border is only a faint hint, so collected items stand out
		local st = tile.Button:FindFirstChildOfClass("UIStroke")
		if st then st.Transparency = have and 0 or 0.72 end
	end

	local function rewardRow(r, idx, order)
		local found, total = rewardProgress(r, idx)
		local claimed = idx.ClaimedRewards and idx.ClaimedRewards[r.Id]
		local complete = found >= total and total > 0
		-- a claimed section stays claimed when new items join it (the server keeps the reward): its bar stays full
		if claimed then found = total end
		local row = UIKit.new("Frame", {
			Name = r.Id, BackgroundColor3 = CFG.TileColor, Size = UDim2.new(1, 0, 0, 62), LayoutOrder = order, ZIndex = 4,
		}, rewardsFrame)
		UIKit.corner(row, 10)
		UIKit.stroke(row, 3, claimed and UIKit.Green or (complete and UIKit.Yellow or Color3.fromRGB(60, 64, 90)))
		UIKit.label(row, {
			Text = r.Name, Position = UDim2.fromOffset(12, 6), Size = UDim2.new(1, -150, 0, 24),
			TextXAlignment = Enum.TextXAlignment.Left, Max = 20, ZIndex = 5,
		})
		local back = UIKit.new("Frame", {
			BackgroundColor3 = Color3.fromRGB(20, 20, 23), Position = UDim2.fromOffset(12, 36), Size = UDim2.new(1, -150, 0, 16), ZIndex = 5,
		}, row)
		UIKit.corner(back, 8)
		local frac = total > 0 and found / total or 0
		local fill = UIKit.new("Frame", {
			BackgroundColor3 = claimed and UIKit.Green or UIKit.Blue, Size = UDim2.fromScale(math.max(frac, 0.02), 1), ZIndex = 6,
		}, back)
		UIKit.corner(fill, 8)
		UIKit.label(back, {
			Text = string.format("%d / %d", found, total), Size = UDim2.fromScale(1, 1), Max = 13, ZIndex = 7,
		})
		local pill = UIKit.new("Frame", {
			AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -10, 0.5, 0), Size = UDim2.fromOffset(118, 40),
			BackgroundColor3 = claimed and UIKit.Green or (complete and UIKit.Yellow or UIKit.Grey), ZIndex = 5,
		}, row)
		UIKit.corner(pill, 10)
		UIKit.gradient(pill)
		UIKit.stroke(pill, 2, UIKit.Stroke)
		UIKit.label(pill, {
			Text = claimed and "CLAIMED" or string.format("+%d%% Luck", math.floor((r.LuckBonus or 0) * 100 + 0.5)),
			Position = UDim2.fromOffset(6, 4), Size = UDim2.new(1, -12, 1, -8), Max = 18, ZIndex = 6,
		})
	end

	local function renderRewards(idx)
		for _, c in ipairs(rewardsFrame:GetChildren()) do
			if c:IsA("GuiObject") then c:Destroy() end
		end
		local order = 0
		for _, r in ipairs(IndexRewards) do
			if rewardShown(r) then
				order += 1
				rewardRow(r, idx, order)
			end
		end
	end

	local function updateProgress()
		local p = ProfileController.Get()
		if state.Filter == "Rewards" then
			progressLabel.Text = string.format("Luck x%.2f", p.IndexLuckMult or 1)
			return
		end
		local found, total = 0, 0
		for _, cat in ipairs(CATEGORIES) do
			local nCat, hCat = 0, 0
			for _, tile in ipairs(tilesByCat[cat.Id]) do
				nCat += 1
				if tile.Count > 0 then hCat += 1 end
			end
			headers[cat.Id].Label.Text = string.format("%s  %d / %d", cat.Label, hCat, nCat)
			if state.Filter == "All" or state.Filter == cat.Id then
				found += hCat
				total += nCat
			end
		end
		progressLabel.Text = string.format("%d / %d", found, total)
	end

	local function refreshStates()
		local idx = indexData()
		for _, tile in ipairs(allTiles) do
			refreshTile(tile, idx)
		end
		if state.Filter == "Rewards" then renderRewards(idx) end
		updateProgress()
	end

	local function layoutGrid()
		local rewards = state.Filter == "Rewards"
		rewardsFrame.Visible = rewards
		local y = BORDER + 2
		for _, cat in ipairs(CATEGORIES) do
			local show = not rewards and (state.Filter == "All" or state.Filter == cat.Id)
			local hdr = headers[cat.Id].Frame
			hdr.Visible = show
			local list = tilesByCat[cat.Id]
			for _, tile in ipairs(list) do
				tile.Button.Visible = show
			end
			if show then
				hdr.Position = UDim2.fromOffset(BORDER, y)
				y += CFG.SectionHeaderHeight + BORDER
				for i, tile in ipairs(list) do
					local col = (i - 1) % COLS
					local row = (i - 1) // COLS
					tile.Button.Position = UDim2.fromOffset(BORDER + col * (T + GAP), y + row * (T + GAP))
				end
				y += math.ceil(#list / COLS) * (T + GAP) + BORDER + 4
			end
		end
		if rewards then
			scroll.AutomaticCanvasSize = Enum.AutomaticSize.Y
			scroll.CanvasSize = UDim2.new()
		else
			scroll.AutomaticCanvasSize = Enum.AutomaticSize.None
			scroll.CanvasSize = UDim2.fromOffset(0, y)
		end
		scroll.CanvasPosition = Vector2.zero
		task.defer(updateVisible)
	end

	---------------------------------------------------------------- selection + tooltip
	local selTween
	local function placeTip(tile)
		local s = body.AbsoluteSize.X / math.max(layout.Size.X.Offset, 1)
		if s <= 0 then s = 1 end
		local rel = (tile.Button.AbsolutePosition - body.AbsolutePosition) / s
		local size = tile.Button.AbsoluteSize / s
		local w = CFG.TooltipWidth
		local lw, lh = layout.Size.X.Offset, layout.Size.Y.Offset
		local x = rel.X + size.X + 8
		local dir = 1
		if x + w > lw + 40 then
			x = rel.X - w - 8
			dir = -1
		end
		local h = math.max(tip.AbsoluteSize.Y / s, 200)
		local y = math.clamp(rel.Y - 6, 0, math.max(lh - h, 0))
		tip.Position = UDim2.fromOffset(x + CFG.TooltipSlide * dir, y)
		TweenService:Create(tip, TweenInfo.new(CFG.TooltipSeconds, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
			Position = UDim2.fromOffset(x, y),
		}):Play()
	end

	local function fillTip(tile)
		local item = tile.Item
		local have = tile.Count > 0
		local r = Rarities.ById[item.Rarity]
		local color = UIKit.tierColor(item.Rarity)
		tipStroke.Color = color
		tipName.Text = have and item.Name or "???"
		tipTier.Text = item.Rarity
		tipTier.TextColor3 = color
		RarityText.Apply(tipTier, item.Rarity, { Full = true })
		if have then RarityText.Apply(tipName, item.Rarity) else RarityText.Apply(tipName, nil) end
		local m = state.Tab.Mutation
		tipMut.Visible = m ~= nil
		if m then
			tipMut.Text = string.upper(m.Name) .. " x" .. tostring(m.Multiplier)
			tipMut.TextColor3 = m.Color:Lerp(UIKit.White, 0.25)
		end
		local lines = {}
		if have then
			local st = ItemStats.Compute(item, state.Tab.Id)
			if item.Category == "Turret" then
				if item.RoleLabel then table.insert(lines, item.RoleLabel .. ": " .. (item.RoleBlurb or "")) end
				if item.Act then -- a new turret has one number (Data.TurretActRules)
					table.insert(lines, "DPS  " .. NumberFormat.Short(st.Damage * st.FireRate))
				else
					if st.Damage then table.insert(lines, "Damage  " .. NumberFormat.Short(st.Damage)) end
					if st.FireRate then table.insert(lines, string.format("Fire rate  %.1f/s", st.FireRate)) end
				end
				if st.Range then table.insert(lines, "Range  " .. NumberFormat.Short(st.Range)) end
				if (st.Splash or 0) > 0 then table.insert(lines, "Splash  " .. NumberFormat.Short(st.Splash)) end
				if item.Chains then table.insert(lines, "Chains  " .. item.Chains) end
				if item.Hit == "Pierce" then table.insert(lines, "Pierces its whole line")
				elseif item.Hit == "Aura" then table.insert(lines, "Hits every enemy in range")
				elseif (item.Spill or 0) > 0 then table.insert(lines, "Kills ricochet to " .. item.Spill .. " more") end
				if item.Slow then table.insert(lines, "Slow  " .. math.floor((1 - item.Slow.Factor) * 100 + 0.5) .. "%") end
			elseif RoomRules.Label(item) then -- a special room of the castle (Data.CastleRooms)
				local label, role = RoomRules.Label(item)
				local many, what = RoomRules.Stat(item)
				table.insert(lines, label)
				table.insert(lines, role)
				table.insert(lines, what:sub(1, 1) .. what:sub(2):lower() .. "  " .. many)
			elseif item.Kind == "Barracks" and item.Barracks then
				-- barracks (Data.Barracks): the building's health and the squad it keeps
				local sq = BarracksMath.Squad(item, state.Tab.Id)
				local many = { Militia = "militia", Footman = "footmen", Knight = "knights", Paladin = "paladins", Champion = "champions" }
				if st.Health then table.insert(lines, "Health  " .. NumberFormat.Short(st.Health)) end
				table.insert(lines, "Trains " .. sq.Count .. " " .. (many[sq.Look] or "soldiers"))
				table.insert(lines, "Squad  " .. NumberFormat.Short(sq.SquadDps) .. " damage/s")
				table.insert(lines, "A fallen one returns in " .. NumberFormat.Short(sq.Train) .. "s")
			elseif item.Kind == "Spikes" then
				-- spiked ring (GameConfig.Spikes): the line is split in two so it stays readable in the narrow card
				if st.Health then table.insert(lines, "Health  " .. NumberFormat.Short(st.Health)) end
				table.insert(lines, "Hurts every monster touching it:")
				table.insert(lines, NumberFormat.Short(st.Damage or 0) .. " damage/s (up to " .. tostring(item.SpikeTargets or 1) .. " at once)")
				if (st.AttractRadius or 0) > 0 then table.insert(lines, "Attract  " .. NumberFormat.Short(st.AttractRadius)) end
			elseif item.Kind == "Bell" and item.Bell then -- war bell (Data.Gadgets)
				if st.Health then table.insert(lines, "Health  " .. NumberFormat.Short(st.Health)) end
				table.insert(lines, "Monsters in " .. NumberFormat.Short(st.LureRadius or 0) .. " studs turn on it")
				table.insert(lines, "Rings every " .. tostring(item.Bell.Every) .. "s"
					.. ((item.Bell.Stop or 0) > 0 and (", stops them " .. tostring(item.Bell.Stop) .. "s") or ""))
				if (st.Regen or 0) > 0 then table.insert(lines, "Regen  " .. NumberFormat.Short(st.Regen) .. "/s") end
			elseif item.Kind == "LaunchPad" and item.Pad then -- launch pad (Data.Gadgets)
				table.insert(lines, "Throws you onto roofs " .. tostring(item.Pad.Range) .. " studs out")
				table.insert(lines, "Throws monsters back " .. tostring(item.Pad.Fling) .. " studs")
				table.insert(lines, NumberFormat.Short(st.Damage or 0) .. " damage when they land")
				if st.Health then table.insert(lines, "Health  " .. NumberFormat.Short(st.Health)) end
			elseif item.TrapUnit then
				-- axe arch, lightning fence, flame brazier (Util.TrapRules): health, then what it does in three lines
				if st.Health then table.insert(lines, "Health  " .. NumberFormat.Short(st.Health)) end
				for _, l in ipairs(require(game:GetService("ReplicatedStorage").Shared.Util.TrapRules).Lines(item, st)) do
					table.insert(lines, l)
				end
			else
				if st.Health then table.insert(lines, "Health  " .. NumberFormat.Short(st.Health)) end
				if st.Damage then table.insert(lines, "Damage  " .. NumberFormat.Short(st.Damage)) end
				if (st.Regen or 0) > 0 then table.insert(lines, "Regen  " .. NumberFormat.Short(st.Regen) .. "/s") end
				if (st.AttractRadius or 0) > 0 then table.insert(lines, "Attract  " .. NumberFormat.Short(st.AttractRadius)) end
			end
		else
			table.insert(lines, "Not collected yet")
		end
		-- every stat line one size: the largest at which each fits, a stat line on one row, a sentence (a turret's role
		-- blurb, far wider than a row) on two; never under TooltipStatMin, where a line wraps instead
		local base, room = CFG.TooltipStatSize or 14, CFG.TooltipWidth - 24
		local size = base
		for i = 1, 4 do
			local l = tipStats[i]
			l.Visible = lines[i] ~= nil
			l.Text = lines[i] or ""
			l.TextWrapped = false
			l.TextSize = base
			local w = l.Visible and l.TextBounds.X or 0
			if w > room then
				local rows = w > room * 1.3 and 1.85 or 1 -- (1.85: two rows, less what word breaks waste)
				size = math.min(size, math.floor(base * room * rows / w))
			end
		end
		size = math.max(CFG.TooltipStatMin or 11, size)
		for i = 1, 4 do
			tipStats[i].TextSize = size
			tipStats[i].TextWrapped = true
		end
		tipOdds.Text = NumberFormat.Odds(oddsFor(item))
		tipOdds.TextColor3 = color:Lerp(UIKit.White, 0.35)
		tipRolled.Text = have and ("Rolled  " .. NumberFormat.Commas(tile.Count) .. "x") or (r and ("Tier " .. r.Order .. " of 10") or "")
	end

	function select(tile, pin)
		local prev = state.Selected
		if prev and prev ~= tile then
			prev.Button.ZIndex = 4
			TweenService:Create(prev.Scale, TweenInfo.new(0.12), { Scale = 1 }):Play()
		end
		state.Selected = tile
		state.Pinned = tile ~= nil and pin == true
		if not tile then
			tip.Visible = false
			return
		end
		tile.Button.ZIndex = 8
		if selTween then selTween:Cancel() end
		selTween = TweenService:Create(tile.Scale, TweenInfo.new(0.16, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = CFG.SelectedScale })
		selTween:Play()
		fillTip(tile)
		tip.Visible = true
		tipScale.Scale = 0.94
		TweenService:Create(tipScale, TweenInfo.new(CFG.TooltipSeconds, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
		task.defer(placeTip, tile)
	end

	scroll:GetPropertyChangedSignal("CanvasPosition"):Connect(function()
		updateVisible()
		if state.Selected then select(nil) end
	end)

	---------------------------------------------------------------- side columns
	local tabButtons = {}
	local filterButtons = {}

	-- HUD restyle round 2: the tabs look like every other menu's (idle mid-grey, the active one bright in its
	-- mutation's colour, with gloss and a near-black outline); the colour bar shows on idle tabs only
	local function styleTabs()
		for _, e in ipairs(tabButtons) do
			local on = e.Tab == state.Tab
			local active = (CFG.TabActive and CFG.TabActive[e.Tab.Id or "None"]) or e.Tab.Color
			e.Button.BackgroundColor3 = on and active or TAB.Idle
			e.Button.TextColor3 = on and Color3.new(1, 1, 1) or TAB.IdleText
			if e.Stroke then
				e.Stroke.Color = UIKit.T.Color.Ink
				e.Stroke.Thickness = 2.5
			end
			if e.Bar then e.Bar.Visible = false end
			if e.Swatch then e.Swatch.Visible = not on end
			e.Scale.Scale = 1
		end
	end

	local function styleFilters()
		for _, e in ipairs(filterButtons) do
			local on = (e.Id == "Luck") and state.LuckOdds or (e.Id == state.Filter)
			local active = (e.Id == "Turret" and HEADERS.Turrets) or (e.Id == "Structure" and HEADERS.Structures) or e.Color
			e.Button.BackgroundColor3 = on and active or TAB.Idle
			if e.Stroke then
				e.Stroke.Color = UIKit.T.Color.Ink
				e.Stroke.Thickness = 2.5
			end
			for _, d in ipairs(e.Button:GetDescendants()) do
				if d:IsA("ImageLabel") then d.ImageTransparency = on and 0 or 0.25 end
				if d:IsA("TextLabel") then d.TextColor3 = on and Color3.new(1, 1, 1) or TAB.IdleText end
			end
		end
	end

	local function setTab(tab)
		if state.Tab == tab then return end
		state.Tab = tab
		select(nil)
		for _, tile in ipairs(allTiles) do
			if tile.ModelKey ~= (tab.Id or "None") then clearModel(tile) end
		end
		styleTabs()
		refreshStates()
	end

	local function setFilter(id)
		if id == "Luck" then
			state.LuckOdds = not state.LuckOdds
			styleFilters()
			refreshStates()
			return
		end
		if state.Filter == id then return end
		state.Filter = id
		select(nil)
		styleFilters()
		layoutGrid()
		refreshStates()
	end

	for i, tab in ipairs(TABS) do
		local b = UIKit.button(body, {
			Name = "Tab_" .. tab.Label, Text = tab.Label, BackgroundColor3 = UIKit.T.Color.Panel, Max = 16, ZIndex = 3,
			Size = UDim2.fromOffset(CFG.TabWidth, CFG.TabHeight), LayoutOrder = i,
			TextColor3 = UIKit.T.Color.TextDim,
		})
		local shade = b:FindFirstChild("Shade"); if shade then shade:Destroy() end
		local tpad = UIKit.new("UIPadding", { PaddingLeft = UDim.new(0, 14) }, b)
		-- mutation swatch: a colour bar on the left edge (rainbow gradient for Rainbow)
		local bar = UIKit.new("Frame", {
			Name = "Swatch", BackgroundColor3 = tab.Color, BorderSizePixel = 0, AnchorPoint = Vector2.new(0, 0.5),
			Position = UDim2.new(0, -8, 0.5, 0), Size = UDim2.new(0, 4, 0.56, 0), ZIndex = 4,
		}, b)
		UIKit.corner(bar, 2)
		if tab.Id == "Rainbow" then
			local keys = {}
			for k = 0, 6 do
				table.insert(keys, ColorSequenceKeypoint.new(k / 6, Color3.fromHSV((k / 6) % 1, 0.6, 1)))
			end
			bar.BackgroundColor3 = Color3.new(1, 1, 1)
			UIKit.new("UIGradient", { Rotation = 90, Color = ColorSequence.new(keys) }, bar)
		end
		local under = UIKit.new("Frame", {
			Name = "Underline", BackgroundColor3 = UIKit.T.Color.Gold, BorderSizePixel = 0, AnchorPoint = Vector2.new(1, 0.5),
			Position = UDim2.new(1, 0, 0.5, 0), Size = UDim2.new(0, 3, 0.5, 0), Visible = false, ZIndex = 4,
		}, b)
		UIKit.corner(under, 2)
		local _ = tpad
		local st
		for _, c in ipairs(b:GetChildren()) do
			if c:IsA("UIStroke") then st = c break end
		end
		local sc = UIKit.new("UIScale", {}, b)
		UIKit.growFx(b, sc)
		local tipText = tab.Mutation and string.format("%s (x%d stats, 1 in %s): items you rolled with this mutation",
			tab.Label, tab.Mutation.Multiplier, NumberFormat.Short(tab.Mutation.Chance)) or "Items you rolled (any mutation)"
		UIKit.tooltip(b, tipText)
		b.Activated:Connect(function() setTab(tab) end)
		table.insert(tabButtons, { Tab = tab, Button = b, Stroke = st, Scale = sc, Bar = under, Swatch = bar })
	end

	local filterDefs = table.clone(FILTERS)
	table.insert(filterDefs, { Id = "Luck", Icon = "Luck", Color = UIKit.Purple, Tip = "Show odds at your current Luck" })
	for i, f in ipairs(filterDefs) do
		local b = UIKit.button(body, {
			Name = "Filter_" .. f.Id, BackgroundColor3 = UIKit.T.Color.Panel, Size = UDim2.fromOffset(CFG.FilterSize, CFG.FilterSize),
			Icon = f.Icon, Tooltip = f.Tip, ZIndex = 3, LayoutOrder = i,
		})
		local st
		for _, c in ipairs(b:GetChildren()) do
			if c:IsA("UIStroke") then st = c break end
		end
		if f.Id == "Luck" then
			UIKit.label(b, {
				Name = "Tag", Text = "LUCK", AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, 2),
				Size = UDim2.new(1, 0, 0, 16), Max = 13, ZIndex = 6,
			})
		end
		b.Activated:Connect(function() setFilter(f.Id) end)
		table.insert(filterButtons, { Id = f.Id, Button = b, Stroke = st, Color = f.Color, Shade = b:FindFirstChild("Shade") })
	end

	---------------------------------------------------------------- fit to screen
	local function fit()
		local view = root.AbsoluteSize
		if view.X < 10 then view = workspace.CurrentCamera.ViewportSize end
		local stacked = view.X / math.max(view.Y, 1) < CFG.StackBelowAspect
		state.Stacked = stacked
		local W, H
		local SG, TG, FG = CFG.SideGap, CFG.TabGap, CFG.FilterGap
		local nTabs, nFilters = #tabButtons, #filterButtons
		if stacked then
			W = PW
			H = CFG.TabHeight + SG + PH + SG + CFG.FilterSize
			local tw = math.floor((PW - (nTabs - 1) * TG) / nTabs)
			for i, e in ipairs(tabButtons) do
				e.Button.Size = UDim2.fromOffset(tw, CFG.TabHeight)
				e.Button.Position = UDim2.fromOffset((i - 1) * (tw + TG), 0)
			end
			panel.Position = UDim2.fromOffset(0, CFG.TabHeight + SG)
			local fx0 = PW - (nFilters * CFG.FilterSize + (nFilters - 1) * FG)
			for i, e in ipairs(filterButtons) do
				e.Button.Position = UDim2.fromOffset(fx0 + (i - 1) * (CFG.FilterSize + FG), CFG.TabHeight + SG + PH + SG)
			end
		else
			W = CFG.TabWidth + SG + PW + SG + CFG.FilterSize
			H = PH
			for i, e in ipairs(tabButtons) do
				e.Button.Size = UDim2.fromOffset(CFG.TabWidth, CFG.TabHeight)
				e.Button.Position = UDim2.fromOffset(0, HH + 24 + (i - 1) * (CFG.TabHeight + TG))
			end
			panel.Position = UDim2.fromOffset(CFG.TabWidth + SG, 0)
			for i, e in ipairs(filterButtons) do
				e.Button.Position = UDim2.fromOffset(CFG.TabWidth + SG + PW + SG, 6 + (i - 1) * (CFG.FilterSize + FG))
			end
		end
		layout.Size = UDim2.fromOffset(W, H)
		local s = math.min(view.X * CFG.ScreenFill / W, view.Y * CFG.ScreenFill / H)
		fitScale.Scale = math.clamp(s, CFG.MinScale, CFG.MaxScale)
	end
	root:GetPropertyChangedSignal("AbsoluteSize"):Connect(function()
		if root.Visible then fit() end
	end)

	---------------------------------------------------------------- open / close
	local loop
	local function onOpen()
		fit()
		layoutGrid()
		refreshStates()
		styleTabs()
		styleFilters()
		UIKit.popIn(body)
		if not loop then
			loop = RunService.RenderStepped:Connect(step)
		end
		task.defer(updateVisible)
		task.delay(0.3, updateVisible) -- after the pop-in settles
	end
	local function onClose()
		if loop then
			loop:Disconnect()
			loop = nil
		end
		select(nil)
		for tile in pairs(visible) do
			tile.Viewport.Visible = false
		end
		table.clear(visible)
	end
	root:GetPropertyChangedSignal("Visible"):Connect(function()
		if root.Visible then onOpen() else onClose() end
	end)

	local function close()
		if not root.Visible then return end
		local sc = body:FindFirstChild("OpenScale")
		if sc then
			TweenService:Create(sc, TweenInfo.new(0.08, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { Scale = 0.88 }):Play()
		end
		task.delay(0.09, function() -- timed, never waits on Tween.Completed
			root.Visible = false
			if sc then sc.Scale = 1 end
		end)
	end
	closeBtn.Activated:Connect(close)

	---------------------------------------------------------------- data
	ProfileController.Changed:Connect(function()
		if root.Visible then refreshStates() end
	end)
	player:GetAttributeChangedSignal("Luck"):Connect(function()
		if root.Visible and state.LuckOdds then refreshStates() end
	end)
	-- the profile snapshot isn't resent after every roll: count new rolls locally until the next snapshot
	task.spawn(function()
		local remotes = ReplicatedStorage:WaitForChild("Remotes")
		local rr = remotes:WaitForChild("RollResult", 30)
		if not rr then return end
		rr.OnClientEvent:Connect(function(r)
			if type(r) ~= "table" or r.Kind ~= "Item" or type(r.ItemId) ~= "string" then return end
			local p = ProfileController.Get()
			p.Index = p.Index or {}
			local idx = p.Index
			idx.Items = idx.Items or {}
			idx.Items[r.ItemId] = (idx.Items[r.ItemId] or 0) + 1
			if type(r.Mutation) == "string" then
				idx.Mutations = idx.Mutations or {}
				idx.Mutations[r.Mutation] = (idx.Mutations[r.Mutation] or 0) + 1
				idx.ItemMutations = idx.ItemMutations or {}
				local bucket = idx.ItemMutations[r.Mutation] or {}
				idx.ItemMutations[r.Mutation] = bucket
				bucket[r.ItemId] = (bucket[r.ItemId] or 0) + 1
			end
			if root.Visible then refreshStates() end
		end)
	end)

	fit()
	layoutGrid()
	styleTabs()
	styleFilters()

	local function refresh()
		if root.Visible and scroll.Visible then refreshStates() end
	end

	-- host of the Stats and Quests tabs (ProgressMenuController): their pages go inside the window under the title
	-- bar; on them the grid, the mutation tabs, the filters and the count step aside (their room stays, so the window
	-- doesn't move when you switch)
	local host = {
		Pages = panel, Top = HH, Bar = header,
		OnTab = function(_, own)
			scroll.Visible = own
			progressLabel.Visible = own
			for _, e in ipairs(tabButtons) do e.Button.Visible = own end
			for _, e in ipairs(filterButtons) do e.Button.Visible = own end
			if not own then
				select(nil)
			elseif root.Visible then
				layoutGrid()
				refreshStates()
				task.defer(updateVisible)
			end
			updateVisible()
		end,
	}
	return { Frame = root, Refresh = refresh, Close = close, Host = host }
end

return IndexPanel
