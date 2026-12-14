local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local NumberFormat = require(ReplicatedStorage.Shared.Util.NumberFormat)
local ItemCatalog = require(ReplicatedStorage.Shared.Util.ItemCatalog)
local UIKit = require(script.Parent.UIKit)
local RarityText = require(script.Parent.RarityText)
local BuildController = require(script.Parent.BuildController)

-- Inventory panel: tabs, item cards (tap to select for selling), sell buttons, and a PLACE button
-- on turret/structure cards that closes the panel and starts build mode (BuildController).

local InventoryController = {}

local TABS = {
	{ Label = "Turrets", Category = "Turret", Icon = "Turret" },
	{ Label = "Structures", Category = "Structure", Icon = "Structure" },
}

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
	local filter = "Turret" -- no "All" tab (user request 2026-12-13)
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
	UIKit.shadow(panel, 6, 14)
	UIKit.autoPop(panel, gui)
	UIKit.trackMenu(panel, gui)

	local well = UIKit.new("Frame", {
		Name = "IconWell", BackgroundColor3 = TK.Color.Raised, BorderSizePixel = 0, Position = UDim2.fromOffset(TK.Space.M, 8),
		Size = UDim2.fromOffset(36, 36),
	}, panel)
	UIKit.corner(well, TK.Radius.S)
	UIKit.icon(well, "Bag", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(0.78, 0.78) })
	local title = UIKit.label(panel, {
		Text = "BAG", Position = UDim2.new(0, TK.Space.M + 36 + 12, 0, 14), Size = UDim2.new(1, -300, 0, 24),
		TextColor3 = TK.Color.Text, TextXAlignment = Enum.TextXAlignment.Left, Max = 22, NoStroke = true,
	})
	UIKit.new("Frame", {
		Name = "Divider", BackgroundColor3 = TK.Color.Line, BorderSizePixel = 0, Position = UDim2.fromOffset(TK.Space.M, 52),
		Size = UDim2.new(1, -TK.Space.M * 2, 0, 1),
	}, panel)
	-- Trait Reroll count (also shows the reroll result for a few seconds)
	local rerollLabel = UIKit.label(panel, {
		Name = "Rerolls", AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -60, 0, 16), Size = UDim2.new(0, 170, 0, 20),
		TextColor3 = TK.Color.TextDim, TextXAlignment = Enum.TextXAlignment.Right, Max = 14, Body = true, NoStroke = true,
	})
	UIKit.tooltip(rerollLabel, "Trait Rerolls: give an item a new random trait (button on each card)")
	local rerollToken = 0
	local function rerollCount()
		return tonumber(player:GetAttribute("TraitRerolls")) or 0
	end
	local function refreshRerolls()
		rerollToken += 1
		rerollLabel.TextColor3 = TK.Color.TextDim
		rerollLabel.Text = "Trait Rerolls: " .. NumberFormat.Commas(rerollCount())
	end
	local function flashReroll(text, ok)
		rerollToken += 1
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
	local close = UIKit.new("TextButton", {
		Name = "Close", Text = "X", AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -6, 0, 4),
		Size = UDim2.new(0, TK.Touch, 0, TK.Touch), BackgroundColor3 = TK.Color.Raised, BackgroundTransparency = 1,
		FontFace = UIKit.Fonts.Display, TextSize = 20, TextColor3 = TK.Color.TextDim, AutoButtonColor = false,
	}, panel)
	UIKit.corner(close, TK.Radius.M)
	close.MouseEnter:Connect(function() close.BackgroundTransparency = 0; close.TextColor3 = TK.Color.Red end)
	close.MouseLeave:Connect(function() close.BackgroundTransparency = 1; close.TextColor3 = TK.Color.TextDim end)
	UIKit.pressFx(close)
	UIKit.tooltip(close, "Close")

	-- Tabs
	local tabs = UIKit.new("Frame", {
		Name = "Tabs", Position = UDim2.new(0, TK.Space.M, 0, 60), Size = UDim2.new(1, -TK.Space.M * 2, 0, 40), BackgroundTransparency = 1,
	}, panel)
	UIKit.new("UIListLayout", {
		FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder,
	}, tabs)
	local tabButtons = {}

	-- Grid
	local scroll = UIKit.new("ScrollingFrame", {
		Name = "Grid", Position = UDim2.new(0, TK.Space.M, 0, 108), Size = UDim2.new(1, -TK.Space.M * 2, 1, -176),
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
		Name = "Empty", Text = "Nothing here yet. Roll for items!", AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.new(0.5, 0, 0.5, 0), Size = UDim2.new(0.8, 0, 0, 40), Visible = false, Max = 20, ZIndex = 2,
	})

	-- Bottom bar
	local sellSel = UIKit.button(panel, {
		Name = "SellSelected", Position = UDim2.new(0, TK.Space.M, 1, -60), Size = UDim2.new(0.58, -TK.Space.M - 4, 0, 46), Max = 18,
		Icon = "Sell", Tooltip = "Tap item cards to select them, then sell them for Coins",
	})
	local sellCommon = UIKit.button(panel, {
		Name = "SellCommon", Text = "Sell all Common", Position = UDim2.new(0.58, 4, 1, -60), Size = UDim2.new(0.42, -TK.Space.M - 4, 0, 46),
		BackgroundColor3 = TK.Color.Raised, Max = 16, Icon = "Coin", Tooltip = "Sell every Common item in your bag",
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
		sellSel.BackgroundColor3 = count > 0 and TK.Color.Gold or TK.Color.Raised
		title.Text = "BAG  " .. NumberFormat.Commas(tonumber(player:GetAttribute("InventoryCount")) or #items)
			.. "/" .. NumberFormat.Commas(tonumber(player:GetAttribute("InventoryMax")) or 0)
	end

	local function sorted()
		local list = {}
		for _, e in ipairs(items) do
			local it = catalogItem(e)
			if it and (filter == nil or it.Category == filter) then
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
				Text = tostring(it.Rarity) .. " · " .. tostring(it.RoleLabel or it.Category), Position = UDim2.new(0, 6, 0, 31),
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

	local function refreshTabs()
		for _, tb in ipairs(tabButtons) do
			PanelKit.tabStyle(tb.Button, tb.Category == filter)
		end
	end

	for i, tab in ipairs(TABS) do
		local b = UIKit.button(tabs, {
			Name = "Tab_" .. tab.Label, Text = tab.Label, LayoutOrder = i, Size = UDim2.new(1 / #TABS, -5, 1, 0), Max = 18,
			BackgroundColor3 = UIKit.Grey, Icon = tab.Icon,
		})
		table.insert(tabButtons, { Button = b, Category = tab.Category })
		b.Activated:Connect(function()
			filter = tab.Category
			refreshTabs()
			rebuild()
		end)
	end
	refreshTabs()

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
			if it and it.Rarity == "Common" then
				table.insert(uids, e.Uid)
				selected[e.Uid] = nil
			end
		end
		if #uids > 0 then
			sellRequest:FireServer(uids)
		end
	end)

	close.Activated:Connect(function()
		UIKit.popOut(panel, function()
			gui.Enabled = false
		end)
	end)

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
