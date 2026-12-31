local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local NumberFormat = require(ReplicatedStorage.Shared.Util.NumberFormat)
local ItemCatalog = require(ReplicatedStorage.Shared.Util.ItemCatalog)
local ItemStats = require(ReplicatedStorage.Shared.Util.ItemStats)
local BarracksMath = require(ReplicatedStorage.Shared.Util.BarracksMath)
local TurretPower = require(ReplicatedStorage.Shared.Util.TurretPower)
local Rarities = require(ReplicatedStorage.Shared.Data.Rarities)
local UIKit = require(script.Parent.UIKit)
local RarityText = require(script.Parent.RarityText)
local BuildController = require(script.Parent.BuildController)

-- Item panel: the bag's items of one kind, opened by the roll bar's TURRETS or STRUCTURES button
-- (InventoryController.Toggle(kind); user request 2026-12-14 "instead of bag, just have turrets, and instead of
-- build just have structures"). Each kind has its own header (colour and live 3D model of the roll bar button).
-- Item cards (tap to select for selling), sell buttons, and a PLACE button that closes the panel and starts
-- build mode (BuildController). The bag's capacity is shared by both kinds.
-- Every card shows the item as a 3D picture on a stage in its tier colour (Data.UI.Bag; user request 2026-12-14).

local RP = require(ReplicatedStorage.Shared.Data.RollPresentation)
local UIData = require(ReplicatedStorage.Shared.Data.UI)
local ItemModels = require(ReplicatedStorage.Shared.Util.ItemModels)

local BAG = UIData.Bag or {}
local STRIP = { "BaseScript", "ParticleEmitter", "Light", "Beam", "Trail", "BillboardGui", "SurfaceGui", "Sound", "Fire", "Smoke", "Sparkles" }

-- Bounds of the parts you can see (the hitbox is invisible and smaller than the art)
local function visualBounds(model)
	local minV, maxV
	for _, p in ipairs(model:GetDescendants()) do
		if p:IsA("BasePart") and p.Transparency < 0.95 then
			local cf, h = p.CFrame, p.Size * 0.5
			local rx, ry, rz = cf.RightVector, cf.UpVector, cf.LookVector
			local ext = Vector3.new(
				math.abs(rx.X) * h.X + math.abs(ry.X) * h.Y + math.abs(rz.X) * h.Z,
				math.abs(rx.Y) * h.X + math.abs(ry.Y) * h.Y + math.abs(rz.Y) * h.Z,
				math.abs(rx.Z) * h.X + math.abs(ry.Z) * h.Y + math.abs(rz.Z) * h.Z
			)
			minV = minV and minV:Min(cf.Position - ext) or (cf.Position - ext)
			maxV = maxV and maxV:Max(cf.Position + ext) or (cf.Position + ext)
		end
	end
	if not minV then
		local cf, size = model:GetBoundingBox()
		return cf.Position, size
	end
	return (minV + maxV) * 0.5, maxV - minV
end

-- One stripped model per item and mutation, cloned into each card's picture (building one is the slow part)
local templates, templateCount = {}, 0
local function template(item, mutation)
	local key = item.Id .. "|" .. tostring(mutation or "")
	local t = templates[key]
	if t ~= nil then
		return t or nil
	end
	local ok, model = pcall(ItemModels.Build, item, mutation)
	if not ok or typeof(model) ~= "Instance" then
		templates[key] = false
		return nil
	end
	for _, d in ipairs(model:GetDescendants()) do
		for _, cls in ipairs(STRIP) do
			if d:IsA(cls) then
				d:Destroy()
				break
			end
		end
	end
	model:PivotTo(CFrame.new())
	-- frame it by its outline as the camera sees it (a bounding sphere leaves long or winged turrets tiny)
	local center, size = visualBounds(model)
	local yaw, pitch = math.rad(BAG.Yaw or 215), math.rad(BAG.Pitch or 20)
	local dir = Vector3.new(math.sin(yaw) * math.cos(pitch), math.sin(pitch), math.cos(yaw) * math.cos(pitch))
	local view = CFrame.lookAt(dir, Vector3.zero)
	local half, maxR, maxU, maxF = size * 0.5, 0.25, 0.25, 0
	for sx = -1, 1, 2 do
		for sy = -1, 1, 2 do
			for sz = -1, 1, 2 do
				local c = Vector3.new(sx * half.X, sy * half.Y, sz * half.Z)
				maxR = math.max(maxR, math.abs(c:Dot(view.RightVector)))
				maxU = math.max(maxU, math.abs(c:Dot(view.UpVector)))
				maxF = math.max(maxF, math.abs(c:Dot(view.LookVector)))
			end
		end
	end
	local card = BAG.Card or Vector2.new(150, 168)
	local tanV = math.tan(math.rad((BAG.Fov or 34) * 0.5))
	local tanH = tanV * (card.X - 8) / (BAG.Stage or 92)
	t = { Model = model, Center = center, Dir = dir, Dist = math.max(maxR / tanH, maxU / tanV) * (BAG.Fit or 1.12) + maxF * (BAG.DepthMargin or 0.3) }
	if templateCount >= (BAG.KeepModels or 160) then
		for k, v in pairs(templates) do
			if v then v.Model:Destroy() end
			templates[k] = nil
		end
		templateCount = 0
	end
	templates[key] = t
	templateCount += 1
	return t
end

local InventoryController = {}

local B = RP.Bar or {}
local KINDS = {
	Turret = { Title = "TURRETS", Color = "Turrets", Icon = "Turret", Model = B.TurretsModel, Noun = "turrets",
		Empty = "No turrets yet. Your rolls bring them in!" },
	Structure = { Title = "STRUCTURES", Color = "Structures", Icon = "Structure", Model = B.StructuresModel, Noun = "structures",
		Empty = "No structures yet. Your rolls bring them in!" },
}

-- set by Start: open the panel on one kind, or close it when that kind is already showing
function InventoryController.Toggle(_category) end

function InventoryController:Start()
	local player = Players.LocalPlayer
	local remotes = ReplicatedStorage:WaitForChild("Remotes")
	local inventoryUpdate = remotes:WaitForChild("InventoryUpdate")
	local sellRequest = remotes:WaitForChild("SellRequest")
	local gui = UIKit.gui("InventoryUI")
	gui.DisplayOrder = 24 -- above the roll slot (RevealUI 20), below CoinFly (26)
	local PanelKit = require(script.Parent.PanelKit)
	local TK = UIKit.T

	local items = {}
	local selected = {}
	local filter = "Turret" -- the kind on show (no "All", user request 2026-12-13)
	local dirty = true

	-- Panel
	local panel = UIKit.panel(gui, {
		Name = "Panel", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0.47, 0),
		Size = UDim2.new(0.82, 0, 0.72, 0),
	})
	local sizeLimit = UIKit.new("UISizeConstraint", { MinSize = Vector2.new(280, 220), MaxSize = Vector2.new(680, 500) }, panel)
	-- short (phone landscape) screens: the bag takes almost the whole screen so the grid gets 2+ rows
	-- (no extra UIScale here: OpenScale is the panel's one UIScale)
	local function fitPanel()
		local vp = workspace.CurrentCamera.ViewportSize
		if vp.Y < 500 then
			panel.Position = UDim2.new(0.5, 0, 0.5, 0)
			panel.Size = UDim2.new(0.9, 0, 0.96, 0)
			sizeLimit.MaxSize = Vector2.new(760, 1000)
		else
			panel.Position = UDim2.new(0.5, 0, 0.47, 0)
			panel.Size = UDim2.new(0.82, 0, 0.72, 0)
			sizeLimit.MaxSize = Vector2.new(680, 500) -- two full rows of item cards
		end
	end
	fitPanel()
	workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(fitPanel)
	panel.Active = true
	UIKit.shadow(panel, 8, 14)
	UIKit.autoPop(panel, gui)
	UIKit.trackMenu(panel, gui)

	-- one header per kind (UI theme: PanelKit.header in the roll bar button's colour, with that button's 3D model
	-- breaking out of the top instead of a flat icon, red square X); only the shown kind's header is visible
	local headers = {}
	for cat, K in pairs(KINDS) do
		local hb, tl, cl = PanelKit.header(panel, { Title = K.Title, Icon = K.Icon, Color = K.Color, Height = 52 })
		local old = hb:FindFirstChild("HeaderIcon")
		if old and K.Model then
			local ap, pos, sz, z = old.AnchorPoint, old.Position, old.Size, old.ZIndex
			old:Destroy()
			UIKit.modelIcon(hb, K.Model, {
				Name = "HeaderIcon", AnchorPoint = ap, Position = pos + UDim2.fromOffset(0, -4), Size = sz + UDim2.fromOffset(10, 10),
				ZIndex = z, Ghost = true, Fallback = K.Icon, Yaw = (B.ModelIcon or {}).Yaw, Pitch = (B.ModelIcon or {}).Pitch,
				Fit = (B.ModelIcon or {}).Fit, Sway = 10,
			})
		end
		hb.Visible = cat == filter
		headers[cat] = { Bar = hb, Title = tl, Close = cl, Color = PanelKit.headerColor(K.Color) }
	end
	local headerBar, title = headers[filter].Bar, headers[filter].Title
	panel:SetAttribute("ThemeColor", headers[filter].Color)
	-- Bag space (shared by both kinds) and Trait Rerolls (also shows the reroll result for a few seconds)
	local rerollLabel = UIKit.label(headerBar, {
		Name = "Rerolls", AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -60, 0, 16), Size = UDim2.new(0, 190, 0, 20),
		TextColor3 = Color3.new(1, 1, 1), TextXAlignment = Enum.TextXAlignment.Right, Max = 15, ZIndex = 8,
	})
	UIKit.tooltip(rerollLabel, "Trait Rerolls: give an item a new random trait (button on each card)")
	local rerollToken = 0
	local flashUntil = 0 -- a reroll result stays on the label until then
	local function rerollCount()
		return tonumber(player:GetAttribute("TraitRerolls")) or 0
	end
	local function refreshRerolls()
		rerollToken += 1
		rerollLabel.TextColor3 = Color3.new(1, 1, 1)
		rerollLabel.Text = "Bag " .. NumberFormat.Commas(tonumber(player:GetAttribute("InventoryCount")) or #items)
			.. "/" .. NumberFormat.Commas(tonumber(player:GetAttribute("InventoryMax")) or 0)
			.. "  ·  Rerolls " .. NumberFormat.Commas(rerollCount())
	end
	local function flashReroll(text, ok)
		rerollToken += 1
		flashUntil = os.clock() + 3
		local my = rerollToken
		rerollLabel.TextColor3 = ok and UIKit.Green or UIKit.Red
		rerollLabel.Text = tostring(text)
		task.delay(3, function()
			if my == rerollToken then
				refreshRerolls()
			end
		end)
	end
	local rerollBusy = false

	-- a narrow panel (a phone held upright) has no room for the title and the bag line side by side: the bag line then
	-- sits under the title, both left-aligned (UI.Bag.HeaderLine). Back side by side once the header is HeaderLine.Back
	-- px wider than where it stacked; while side by side, a longer title or line is measured again.
	local HL = BAG.HeaderLine or {}
	local lineStacked, stackedAtW = false, 0
	local lineWide = { Anchor = rerollLabel.AnchorPoint, Pos = rerollLabel.Position, Size = rerollLabel.Size }
	local titleWide = {}
	for cat, h in pairs(headers) do titleWide[cat] = { Pos = h.Title.Position, Size = h.Title.Size } end
	local function applyHeaderLine()
		for cat, h in pairs(headers) do
			local tw = titleWide[cat]
			if lineStacked then
				h.Title.Position = UDim2.new(tw.Pos.X.Scale, tw.Pos.X.Offset, 0, HL.TitleTop or 4)
				h.Title.Size = UDim2.new(tw.Size.X.Scale, tw.Size.X.Offset, 0, HL.TitleHeight or 26)
			else
				h.Title.Position, h.Title.Size = tw.Pos, tw.Size
			end
		end
		if lineStacked then
			local tw = titleWide[filter]
			rerollLabel.AnchorPoint = Vector2.zero
			rerollLabel.Position = UDim2.new(0, tw.Pos.X.Offset, 0, HL.LineTop or 30)
			rerollLabel.Size = UDim2.new(tw.Size.X.Scale, tw.Size.X.Offset, 0, HL.LineHeight or 15)
			rerollLabel.TextXAlignment = Enum.TextXAlignment.Left
		else
			rerollLabel.AnchorPoint, rerollLabel.Position, rerollLabel.Size = lineWide.Anchor, lineWide.Pos, lineWide.Size
			rerollLabel.TextXAlignment = Enum.TextXAlignment.Right
		end
	end
	local fitQueued = false
	local function fitHeaderLine()
		fitQueued = false
		local h = headers[filter]
		local w = h and h.Bar.AbsoluteSize.X or 0
		if w <= 0 then return end
		if lineStacked then
			if w <= stackedAtW + (HL.Back or 40) then return end
			lineStacked = false
			applyHeaderLine()
			fitQueued = true
			task.defer(fitHeaderLine) -- measure again once the side-by-side layout has its text sizes
			return
		end
		local t = h.Title
		local titleRight = t.AbsolutePosition.X + t.TextBounds.X
		local lineLeft = rerollLabel.AbsolutePosition.X + rerollLabel.AbsoluteSize.X - rerollLabel.TextBounds.X
		if titleRight + (HL.Gap or 10) > lineLeft then
			lineStacked, stackedAtW = true, w
			applyHeaderLine()
		end
	end
	local function queueHeaderFit()
		if fitQueued then return end
		fitQueued = true
		task.defer(fitHeaderLine)
	end
	rerollLabel:GetPropertyChangedSignal("Text"):Connect(queueHeaderFit)
	rerollLabel:GetPropertyChangedSignal("AbsoluteSize"):Connect(queueHeaderFit)
	for _, h in pairs(headers) do
		h.Title:GetPropertyChangedSignal("Text"):Connect(queueHeaderFit)
		h.Bar:GetPropertyChangedSignal("AbsoluteSize"):Connect(queueHeaderFit)
	end

	-- Grid (no tab row: each kind has its own button on the roll bar)
	local scroll = UIKit.new("ScrollingFrame", {
		Name = "Grid", Position = UDim2.new(0, TK.Space.M, 0, 62), Size = UDim2.new(1, -TK.Space.M * 2, 1, -130),
		BackgroundColor3 = TK.Color.Well, BackgroundTransparency = 0, BorderSizePixel = 0,
		ScrollBarThickness = 4, ScrollBarImageColor3 = TK.Color.Line, CanvasSize = UDim2.new(0, 0, 0, 0), AutomaticCanvasSize = Enum.AutomaticSize.Y,
		ScrollingDirection = Enum.ScrollingDirection.Y,
	}, panel)
	UIKit.corner(scroll, 10)
	UIKit.new("UIPadding", {
		PaddingTop = UDim.new(0, 6), PaddingLeft = UDim.new(0, 6), PaddingRight = UDim.new(0, 6), PaddingBottom = UDim.new(0, 6),
	}, scroll)
	-- turret cards are a row taller than structure cards: the quirk tag (makeCard)
	local function cellFor(kind)
		local c = (kind == "Turret" and BAG.TurretCard) or BAG.Card or Vector2.new(150, 168)
		return UDim2.fromOffset(c.X, c.Y)
	end
	-- the cards sit in a frame of their own with a UIScale: on a short screen (a phone held sideways) the grid is
	-- shorter than a card, so the cards shrink just enough for one whole card to show (fitCards below; 1 elsewhere).
	-- Since the quirk row (2026-12-19) a turret card is 194 tall and the grid on an iPhone landscape 181: the card's
	-- DPS and PLACE sat below the fold.
	local cardsFrame = UIKit.new("Frame", {
		Name = "Cards", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 0), AutomaticSize = Enum.AutomaticSize.Y,
	}, scroll)
	local cardScale = UIKit.new("UIScale", { Name = "FitScale", Scale = 1 }, cardsFrame)
	local grid = UIKit.new("UIGridLayout", {
		CellSize = cellFor(filter),
		CellPadding = UDim2.fromOffset(BAG.Gap or 8, BAG.Gap or 8), SortOrder = Enum.SortOrder.LayoutOrder,
		HorizontalAlignment = Enum.HorizontalAlignment.Center,
	}, cardsFrame)
	local emptyLabel = UIKit.label(panel, {
		Name = "Empty", Text = KINDS[filter].Empty, AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.new(0.5, 0, 0.5, 0), Size = UDim2.new(0.8, 0, 0, 40), Visible = false, Max = 20, ZIndex = 2,
	})

	-- Bottom bar
	local sellSel = UIKit.button(panel, {
		Name = "SellSelected", Position = UDim2.new(0, TK.Space.M, 1, -60), Size = UDim2.new(0.58, -TK.Space.M - 4, 0, 46), Max = 18,
		Icon = "Sell", Tooltip = "Tap item cards to select them, then sell them for Coins",
	})
	-- SELL UNUSED (user request 2026-12-15, "have an option to sell unused turrets and structures"): sells every bag
	-- item of this kind that is outside your best N of it (N = your placement cap; placed ones count and are never
	-- sold). Turrets rank by power (Util.TurretPower: DPS x the monsters one shot hits in a crowd, as the turret hotbar
	-- does), structures by rarity, then health. Tap twice.
	local sellUnused = UIKit.button(panel, {
		Name = "SellUnused", Text = "Sell unused", Position = UDim2.new(0.58, 4, 1, -60), Size = UDim2.new(0.42, -TK.Space.M - 4, 0, 46),
		BackgroundColor3 = TK.Color.Neutral, Max = 16, Icon = "Coin",
		Tooltip = "Sell everything you can't fit: all but your best of this kind, up to your placement limit (placed ones count). Tap twice",
	}, panel)
	-- RECALL ALL (user request 2026-12-19, "also within the structures and turrets tab, there should be a butotn to
	-- recall all structures"): everything of this kind you placed comes back into the bag at once
	-- (PlacementService:RecallAll; in the STRUCTURES panel the turrets on them fall to the ground instead). Tap twice,
	-- like SELL UNUSED. Its states and taps are below (refreshRecall).
	local REC = BAG.Recall or {}
	local recallAll = UIKit.button(panel, {
		Name = "RecallAll", Text = "Recall all", BackgroundColor3 = TK.Color.Neutral, Max = 16, Icon = "Bag",
		Tooltip = function()
			if filter == "Structure" then
				return "Bring every structure you placed back to your bag (the top of each stack first if your bag is nearly"
					.. " full). Turrets on them fall to the ground. Tap twice"
			end
			return "Bring every turret you placed back to your bag (the best first if your bag is nearly full). Tap twice"
		end,
	})
	local refreshRecall -- set below

	-- Bottom bar (2026-12-19): Sell selected | Sell unused | Recall all side by side on the 8 px grid, Data.UI.Bag
	-- BottomBar shares of the width. A panel narrower than TwoRowsBelow (a phone held upright, a tiny window) puts Sell
	-- selected on a row of its own above the other two, so no label shrinks past reading. The item grid ends one gap
	-- above the bar.
	local BB = BAG.BottomBar or {}
	local barButtons, barRows = { sellSel, sellUnused, recallAll }, 0
	local function panelWidth() -- without the open animation's UIScale
		local gw = gui.AbsoluteSize.X
		if gw <= 0 then return math.huge end
		return math.clamp(gw * panel.Size.X.Scale + panel.Size.X.Offset, sizeLimit.MinSize.X,
			math.max(sizeLimit.MinSize.X, sizeLimit.MaxSize.X))
	end
	local function layoutBar()
		local rows = panelWidth() < (BB.TwoRowsBelow or 540) and 2 or 1
		if rows == barRows then return end
		barRows = rows
		local M, gap, h, bottom = TK.Space.M, BB.Gap or TK.Space.S, BB.Height or 46, BB.Bottom or 14
		local shares = BB.Shares or { 0.34, 0.33, 0.33 }
		local lines = rows == 1 and { { 1, 2, 3 } } or { { 1 }, { 2, 3 } }
		for r, line in ipairs(lines) do
			local sum = 0
			for _, i in ipairs(line) do sum += shares[i] or 1 end
			local fixed = M * 2 + gap * (#line - 1) -- px of this row's side margins and gaps
			local y = -(bottom + h) - (#lines - r) * (h + gap)
			local x = 0
			for k, i in ipairs(line) do
				local s = (shares[i] or 1) / sum
				barButtons[i].Position = UDim2.new(x, math.floor(M + (k - 1) * gap - x * fixed + 0.5), 1, y)
				barButtons[i].Size = UDim2.new(s, -math.floor(s * fixed + 0.5), 0, h)
				x += s
			end
		end
		scroll.Size = UDim2.new(1, -M * 2, 1, -(scroll.Position.Y.Offset + bottom + rows * h + (rows - 1) * gap + gap))
	end
	-- the card scale: the grid's height (without the open animation's UIScale) over one card and the grid's padding,
	-- at most 1 and at least Bag.MinCardScale
	local function fitCards()
		local gh = gui.AbsoluteSize.Y
		if gh <= 0 then return end
		local ph = math.clamp(gh * panel.Size.Y.Scale + panel.Size.Y.Offset, sizeLimit.MinSize.Y,
			math.max(sizeLimit.MinSize.Y, sizeLimit.MaxSize.Y))
		local visible = ph * scroll.Size.Y.Scale + scroll.Size.Y.Offset - 12 -- the grid's padding, top and bottom
		local cell = cellFor(filter).Y.Offset
		local s = math.clamp(visible / cell, BAG.MinCardScale or 0.72, 1)
		s = math.floor(s * 100) / 100
		if math.abs(cardScale.Scale - s) > 0.005 then
			cardScale.Scale = s
		end
		cardsFrame.Size = UDim2.fromScale(1 / cardScale.Scale, 0) -- as wide as the grid once scaled
	end
	layoutBar()
	fitCards()
	panel:GetPropertyChangedSignal("AbsoluteSize"):Connect(function()
		layoutBar()
		fitCards()
	end)
	gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(fitCards)

	local unusedArmed = 0 -- os.clock() until which the second tap sells
	local doomed = {} -- [uid] = true while SELL UNUSED waits for its second tap: those cards show red
	local cardsByUid = {} -- [uid] = { Card, Entry, Sig, TierColor } (filled by rebuild below)
	local styleCard -- set below

	local function catalogItem(entry)
		return ItemCatalog.ById[entry.ItemId]
	end

	-- how good an item is, for SELL UNUSED: a number for turrets (power, as the turret hotbar ranks them),
	-- { rarity order, health } for structures
	local function strength(it, mutation, trait)
		if it.Category == "Turret" then
			return { (TurretPower.Power(it, mutation, trait)), 0 }
		end
		local st = ItemStats.Compute(it, mutation, trait)
		local r = Rarities.ById[it.Rarity]
		return { (r and r.Order) or 1, st.Health or 0 }
	end

	-- bag entries of this kind outside your best N (N = placement cap), and what they sell for
	local function unusedOf(kind)
		local limit = player:GetAttribute(kind == "Turret" and "TurretLimit" or "StructureLimit") or 3
		local list = {}
		local placedFolder = workspace:FindFirstChild("Placed")
		if placedFolder then
			for _, m in ipairs(placedFolder:GetChildren()) do
				if m:GetAttribute("Owner") == player.UserId and m:GetAttribute("Category") == kind then
					local it = ItemCatalog.Get(m:GetAttribute("ItemId") or "")
					if it then
						local s = strength(it, m:GetAttribute("Mutation"), m:GetAttribute("Trait"))
						if kind == "Turret" then s[1] = TurretPower.Placed(it, m) end
						table.insert(list, { S = s, Placed = true })
					end
				end
			end
		end
		for _, e in ipairs(items) do
			local it = catalogItem(e)
			if it and it.Category == kind then
				table.insert(list, { S = strength(it, e.Mutation, e.Trait), Entry = e })
			end
		end
		table.sort(list, function(a, b)
			if a.S[1] ~= b.S[1] then return a.S[1] > b.S[1] end
			if a.S[2] ~= b.S[2] then return a.S[2] > b.S[2] end
			return a.Placed == true and b.Placed ~= true -- on a tie, the placed one stays in the lineup
		end)
		local uids, total = {}, 0
		for i, x in ipairs(list) do
			if i > limit and x.Entry then
				table.insert(uids, x.Entry.Uid)
				total += tonumber(x.Entry.SellValue) or 0
			end
		end
		return uids, total
	end

	local function selectedTotal()
		local total, count = 0, 0
		for _, e in ipairs(items) do
			if selected[e.Uid] then
				total += tonumber(e.SellValue) or 0
				count += 1
			end
		end
		return total, count
	end

	local function refreshBottom()
		local total, count = selectedTotal()
		sellSel.Text = count > 0 and ("Sell " .. count .. " (+" .. NumberFormat.Short(total) .. ")") or "Select items to sell"
		sellSel.BackgroundColor3 = count > 0 and TK.Color.Gold or TK.Color.Neutral
		local n = 0
		for _, e in ipairs(items) do
			local it = ItemCatalog.ById[e.ItemId]
			if it and it.Category == filter then
				n += 1
			end
		end
		title.Text = KINDS[filter].Title .. "  " .. NumberFormat.Commas(n)
		local unused, gain = unusedOf(filter)
		local was = doomed
		doomed = {}
		if os.clock() < unusedArmed and #unused > 0 then
			sellUnused.Text = "Confirm: +" .. NumberFormat.Short(gain) .. " Coins"
			sellUnused.BackgroundColor3 = TK.Color.Gold
			sellUnused.TextTransparency = 0
			for _, uid in ipairs(unused) do doomed[uid] = true end
		else
			unusedArmed = 0
			sellUnused.Text = #unused > 0 and ("Sell " .. #unused .. " unused") or "None unused"
			sellUnused.BackgroundColor3 = TK.Color.Neutral
			sellUnused.TextTransparency = #unused > 0 and 0 or 0.4
		end
		-- the cards it would sell show red while it waits for the second tap
		for uid in pairs(was) do
			local rec = not doomed[uid] and cardsByUid[uid]
			if rec then styleCard(rec.Card, uid, rec.TierColor) end
		end
		for uid in pairs(doomed) do
			local rec = cardsByUid[uid]
			if rec then styleCard(rec.Card, uid, rec.TierColor) end
		end
		if os.clock() >= flashUntil then
			refreshRerolls()
		end
		if refreshRecall then refreshRecall() end
	end

	local function sorted()
		local list = {}
		for _, e in ipairs(items) do
			local it = catalogItem(e)
			if it and (filter == nil or (it.Group or it.Category) == filter) then
				table.insert(list, e)
			end
		end
		table.sort(list, function(a, b)
			local ca, cb = catalogItem(a).Chance or 0, catalogItem(b).Chance or 0
			if ca ~= cb then
				return ca > cb
			end
			local ma, mb = UIKit.mutationMult(a.Mutation), UIKit.mutationMult(b.Mutation)
			if ma ~= mb then
				return ma > mb
			end
			return tostring(a.Uid) < tostring(b.Uid)
		end)
		return list
	end

	function styleCard(card, uid, tierColor)
		local st = card:FindFirstChild("RarityStroke") or card:FindFirstChildOfClass("UIStroke")
		local isSel = selected[uid] == true
		local red = doomed[uid] == true
		UIKit.rarityFrameOverride(st, red and Color3.fromHex("EF4E4E") or (isSel and UIKit.White or nil),
			(isSel or red) and 5 or (st:GetAttribute("TierThickness") or 2))
		card.Check.Visible = isSel
	end

	-- the item's picture: a stage in the tier colour (darker towards the bottom), a soft light behind the model,
	-- and the model in a ViewportFrame at a 3/4 angle
	local function buildStage(card, it, mutation, tierColor)
		local stage = UIKit.new("Frame", {
			Name = "Stage", Position = UDim2.fromOffset(4, 4), Size = UDim2.new(1, -8, 0, BAG.Stage or 92),
			BackgroundColor3 = Color3.new(1, 1, 1), BorderSizePixel = 0, ClipsDescendants = true, ZIndex = 2,
		}, card)
		UIKit.corner(stage, math.max((TK.Radius.M or 10) - 3, 4))
		local black = Color3.new(0, 0, 0)
		local tint = (BAG.StageTint or {})[it.Rarity] or tierColor
		if tint == "Rainbow" then
			-- Infinite: a dark rainbow, shaded towards the bottom
			UIKit.new("UIGradient", { Rotation = 20, Color = UIKit.rainbowSequence(0.02, 0.85, 0.75, 0.62) }, stage)
			local shade = UIKit.new("Frame", {
				Name = "Shade", Size = UDim2.fromScale(1, 1), BackgroundColor3 = black, BorderSizePixel = 0, ZIndex = 2,
			}, stage)
			UIKit.new("UIGradient", {
				Rotation = 90, Transparency = NumberSequence.new(0.85, BAG.RainbowShade or 0.3),
			}, shade)
		else
			UIKit.new("UIGradient", {
				Rotation = 90,
				Color = ColorSequence.new(tint:Lerp(black, BAG.StageTop or 0.38), tint:Lerp(black, BAG.StageBottom or 0.8)),
			}, stage)
		end
		local glowA = BAG.StageGlow or 0.55
		if glowA > 0 then
			for i, k in ipairs({ 1, 0.7, 0.42 }) do
				local g = UIKit.new("Frame", {
					Name = "Glow" .. i, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5),
					Size = UDim2.fromScale(0.95 * k, 1.05 * k), BackgroundColor3 = tierColor:Lerp(Color3.new(1, 1, 1), 0.45),
					BackgroundTransparency = 1 - glowA * (i == 1 and 0.22 or i == 2 and 0.28 or 0.36), BorderSizePixel = 0, ZIndex = 2,
				}, stage)
				UIKit.new("UICorner", { CornerRadius = UDim.new(0.5, 0) }, g)
				UIKit.new("UIGradient", {
					Transparency = NumberSequence.new({
						NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.35, 0.4), NumberSequenceKeypoint.new(0.5, 0),
						NumberSequenceKeypoint.new(0.65, 0.4), NumberSequenceKeypoint.new(1, 1),
					}),
				}, g)
			end
		end
		local t = template(it, mutation)
		if t then
			local vf = UIKit.new("ViewportFrame", {
				Name = "Picture", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), ZIndex = 3,
				Ambient = BAG.Ambient or Color3.fromRGB(165, 165, 180), LightColor = BAG.LightColor or Color3.new(1, 1, 1),
				LightDirection = BAG.LightDirection or Vector3.new(-1, -2, -0.6),
			}, stage)
			t.Model:Clone().Parent = vf
			local cam = Instance.new("Camera")
			cam.FieldOfView = BAG.Fov or 34
			cam.CFrame = CFrame.lookAt(t.Center + t.Dir * t.Dist, t.Center)
			cam.Parent = vf
			vf.CurrentCamera = cam
		else
			UIKit.glossIcon(stage, it.Category == "Structure" and "Structure" or "Turret", {
				AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(56, 56), ZIndex = 3,
			})
		end
		return stage
	end

	-- a small dark pill on the stage (mutation top-left, trait bottom-left)
	local function chip(stage, text, color, bottom)
		local c = UIKit.new("Frame", {
			Name = bottom and "TraitChip" or "MutationChip", AnchorPoint = Vector2.new(0, bottom and 1 or 0),
			Position = bottom and UDim2.new(0, 4, 1, -4) or UDim2.fromOffset(4, 4), Size = UDim2.fromOffset(0, 16),
			AutomaticSize = Enum.AutomaticSize.X, BackgroundColor3 = TK.Color.Ink, BackgroundTransparency = 0.3, BorderSizePixel = 0, ZIndex = 4,
		}, stage)
		UIKit.new("UICorner", { CornerRadius = UDim.new(0.5, 0) }, c)
		UIKit.new("UIPadding", { PaddingLeft = UDim.new(0, 6), PaddingRight = UDim.new(0, 6) }, c)
		local l = UIKit.label(c, {
			Text = text, TextColor3 = color, Size = UDim2.new(0, 0, 1, 0), AutomaticSize = Enum.AutomaticSize.X, Max = 12, ZIndex = 5,
		})
		l.TextScaled = false
		l.TextSize = 11
		return c
	end

	-- the sell price as a coin chip on the stage's top-right corner (the bottom-left shows the item's stat)
	local function priceChip(stage, value)
		local c = UIKit.new("Frame", {
			Name = "PriceChip", AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -4, 0, 4), Size = UDim2.fromOffset(0, 16),
			AutomaticSize = Enum.AutomaticSize.X, BackgroundColor3 = TK.Color.Ink, BackgroundTransparency = 0.3, BorderSizePixel = 0, ZIndex = 4,
		}, stage)
		UIKit.new("UICorner", { CornerRadius = UDim.new(0.5, 0) }, c)
		UIKit.new("UIPadding", { PaddingLeft = UDim.new(0, 3), PaddingRight = UDim.new(0, 6) }, c)
		UIKit.new("UIListLayout", {
			FillDirection = Enum.FillDirection.Horizontal, VerticalAlignment = Enum.VerticalAlignment.Center,
			Padding = UDim.new(0, 3), SortOrder = Enum.SortOrder.LayoutOrder,
		}, c)
		UIKit.icon(c, "Coin", { Size = UDim2.fromOffset(12, 12), LayoutOrder = 1, ZIndex = 5 })
		local l = UIKit.label(c, {
			Name = "Value", Text = NumberFormat.Short(value), TextColor3 = UIKit.Yellow, LayoutOrder = 2,
			Size = UDim2.new(0, 0, 1, 0), AutomaticSize = Enum.AutomaticSize.X, Max = 12, ZIndex = 5,
		})
		l.TextScaled = false
		l.TextSize = 11
		return c
	end

	-- the card's stat: turrets DPS (damage x shots a second with mutation and trait, the same number as the hotbar
	-- and the tag over a placed turret), spiked rings the damage a second to every monster touching them, a barracks
	-- its whole squad's damage a second (BarracksMath, the same number as its tag), axe arches / lightning fences /
	-- braziers the damage of one chop / zap / burst ("PER CHOP"), other structures health
	local STAT = BAG.Stat or {}
	local function statOf(it, e)
		local st = ItemStats.Compute(it, e.Mutation, e.Trait)
		local n, unit
		if it.Category == "Turret" then
			n, unit = (st.Damage or 0) * (st.FireRate or 0), "DPS"
		elseif it.Kind == "Spikes" and st.Damage then
			n, unit = st.Damage, "SPIKE DPS"
		elseif it.Kind == "LaunchPad" and st.Damage then -- (Data.Gadgets: the hit a thrown monster takes on landing)
			n, unit = st.Damage, "LANDING HIT"
		elseif it.Kind == "Barracks" and it.Barracks then
			n, unit = BarracksMath.Squad(it, e.Mutation, e.Trait).SquadDps, "SQUAD DPS"
		elseif it.TrapUnit and st.Damage then -- axe arches, lightning fences, braziers: one hit (Util.TrapRules)
			n, unit = st.Damage, "PER " .. it.TrapUnit
		elseif st.Health then
			n, unit = st.Health, "HEALTH"
		else
			return nil
		end
		n = n >= 10 and math.floor(n + 0.5) or math.floor(n * 10 + 0.5) / 10
		return NumberFormat.Short(n), unit
	end

	-- cards by Uid: a card is kept while its item, mutation, trait, price and the reroll button stay the same,
	-- so a roll only adds the new card instead of redrawing every picture
	local function signature(e)
		return table.concat({ tostring(e.ItemId), tostring(e.Mutation), tostring(e.Trait), tostring(e.SellValue),
			rerollCount() > 0 and "r" or "" }, "|")
	end

	local function makeCard(e, i)
		local it = catalogItem(e)
		local tierColor = UIKit.tierColor(it.Rarity)
		local rec = { Entry = e, Sig = signature(e) }
		local card = UIKit.new("TextButton", {
			Name = "Item", Text = "", AutoButtonColor = false, LayoutOrder = i,
			BackgroundColor3 = TK.Color.Raised:Lerp(tierColor, 0.07),
		}, cardsFrame)
		rec.Card = card
		UIKit.corner(card, TK.Radius.M)
		local rst = UIKit.new("UIStroke", { Thickness = 2, Color = tierColor, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, card)
		UIKit.rarityFrame(card, it.Rarity, { Stroke = rst })
		rst:SetAttribute("TierThickness", rst.Thickness)
		UIKit.listIn(card, i)
		local traitTip = UIKit.traitDescription(e.Trait, it)
		-- a turret's quirks and why it ranks where it does (user request 2026-12-19, "turrets should say their quriks")
		local quirkTip = ""
		if it.Category == "Turret" then
			local dps, st = TurretPower.Dps(it, e.Mutation, e.Trait)
			local crowd = TurretPower.Crowd(it, st)
			for _, q in ipairs(TurretPower.Quirks(it, st)) do
				quirkTip ..= "\n" .. q.Label .. ": " .. q.Detail
			end
			local f = TurretPower.FactorText(crowd)
			if f then
				quirkTip ..= ("\nRanked by its damage in a crowd: %s DPS %s = %s"):format(NumberFormat.Short(math.floor(dps + 0.5)), f,
					NumberFormat.Short(math.floor(dps * crowd + 0.5)))
			end
		end
		UIKit.tooltip(card, it.Name .. " (" .. tostring(it.Rarity) .. ", " .. NumberFormat.Odds(it.Chance or 0) .. ")"
			.. (traitTip and ("\nTrait: " .. traitTip) or "") .. quirkTip .. "\nTap to select for selling")

		local stage = buildStage(card, it, e.Mutation, tierColor)
		priceChip(stage, tonumber(e.SellValue) or 0)
		local mutText, mutColor = UIKit.mutationInfo(e.Mutation)
		if mutText then
			chip(stage, mutText, mutColor, false)
		end
		local traitText = UIKit.traitName(e.Trait)
		if traitText then
			chip(stage, traitText, TK.Color.Text, true)
		end
		if rerollCount() > 0 then
			local rr = UIKit.button(stage, {
				Name = "Reroll", Text = "Trait", AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(1, -4, 1, -4),
				Size = UDim2.new(0, 58, 0, 24), BackgroundColor3 = TK.Color.Panel, Max = 11, ZIndex = 5,
				Icon = "Reroll", Tooltip = "Use a Trait Reroll on this item",
			})
			rr.Activated:Connect(function()
				if rerollBusy then
					return
				end
				rerollBusy = true
				task.spawn(function()
					local s, ok, msg, newTrait = pcall(function()
						return remotes:WaitForChild("MetaRequest"):InvokeServer("RerollTrait", rec.Entry.Uid)
					end)
					rerollBusy = false
					if s and ok then
						local tn = UIKit.traitName(newTrait)
						flashReroll(tn and ("New trait: " .. tn) or tostring(msg or "Trait rerolled"), true)
					else
						flashReroll(s and tostring(msg or "Cannot reroll") or "Reroll failed", false)
					end
				end)
			end)
		end

		local top = (BAG.Stage or 92) + 6
		local nameL = UIKit.label(card, {
			Name = "ItemName", Text = it.Name, TextColor3 = tierColor, Position = UDim2.fromOffset(6, top),
			Size = UDim2.new(1, -12, 0, 22), Max = 18, ZIndex = 2,
		})
		RarityText.Apply(nameL, it.Rarity)
		-- rarity line: the tier name in its own colours, then the role (or what a structure does)
		local tierRow = UIKit.new("Frame", {
			Name = "TierLine", BackgroundTransparency = 1, Position = UDim2.fromOffset(6, top + 22),
			Size = UDim2.new(1, -12, 0, 16), ClipsDescendants = true, ZIndex = 2,
		}, card)
		UIKit.new("UIListLayout", {
			FillDirection = Enum.FillDirection.Horizontal, HorizontalAlignment = Enum.HorizontalAlignment.Center,
			VerticalAlignment = Enum.VerticalAlignment.Center, Padding = UDim.new(0, 4), SortOrder = Enum.SortOrder.LayoutOrder,
		}, tierRow)
		local tierL = UIKit.label(tierRow, {
			Name = "Tier", Text = tostring(it.Rarity), TextColor3 = tierColor, LayoutOrder = 1,
			Size = UDim2.new(0, 0, 1, 0), AutomaticSize = Enum.AutomaticSize.X, Max = BAG.TierSize or 12, ZIndex = 2,
		})
		tierL.TextScaled = false
		tierL.TextSize = BAG.TierSize or 12
		RarityText.Apply(tierL, it.Rarity)
		local roleL = UIKit.label(tierRow, {
			Name = "Role", Text = "· " .. tostring(it.RoleLabel or (it.Category == "Structure" and it.Kind) or it.Category),
			TextColor3 = UIKit.Muted, Body = true, LayoutOrder = 2,
			Size = UDim2.new(0, 0, 1, 0), AutomaticSize = Enum.AutomaticSize.X, Max = BAG.RoleSize or 11, ZIndex = 2,
		})
		roleL.TextScaled = false
		roleL.TextSize = BAG.RoleSize or 11
		-- turrets: the quirk tag on a row of its own under the rarity line (user request 2026-12-19, "turrets should
		-- say their quriks, like splash damage, vs electric"): the main quirk in its colour, the crowd factor the
		-- rankings count in white, as on the turret hotbar
		if it.Category == "Turret" then
			local Q = BAG.Quirk or {}
			local _, qst = TurretPower.Dps(it, e.Mutation, e.Trait)
			local q = TurretPower.Quirks(it, qst)[1]
			if q then
				local factor = q.Counted and TurretPower.FactorText(TurretPower.Crowd(it, qst)) or nil
				local qc = q.Color ~= "Grey" and UIKit[q.Color] or nil
				qc = typeof(qc) == "Color3" and qc or UIKit.Muted
				local h = Q.Height or 16
				local pill = UIKit.new("Frame", {
					Name = "Quirk", AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, top + 38 + (Q.Gap or 2)),
					Size = UDim2.fromOffset(0, h), AutomaticSize = Enum.AutomaticSize.X, BackgroundColor3 = TK.Color.Ink,
					BackgroundTransparency = Q.BackAlpha or 0.3, BorderSizePixel = 0, ZIndex = 2,
				}, card)
				UIKit.new("UICorner", { CornerRadius = UDim.new(0.5, 0) }, pill)
				UIKit.new("UIStroke", {
					Thickness = 1, Color = qc, Transparency = Q.StrokeAlpha or 0.25, ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
				}, pill)
				UIKit.new("UIPadding", { PaddingLeft = UDim.new(0, Q.Pad or 6), PaddingRight = UDim.new(0, Q.Pad or 6) }, pill)
				UIKit.new("TextLabel", {
					Name = "Text", BackgroundTransparency = 1, RichText = true, FontFace = UIKit.Fonts.Display, TextScaled = false,
					TextSize = Q.TextSize or 11, TextColor3 = qc:Lerp(UIKit.White, Q.TextLighten or 0.2),
					Text = factor and ('%s <font color="#FFFFFF">%s</font>'):format(q.Label, factor) or q.Label,
					Size = UDim2.fromScale(0, 1), AutomaticSize = Enum.AutomaticSize.X, ZIndex = 3,
				}, pill)
			end
		end
		local placeable = it.Category == "Turret" or it.Category == "Structure"
		local stat, unit = statOf(it, e)
		if stat then
			-- a small caption (DPS / HEALTH) over a big number
			local cap = UIKit.label(card, {
				Name = "StatUnit", Text = unit, TextColor3 = STAT.UnitColor or UIKit.Muted, Body = true,
				TextXAlignment = Enum.TextXAlignment.Left, AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 7, 1, -26),
				Size = UDim2.new(1, placeable and -84 or -14, 0, 11), Max = STAT.UnitSize or 10, ZIndex = 2,
			})
			cap.TextScaled = false
			cap.TextSize = STAT.UnitSize or 10
			local statL = UIKit.label(card, {
				Name = "Stat", Text = stat, TextColor3 = UIKit.White,
				TextXAlignment = Enum.TextXAlignment.Left, AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 6, 1, -5),
				Size = UDim2.new(1, placeable and -82 or -12, 0, 22), Max = STAT.Size or 19, ZIndex = 2,
			})
			statL.TextScaled = false
			statL.TextSize = STAT.Size or 19
			-- shrink a long number until it fits beside PLACE
			local function fit()
				if not statL.TextFits and statL.TextSize > (STAT.MinSize or 12) then
					statL.TextSize -= 1
				end
			end
			statL:GetPropertyChangedSignal("TextFits"):Connect(fit)
			statL:GetPropertyChangedSignal("TextSize"):Connect(function() task.defer(fit) end)
			task.defer(fit)
		end
		if placeable then
			local placeBtn = UIKit.button(card, {
				Name = "Place", Text = "PLACE", AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(1, -4, 1, -4),
				Size = UDim2.new(0, 70, 0, 30), Max = 14, ZIndex = 3, Icon = "Place",
				Tooltip = "Place it on the map (build mode)",
			})
			placeBtn.Activated:Connect(function()
				gui.Enabled = false
				BuildController.Begin(rec.Entry)
			end)
		end
		-- selected marker: a green dot top-right (the check glyph isn't in Montserrat)
		local chk = UIKit.new("Frame", {
			Name = "Check", BackgroundColor3 = TK.Color.Green, Visible = false, BorderSizePixel = 0,
			AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(1, -4, 0, 4), Size = UDim2.new(0, 16, 0, 16), ZIndex = 6,
		}, card)
		UIKit.new("UICorner", { CornerRadius = UDim.new(0.5, 0) }, chk)
		UIKit.stroke(chk, 2, TK.Color.Ink)
		styleCard(card, e.Uid, tierColor)
		rec.TierColor = tierColor
		card.Activated:Connect(function()
			local uid = rec.Entry.Uid
			selected[uid] = (not selected[uid]) or nil
			styleCard(card, uid, tierColor)
			refreshBottom()
		end)
		return rec
	end

	local function rebuild()
		dirty = false
		local list = sorted()
		emptyLabel.Visible = #list == 0
		local keep = {}
		for i, e in ipairs(list) do
			local rec = cardsByUid[e.Uid]
			if rec and rec.Sig == signature(e) and rec.Card.Parent then
				rec.Entry = e
				rec.Card.LayoutOrder = i
				styleCard(rec.Card, e.Uid, rec.TierColor)
			else
				if rec then
					rec.Card:Destroy()
				end
				rec = makeCard(e, i)
				cardsByUid[e.Uid] = rec
			end
			keep[e.Uid] = true
		end
		for uid, rec in pairs(cardsByUid) do
			if not keep[uid] then
				rec.Card:Destroy()
				cardsByUid[uid] = nil
			end
		end
		refreshBottom()
	end

	-- show one kind: its header, its cards; selections of the other kind are dropped (never sell hidden items)
	local function setKind(category)
		if not KINDS[category] then
			return
		end
		if category ~= filter then
			selected = {}
		end
		filter = category
		grid.CellSize = cellFor(filter)
		fitCards()
		for cat, h in pairs(headers) do
			h.Bar.Visible = cat == filter
		end
		headerBar, title = headers[filter].Bar, headers[filter].Title
		rerollLabel.Parent = headerBar
		applyHeaderLine()
		queueHeaderFit()
		panel:SetAttribute("ThemeColor", headers[filter].Color)
		emptyLabel.Text = KINDS[filter].Empty
		rebuild()
	end

	-- another menu opening (a left-rail tile, the shop, an augment pick) closes this panel, the way the menus close
	-- each other, so nothing opens under it
	UIKit.onMenuShown(function(frame)
		if frame ~= panel and gui.Enabled then
			UIKit.popOut(panel, function()
				gui.Enabled = false
			end)
		end
	end)

	InventoryController.Toggle = function(category)
		if gui.Enabled and filter == category then
			UIKit.popOut(panel, function()
				gui.Enabled = false
			end)
			return
		end
		local wasOpen = gui.Enabled
		setKind(category)
		if wasOpen then
			-- switching kinds while open: the new header's model bounces (the panel's one UIScale is OpenScale)
			UIKit.punch(headerBar:FindFirstChild("HeaderIcon"), 1.18, 0.25)
		else
			gui.Enabled = true
		end
	end

	sellSel.Activated:Connect(function()
		local uids = {}
		for _, e in ipairs(items) do
			if selected[e.Uid] then
				table.insert(uids, e.Uid)
			end
		end
		if #uids > 0 then
			sellRequest:FireServer(uids)
			selected = {}
			refreshBottom()
		end
	end)

	sellUnused.Activated:Connect(function()
		local uids = unusedOf(filter)
		if #uids == 0 then
			unusedArmed = 0
			refreshBottom()
			return
		end
		if os.clock() >= unusedArmed then
			-- first tap: outline what it sells in red and show what it pays; the second tap within 4 s sells
			unusedArmed = os.clock() + 4
			refreshBottom()
			UIKit.punch(sellUnused, 1.06, 0.15)
			task.delay(4.05, function()
				if unusedArmed ~= 0 and os.clock() >= unusedArmed then refreshBottom() end
			end)
			return
		end
		unusedArmed = 0
		for _, uid in ipairs(uids) do selected[uid] = nil end
		-- the server re-checks every item and takes at most 200 a request (RollService:Sell)
		if #uids > 200 then uids = table.move(uids, 1, 200, 1, {}) end
		sellRequest:FireServer(uids)
		refreshBottom()
	end)

	-- RECALL ALL's states (refreshRecall runs with refreshBottom, so on every bag and placed-count change):
	--  * nothing of this kind placed: "None placed", dimmed; no bag space: "Bag full", dimmed;
	--  * the bag can't take them all: "Bag fits 2 of 5" (the server takes the best, or the top of each stack, first);
	--  * else "Recall all 5". The first tap turns it blue (PICK UP's colour): "Confirm: recall 5". A second tap within
	--    ConfirmSeconds recalls; the result stays on the button for ResultSeconds: green "Recalled 5" (or "Recalled 2
	--    of 5"), or the server's reason. No toasts (D34).
	local recallArmed, recallKind = 0, nil -- os.clock() until which the second tap recalls, and the kind it counted
	local recallBusy = false -- waiting for the server: the confirm look stays until the result
	local recallFlash -- { Text, Color, Kind, Until }: the last result
	local function recallNumbers() -- placed of the kind on show, and how many of them the bag can take
		local n = tonumber(player:GetAttribute(filter == "Structure" and "StructuresPlaced" or "TurretsPlaced")) or 0
		local free = (tonumber(player:GetAttribute("InventoryMax")) or 0)
			- (tonumber(player:GetAttribute("InventoryCount")) or #items)
		return n, math.max(0, math.min(n, free))
	end
	refreshRecall = function()
		if recallBusy then return end
		local now = os.clock()
		if recallFlash and recallFlash.Kind == filter and now < recallFlash.Until then
			recallAll.Text = recallFlash.Text
			recallAll.BackgroundColor3 = recallFlash.Color
			recallAll.TextTransparency = 0
			return
		end
		recallFlash = nil
		local n, fits = recallNumbers()
		if now < recallArmed and recallKind == filter and fits > 0 then
			recallAll.Text = "Confirm: recall " .. fits
			recallAll.BackgroundColor3 = TK.Color.Blue
			recallAll.TextTransparency = 0
			return
		end
		recallArmed = 0
		recallAll.BackgroundColor3 = TK.Color.Neutral
		if n == 0 then
			recallAll.Text = "None placed"
		elseif fits == 0 then
			recallAll.Text = "Bag full"
		elseif fits < n then
			recallAll.Text = "Bag fits " .. fits .. " of " .. n
		else
			recallAll.Text = "Recall all " .. n
		end
		recallAll.TextTransparency = fits > 0 and 0 or 0.4
	end

	recallAll.Activated:Connect(function()
		if recallBusy then return end
		local _, fits = recallNumbers()
		if fits == 0 then
			recallArmed = 0
			refreshRecall()
			return
		end
		local confirm = REC.ConfirmSeconds or 4
		if os.clock() >= recallArmed or recallKind ~= filter then
			-- first tap: blue, with how many come back; one confirm waits at a time (SELL UNUSED's goes)
			recallArmed, recallKind = os.clock() + confirm, filter
			if unusedArmed ~= 0 then
				unusedArmed = 0
				refreshBottom() -- (clears SELL UNUSED's red outlines and refreshes this button too)
			else
				refreshRecall()
			end
			UIKit.punch(recallAll, 1.06, 0.15)
			task.delay(confirm + 0.05, function()
				if recallArmed ~= 0 and os.clock() >= recallArmed then refreshRecall() end
			end)
			return
		end
		recallArmed = 0
		recallBusy = true
		local kind = filter
		task.spawn(function()
			local ok, res = pcall(function()
				local remote = remotes:WaitForChild("RecallAllRequest", 10)
				return remote and remote:InvokeServer(kind)
			end)
			recallBusy = false
			res = (ok and type(res) == "table") and res or {}
			local got = tonumber(res.Recalled) or 0
			local total = tonumber(res.Total) or got
			local show = REC.ResultSeconds or 2.5
			if res.Ok and got > 0 then
				recallFlash = { Text = got < total and ("Recalled " .. got .. " of " .. total) or ("Recalled " .. got),
					Color = TK.Color.Green }
				UIKit.punch(recallAll, 1.08, 0.2)
			else
				recallFlash = { Text = tostring(res.Msg or "Couldn't recall"), Color = TK.Color.Neutral }
			end
			recallFlash.Kind, recallFlash.Until = kind, os.clock() + show
			refreshRecall()
			task.delay(show + 0.05, refreshRecall)
		end)
	end)
	-- arming SELL UNUSED drops a waiting recall, and closing the panel drops it too
	sellUnused.Activated:Connect(function()
		if recallArmed ~= 0 then
			recallArmed = 0
			refreshRecall()
		end
	end)
	gui:GetPropertyChangedSignal("Enabled"):Connect(function()
		if not gui.Enabled and recallArmed ~= 0 then
			recallArmed = 0
			refreshRecall()
		end
	end)
	-- placing or picking up changes what's in use
	player:GetAttributeChangedSignal("TurretsPlaced"):Connect(function() if gui.Enabled then refreshBottom() end end)
	player:GetAttributeChangedSignal("StructuresPlaced"):Connect(function() if gui.Enabled then refreshBottom() end end)
	player:GetAttributeChangedSignal("TurretLimit"):Connect(function() if gui.Enabled then refreshBottom() end end)
	player:GetAttributeChangedSignal("StructureLimit"):Connect(function() if gui.Enabled then refreshBottom() end end)

	for _, h in pairs(headers) do
		h.Close.Activated:Connect(function()
			UIKit.popOut(panel, function()
				gui.Enabled = false
			end)
		end)
	end

	inventoryUpdate.OnClientEvent:Connect(function(list)
		items = type(list) == "table" and list or {}
		local present = {}
		for _, e in ipairs(items) do
			present[e.Uid] = true
		end
		for uid in pairs(selected) do
			if not present[uid] then
				selected[uid] = nil
			end
		end
		dirty = true
		if gui.Enabled then
			rebuild()
		else
			refreshBottom()
		end
	end)

	gui:GetPropertyChangedSignal("Enabled"):Connect(function()
		if gui.Enabled and dirty then
			rebuild()
		end
	end)
	for _, name in ipairs({ "InventoryCount", "InventoryMax" }) do
		player:GetAttributeChangedSignal(name):Connect(refreshBottom)
	end
	player:GetAttributeChangedSignal("TraitRerolls"):Connect(function()
		refreshRerolls()
		dirty = true
		if gui.Enabled then
			rebuild()
		end
	end)
	refreshRerolls()

	refreshBottom()
end

return InventoryController
