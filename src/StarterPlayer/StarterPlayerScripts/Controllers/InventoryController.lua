local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local NumberFormat = require(ReplicatedStorage.Shared.Util.NumberFormat)
local ItemCatalog = require(ReplicatedStorage.Shared.Util.ItemCatalog)
local UIKit = require(script.Parent.UIKit)
local BuildController = require(script.Parent.BuildController)

-- Inventory panel: tabs, item cards (tap to select for selling), sell buttons, and a PLACE button
-- on turret/structure cards that closes the panel and starts build mode (BuildController).

local InventoryController = {}

local TABS = {
	{ Label = "All", Category = nil, Icon = "Bag" },
	{ Label = "Turrets", Category = "Turret", Icon = "Turret" },
	{ Label = "Structures", Category = "Structure", Icon = "Structure" },
	{ Label = "Weapons", Category = "Weapon", Icon = "Weapon" },
}

function InventoryController:Start()
	local player = Players.LocalPlayer
	local remotes = ReplicatedStorage:WaitForChild("Remotes")
	local inventoryUpdate = remotes:WaitForChild("InventoryUpdate")
	local sellRequest = remotes:WaitForChild("SellRequest")
	local gui = UIKit.gui("InventoryUI")

	local items = {}
	local selected = {}
	local filter = nil
	local dirty = true

	-- Panel
	local panel = UIKit.panel(gui, {
		Name = "Panel", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0.5, 0),
		Size = UDim2.new(0.82, 0, 0.8, 0),
	})
	UIKit.new("UISizeConstraint", { MinSize = Vector2.new(280, 220), MaxSize = Vector2.new(680, 480) }, panel)
	panel.Active = true
	UIKit.shadow(panel, 7, 16)
	UIKit.autoPop(panel, gui)

	UIKit.icon(panel, "Bag", { Position = UDim2.new(0, 10, 0, 5), Size = UDim2.fromOffset(36, 36) })
	local title = UIKit.label(panel, {
		Text = "Inventory", Position = UDim2.new(0, 52, 0, 6), Size = UDim2.new(1, -268, 0, 36),
		TextColor3 = UIKit.Yellow, TextXAlignment = Enum.TextXAlignment.Left, Max = 30,
	})
	-- Trait Reroll count (also shows the reroll result for a few seconds)
	local rerollLabel = UIKit.label(panel, {
		Name = "Rerolls", AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -62, 0, 6), Size = UDim2.new(0, 160, 0, 36),
		TextColor3 = Color3.fromRGB(200, 150, 255), TextXAlignment = Enum.TextXAlignment.Right, Max = 20,
	})
	UIKit.tooltip(rerollLabel, "Trait Rerolls: give an item a new random trait (button on each card)")
	local rerollToken = 0
	local function rerollCount()
		return tonumber(player:GetAttribute("TraitRerolls")) or 0
	end
	local function refreshRerolls()
		rerollToken += 1
		rerollLabel.TextColor3 = Color3.fromRGB(200, 150, 255)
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
	local close = UIKit.button(panel, {
		Name = "Close", Text = "\u{2715}", AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -6, 0, 4),
		Size = UDim2.new(0, 44, 0, 44), BackgroundColor3 = UIKit.Red, Max = 24, Tooltip = "Close",
	})

	-- Tabs
	local tabs = UIKit.new("Frame", {
		Name = "Tabs", Position = UDim2.new(0, 10, 0, 46), Size = UDim2.new(1, -20, 0, 40), BackgroundTransparency = 1,
	}, panel)
	UIKit.new("UIListLayout", {
		FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder,
	}, tabs)
	local tabButtons = {}

	-- Grid
	local scroll = UIKit.new("ScrollingFrame", {
		Name = "Grid", Position = UDim2.new(0, 10, 0, 130), Size = UDim2.new(1, -20, 1, -194),
		BackgroundColor3 = UIKit.Dark, BackgroundTransparency = 0.5, BorderSizePixel = 0,
		ScrollBarThickness = 8, CanvasSize = UDim2.new(0, 0, 0, 0), AutomaticCanvasSize = Enum.AutomaticSize.Y,
		ScrollingDirection = Enum.ScrollingDirection.Y,
	}, panel)
	UIKit.corner(scroll, 10)
	UIKit.new("UIPadding", {
		PaddingTop = UDim.new(0, 6), PaddingLeft = UDim.new(0, 6), PaddingRight = UDim.new(0, 6), PaddingBottom = UDim.new(0, 6),
	}, scroll)
	UIKit.new("UIGridLayout", {
		CellSize = UDim2.new(0, 150, 0, 104), CellPadding = UDim2.new(0, 8, 0, 8), SortOrder = Enum.SortOrder.LayoutOrder,
	}, scroll)
	-- Equipped weapons strip (Tools with a Uid attribute in Backpack/Character) with UNEQUIP buttons
	local equipStrip = UIKit.new("Frame", {
		Name = "Equipped", Position = UDim2.new(0, 10, 0, 90), Size = UDim2.new(1, -20, 0, 34), BackgroundTransparency = 1,
	}, panel)
	UIKit.new("UIListLayout", {
		FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder,
	}, equipStrip)
	local function refreshEquipped()
		for _, c in ipairs(equipStrip:GetChildren()) do
			if c:IsA("GuiObject") then
				c:Destroy()
			end
		end
		local tools = {}
		for _, holder in ipairs({ player:FindFirstChild("Backpack"), player.Character }) do
			if holder then
				for _, t in ipairs(holder:GetChildren()) do
					if t:IsA("Tool") and t:GetAttribute("Uid") then
						table.insert(tools, t)
					end
				end
			end
		end
		for i, t in ipairs(tools) do
			local it = ItemCatalog.ById[t:GetAttribute("ItemId")]
			local color = it and UIKit.tierColor(it.Rarity) or UIKit.Grey
			local chip = UIKit.new("Frame", {
				Name = "Chip", LayoutOrder = i, Size = UDim2.new(0.333, -4, 1, 0), BackgroundColor3 = UIKit.Dark:Lerp(color, 0.3),
			}, equipStrip)
			UIKit.corner(chip, 8)
			UIKit.stroke(chip, 2, color)
			if it then UIKit.rarityFrame(chip, it.Rarity) end
			UIKit.icon(chip, "Equip", {
				AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 3, 0.5, 0), Size = UDim2.fromOffset(24, 24),
			})
			UIKit.label(chip, {
				Text = it and it.Name or "Weapon", TextColor3 = color, Position = UDim2.new(0, 30, 0, 0),
				Size = UDim2.new(1, -70, 1, 0), Max = 15, TextXAlignment = Enum.TextXAlignment.Left,
			})
			local un = UIKit.button(chip, {
				Name = "Unequip", Text = "\u{2715}", AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -3, 0.5, 0),
				Size = UDim2.new(0, 36, 1, -4), BackgroundColor3 = UIKit.Red, Max = 16, Tooltip = "Unequip (back to the bag)",
			})
			un.Activated:Connect(function()
				remotes:WaitForChild("UnequipRequest"):FireServer(t:GetAttribute("Uid"))
			end)
		end
		if #tools == 0 then
			UIKit.label(equipStrip, { Text = "No weapons equipped", Size = UDim2.new(1, 0, 1, 0), Max = 15, TextColor3 = UIKit.Grey })
		end
	end
	local function watchHolder(holder)
		holder.ChildAdded:Connect(refreshEquipped)
		holder.ChildRemoved:Connect(refreshEquipped)
		refreshEquipped()
	end
	task.spawn(function()
		watchHolder(player:WaitForChild("Backpack"))
	end)
	local function watchChar(char)
		watchHolder(char)
		task.defer(function()
			watchHolder(player:WaitForChild("Backpack"))
		end)
	end
	if player.Character then
		watchHolder(player.Character)
	end
	player.CharacterAdded:Connect(watchChar)

	local emptyLabel = UIKit.label(panel, {
		Name = "Empty", Text = "Nothing here yet. Roll for items!", AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.new(0.5, 0, 0.5, 0), Size = UDim2.new(0.8, 0, 0, 40), Visible = false, Max = 20, ZIndex = 2,
	})

	-- Bottom bar
	local sellSel = UIKit.button(panel, {
		Name = "SellSelected", Position = UDim2.new(0, 10, 1, -58), Size = UDim2.new(0.58, -14, 0, 48), Max = 22,
		Icon = "Sell", Tooltip = "Tap item cards to select them, then sell them for Coins",
	})
	local sellCommon = UIKit.button(panel, {
		Name = "SellCommon", Text = "Sell all Common", Position = UDim2.new(0.58, 4, 1, -58), Size = UDim2.new(0.42, -14, 0, 48),
		BackgroundColor3 = UIKit.Orange, Max = 20, Icon = "Coin", Tooltip = "Sell every Common item in your bag",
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
		sellSel.BackgroundColor3 = count > 0 and UIKit.Green or UIKit.Grey
		title.Text = "Inventory " .. NumberFormat.Commas(tonumber(player:GetAttribute("InventoryCount")) or #items)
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
				BackgroundColor3 = UIKit.Dark:Lerp(tierColor, 0.25),
			}, scroll)
			UIKit.corner(card, 10)
			local rst = UIKit.new("UIStroke", { Thickness = 2, Color = tierColor, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, card)
			UIKit.rarityFrame(card, it.Rarity, { Stroke = rst })
			rst:SetAttribute("TierThickness", rst.Thickness)
			UIKit.gradient(card, Color3.fromRGB(170, 165, 195))
			UIKit.listIn(card, i)
			local traitTip = UIKit.traitDescription(e.Trait)
			UIKit.tooltip(card, it.Name .. " (" .. tostring(it.Rarity) .. ", 1 in " .. NumberFormat.Short(it.Chance or 0) .. ")"
				.. (traitTip and ("\nTrait: " .. traitTip) or "") .. "\nTap to select for selling")
			UIKit.label(card, {
				Text = it.Name, TextColor3 = tierColor, Position = UDim2.new(0, 6, 0, 3),
				Size = UDim2.new(1, rerollCount() > 0 and -74 or -12, 0, 26), Max = 20,
			})
			if rerollCount() > 0 then
				local rr = UIKit.button(card, {
					Name = "Reroll", Text = "Trait", AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -28, 0, 3),
					Size = UDim2.new(0, 62, 0, 28), BackgroundColor3 = UIKit.Purple, Max = 13, ZIndex = 3,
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
				Text = tostring(it.Rarity) .. " · " .. tostring(it.Category), Position = UDim2.new(0, 6, 0, 31),
				Size = UDim2.new(1, -12, 0, 16), Max = 13, TextColor3 = UIKit.Muted, Body = true,
			})
			local mutText, mutColor = UIKit.mutationInfo(e.Mutation)
			local traitText = UIKit.traitName(e.Trait)
			local tags = {}
			if mutText then
				table.insert(tags, { mutText, mutColor })
			end
			if traitText then
				table.insert(tags, { traitText, UIKit.Yellow })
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
				AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 28, 1, -8), Size = UDim2.new(1, (placeable or it.Category == "Weapon") and -104 or -34, 0, 20), Max = 16,
			})
			if it.Category == "Weapon" then
				local eqBtn = UIKit.button(card, {
					Name = "Equip", Text = "EQUIP", AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(1, -4, 1, -4),
					Size = UDim2.new(0, 72, 0, 32), Max = 14, ZIndex = 3, Icon = "Equip",
					Tooltip = "Equip to your hotbar",
				})
				eqBtn.Activated:Connect(function()
					remotes:WaitForChild("EquipRequest"):FireServer(e.Uid)
				end)
			end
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
			UIKit.label(card, {
				Name = "Check", Text = "✔", TextColor3 = UIKit.Green, Visible = false,
				AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -4, 0, 2), Size = UDim2.new(0, 22, 0, 22), Max = 20,
				ZIndex = 3,
			})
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
			tb.Button.BackgroundColor3 = tb.Category == filter and UIKit.Yellow or UIKit.Grey
		end
	end

	for i, tab in ipairs(TABS) do
		local b = UIKit.button(tabs, {
			Name = "Tab_" .. tab.Label, Text = tab.Label, LayoutOrder = i, Size = UDim2.new(0.25, -5, 1, 0), Max = 18,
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
