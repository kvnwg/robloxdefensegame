local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local NumberFormat = require(ReplicatedStorage.Shared.Util.NumberFormat)
local ItemCatalog = require(ReplicatedStorage.Shared.Util.ItemCatalog)
local UIKit = require(script.Parent.UIKit)
local RarityText = require(script.Parent.RarityText)
local BuildController = require(script.Parent.BuildController)

-- Item panel: the bag's items of one kind, opened by the roll bar's TURRETS or STRUCTURES button
-- (InventoryController.Toggle(kind); user request 2026-12-14 "instead of bag, just have turrets, and instead of
-- build just have structures"). Each kind has its own header (colour and live 3D model of the roll bar button).
-- Item cards (tap to select for selling), sell buttons, and a PLACE button that closes the panel and starts
-- build mode (BuildController). The bag's capacity is shared by both kinds.

local RP = require(ReplicatedStorage.Shared.Data.RollPresentation)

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
	local sizeLimit = UIKit.new("UISizeConstraint", { MinSize = Vector2.new(280, 220), MaxSize = Vector2.new(680, 440) }, panel)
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
			sizeLimit.MaxSize = Vector2.new(680, 440)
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
	UIKit.new("UIGridLayout", {
		CellSize = UDim2.new(0, 150, 0, 104), CellPadding = UDim2.new(0, 8, 0, 8), SortOrder = Enum.SortOrder.LayoutOrder,
	}, scroll)
	local emptyLabel = UIKit.label(panel, {
		Name = "Empty", Text = KINDS[filter].Empty, AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.new(0.5, 0, 0.5, 0), Size = UDim2.new(0.8, 0, 0, 40), Visible = false, Max = 20, ZIndex = 2,
	})

	-- Bottom bar
	local sellSel = UIKit.button(panel, {
		Name = "SellSelected", Position = UDim2.new(0, TK.Space.M, 1, -60), Size = UDim2.new(0.58, -TK.Space.M - 4, 0, 46), Max = 18,
		Icon = "Sell", Tooltip = "Tap item cards to select them, then sell them for Coins",
	})
	local sellCommon = UIKit.button(panel, {
		Name = "SellCommon", Text = "Sell Common turrets", Position = UDim2.new(0.58, 4, 1, -60), Size = UDim2.new(0.42, -TK.Space.M - 4, 0, 46),
		BackgroundColor3 = TK.Color.Neutral, Max = 16, Icon = "Coin", Tooltip = "Sell every Common item of this kind in your bag",
	}, panel)

	local function catalogItem(entry)
		return ItemCatalog.ById[entry.ItemId]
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
		sellCommon.Text = "Sell Common " .. KINDS[filter].Noun
		if os.clock() >= flashUntil then
			refreshRerolls()
		end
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

	local function styleCard(card, uid, tierColor)
		local st = card:FindFirstChild("RarityStroke") or card:FindFirstChildOfClass("UIStroke")
		local isSel = selected[uid] == true
		UIKit.rarityFrameOverride(st, isSel and UIKit.White or nil, isSel and 5 or (st:GetAttribute("TierThickness") or 2))
		card.Check.Visible = isSel
	end

	local function rebuild()
		dirty = false
		for _, c in ipairs(scroll:GetChildren()) do
			if c:IsA("GuiButton") then
				c:Destroy()
			end
		end
		local list = sorted()
		emptyLabel.Visible = #list == 0
		for i, e in ipairs(list) do
			local it = catalogItem(e)
			local tierColor = UIKit.tierColor(it.Rarity)
			local card = UIKit.new("TextButton", {
				Name = "Item", Text = "", AutoButtonColor = false, LayoutOrder = i,
				BackgroundColor3 = TK.Color.Raised:Lerp(tierColor, 0.07),
			}, scroll)
			UIKit.corner(card, TK.Radius.M)
			local rst = UIKit.new("UIStroke", { Thickness = 2, Color = tierColor, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, card)
			UIKit.rarityFrame(card, it.Rarity, { Stroke = rst })
			rst:SetAttribute("TierThickness", rst.Thickness)
			UIKit.listIn(card, i)
			local traitTip = UIKit.traitDescription(e.Trait)
			UIKit.tooltip(card, it.Name .. " (" .. tostring(it.Rarity) .. ", " .. NumberFormat.Odds(it.Chance or 0) .. ")"
				.. (traitTip and ("\nTrait: " .. traitTip) or "") .. "\nTap to select for selling")
			local nameL = UIKit.label(card, {
				Text = it.Name, TextColor3 = tierColor, Position = UDim2.new(0, 6, 0, 3),
				Size = UDim2.new(1, rerollCount() > 0 and -74 or -12, 0, 26), Max = 20,
			})
			RarityText.Apply(nameL, it.Rarity)
			if rerollCount() > 0 then
				local rr = UIKit.button(card, {
					Name = "Reroll", Text = "Trait", AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -28, 0, 3),
					Size = UDim2.new(0, 62, 0, 28), BackgroundColor3 = TK.Color.Panel, Max = 12, ZIndex = 3,
					Icon = "Reroll", Tooltip = "Use a Trait Reroll on this item",
				})
				rr.Activated:Connect(function()
					if rerollBusy then
						return
					end
					rerollBusy = true
					task.spawn(function()
						local s, ok, msg, newTrait = pcall(function()
							return remotes:WaitForChild("MetaRequest"):InvokeServer("RerollTrait", e.Uid)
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
			UIKit.label(card, {
				Text = tostring(it.Rarity) .. " · " .. (it.LanternBoost and ("Lantern +" .. math.floor(it.LanternBoost * 100 + 0.5) .. "% turrets")
					or tostring(it.RoleLabel or it.Category)), Position = UDim2.new(0, 6, 0, 31),
				Size = UDim2.new(1, -12, 0, 16), Max = 13, TextColor3 = UIKit.Muted, Body = true,
			})
			local mutText, mutColor = UIKit.mutationInfo(e.Mutation)
			local traitText = UIKit.traitName(e.Trait)
			local tags = {}
			if mutText then
				table.insert(tags, { mutText, mutColor })
			end
			if traitText then
				table.insert(tags, { traitText, TK.Color.Text })
			end
			for ti, tag in ipairs(tags) do
				UIKit.label(card, {
					Text = tag[1], TextColor3 = tag[2], Position = UDim2.new((ti - 1) / #tags, 6, 0, 47),
					Size = UDim2.new(1 / #tags, -8, 0, 18), Max = 14,
				})
			end
			local placeable = it.Category == "Turret" or it.Category == "Structure"
			UIKit.icon(card, "Coin", {
				AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 5, 1, -8), Size = UDim2.fromOffset(20, 20),
			})
			UIKit.label(card, {
				Text = NumberFormat.Short(tonumber(e.SellValue) or 0), TextColor3 = UIKit.Yellow, TextXAlignment = Enum.TextXAlignment.Left,
				AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 28, 1, -8), Size = UDim2.new(1, placeable and -104 or -34, 0, 20), Max = 16,
			})
			if placeable then
				local placeBtn = UIKit.button(card, {
					Name = "Place", Text = "PLACE", AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(1, -4, 1, -4),
					Size = UDim2.new(0, 72, 0, 32), Max = 14, ZIndex = 3, Icon = "Place",
					Tooltip = "Place it on the map (build mode)",
				})
				placeBtn.Activated:Connect(function()
					gui.Enabled = false
					BuildController.Begin(e)
				end)
			end
			-- selected marker: a green dot top-right (the check glyph isn't in Montserrat)
			local chk = UIKit.new("Frame", {
				Name = "Check", BackgroundColor3 = TK.Color.Green, Visible = false, BorderSizePixel = 0,
				AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(1, -4, 0, 4), Size = UDim2.new(0, 16, 0, 16), ZIndex = 4,
			}, card)
			UIKit.new("UICorner", { CornerRadius = UDim.new(0.5, 0) }, chk)
			UIKit.stroke(chk, 2, TK.Color.Ink)
			styleCard(card, e.Uid, tierColor)
			card.Activated:Connect(function()
				selected[e.Uid] = (not selected[e.Uid]) or nil
				styleCard(card, e.Uid, tierColor)
				refreshBottom()
			end)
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
		for cat, h in pairs(headers) do
			h.Bar.Visible = cat == filter
		end
		headerBar, title = headers[filter].Bar, headers[filter].Title
		rerollLabel.Parent = headerBar
		panel:SetAttribute("ThemeColor", headers[filter].Color)
		emptyLabel.Text = KINDS[filter].Empty
		rebuild()
	end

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

	sellCommon.Activated:Connect(function()
		local uids = {}
		for _, e in ipairs(items) do
			local it = catalogItem(e)
			if it and it.Rarity == "Common" and it.Category == filter then
				table.insert(uids, e.Uid)
				selected[e.Uid] = nil
			end
		end
		if #uids > 0 then
			sellRequest:FireServer(uids)
		end
	end)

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
