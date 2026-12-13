-- Item Index panel: tabs for Turrets / Structures / Weapons / Mutations / Traits / Rewards.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local UIKit = require(script.Parent.UIKit)
local PanelKit = require(script.Parent.PanelKit)
local ProfileController = require(script.Parent.ProfileController)
local Shared = ReplicatedStorage.Shared
local ItemCatalog = require(Shared.Util.ItemCatalog)
local Mutations = require(Shared.Data.Mutations)
local Traits = require(Shared.Data.Traits)
local IndexRewards = require(Shared.Data.IndexRewards)

local IndexPanel = {}

local TABS = {
	{ Id = "Turret", Label = "Turrets", Kind = "Items", Icon = "Turret" },
	{ Id = "Structure", Label = "Structures", Kind = "Items", Icon = "Structure" },
	{ Id = "Weapon", Label = "Weapons", Kind = "Items", Icon = "Weapon" },
	{ Id = "Mutations", Label = "Mutations", Kind = "Mutations", Icon = "Mutation" },
	{ Id = "Traits", Label = "Traits", Kind = "Traits", Icon = "Trait" },
	{ Id = "Rewards", Label = "Rewards", Kind = "Rewards", Icon = "Trophy" },
}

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

local function dim(c)
	return c:Lerp(UIKit.Dark, 0.65)
end

-- found/total for one reward entry.
local function progress(r, idx)
	local found, total = 0, 0
	local function count(list, seen, key)
		for _, e in ipairs(list) do
			total += 1
			if seen and seen[e.Id] then found += 1 end
		end
	end
	if r.Kind == "Category" then
		-- same rule as the server: world-exclusive items have their own sections
		local pool = {}
		for _, it in ipairs(itemsOf(r.Category)) do if it.World == nil then table.insert(pool, it) end end
		count(pool, idx.Items)
	elseif r.Kind == "Mutations" then
		count(Mutations.List, idx.Mutations)
	elseif r.Kind == "Traits" then
		count(Traits.List, idx.Traits)
	elseif r.Kind == "WorldExclusives" then
		local list = {}
		for _, it in ipairs(ItemCatalog.All) do
			if it.World == r.World then table.insert(list, it) end
		end
		count(list, idx.Items)
	end
	return found, total
end

function IndexPanel.Build(gui)
	local frame, header, body = PanelKit.make(gui, "ITEM INDEX")
	local current = TABS[1]
	local tabButtons = {}

	-- tab bar sits between header and body
	local bar = UIKit.new("Frame", {
		BackgroundTransparency = 1,
		Position = UDim2.fromScale(0.03, 0.19),
		Size = UDim2.new(0.94, 0, 0, 40),
	}, frame)
	UIKit.new("UIListLayout", {
		FillDirection = Enum.FillDirection.Horizontal,
		Padding = UDim.new(0, 4),
		SortOrder = Enum.SortOrder.LayoutOrder,
	}, bar)
	body.Position = UDim2.new(0.03, 0, 0.19, 46)
	body.Size = UDim2.new(0.94, 0, 0.78, -46)

	local grid = UIKit.new("UIGridLayout", {
		CellSize = UDim2.new(0.325, 0, 0, 56),
		CellPadding = UDim2.new(0.01, 0, 0, 6),
		SortOrder = Enum.SortOrder.LayoutOrder,
	}, body)
	UIKit.new("UIPadding", { PaddingRight = UDim.new(0, 12), PaddingTop = UDim.new(0, 2) }, body)

	local function cell(text, sub, color, order, tip, tier)
		local c = UIKit.new("Frame", { BackgroundColor3 = UIKit.Dark:Lerp(color, 0.12), BorderSizePixel = 0, LayoutOrder = order }, body)
		UIKit.corner(c, 10)
		UIKit.stroke(c, 2, color)
		if tier then UIKit.rarityFrame(c, tier) end
		UIKit.gradient(c, Color3.fromRGB(170, 165, 195))
		UIKit.listIn(c, order)
		if tip then
			UIKit.tooltip(c, tip)
		end
		PanelKit.text(c, 0.05, 0.06, 0.9, 0.55, text, color, 18, Enum.TextXAlignment.Center)
		PanelKit.text(c, 0.05, 0.6, 0.9, 0.34, sub, UIKit.White, 13, Enum.TextXAlignment.Center)
	end

	local function rewardRow(r, idx, order)
		local found, total = progress(r, idx)
		local claimed = idx.ClaimedRewards and idx.ClaimedRewards[r.Id]
		local row = PanelKit.row(body, 56, order)
		PanelKit.text(row, 0.03, 0.08, 0.55, 0.5, r.Name, UIKit.White, 18)
		PanelKit.text(row, 0.03, 0.58, 0.55, 0.34, string.format("%d / %d found", found, total), UIKit.Yellow, 14)
		local txt = claimed and "CLAIMED" or string.format("+%d%% Luck", math.floor((r.LuckBonus or 0) * 100 + 0.5))
		PanelKit.text(row, 0.6, 0.15, 0.37, 0.7, txt, claimed and UIKit.Green or (found >= total and total > 0 and UIKit.Yellow or UIKit.Grey), 20, Enum.TextXAlignment.Right)
	end

	local function render()
		local p = ProfileController.Get()
		local idx = p.Index or {}
		local saved = body.CanvasPosition
		for _, c in ipairs(body:GetChildren()) do
			if c:IsA("GuiObject") then c:Destroy() end
		end
		grid.Parent = (current.Kind ~= "Rewards") and body or nil
		local list = body:FindFirstChild("RewardList")
		if list then list:Destroy() end
		if current.Kind == "Rewards" then
			UIKit.new("UIListLayout", { Name = "RewardList", Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder }, body)
		end

		if current.Kind == "Items" then
			local list2 = itemsOf(current.Id)
			local found = 0
			for i, it in ipairs(list2) do
				local n = idx.Items and idx.Items[it.Id]
				local color = UIKit.tierColor(it.Rarity)
				if n and n > 0 then
					found += 1
					cell(it.Name, "x" .. n, color, i, it.Name .. " (" .. tostring(it.Rarity) .. "): rolled " .. n .. " times", it.Rarity)
				else
					cell("???", it.Rarity, dim(color), i, "Not found yet (" .. tostring(it.Rarity) .. ")")
				end
			end
			header.Text = string.format("Index Luck x%.2f    %s: %d / %d", p.IndexLuckMult or 1, current.Label, found, #list2)
		elseif current.Kind == "Mutations" or current.Kind == "Traits" then
			local src = current.Kind == "Mutations" and Mutations.List or Traits.List
			local seen = idx[current.Kind] or {}
			local found = 0
			for i, e in ipairs(src) do
				local n = seen[e.Id]
				if n and n > 0 then
					found += 1
					cell(e.Name, "x" .. n, e.Color or UIKit.White, i)
				else
					cell("???", "not found", dim(e.Color or UIKit.White), i)
				end
			end
			header.Text = string.format("Index Luck x%.2f    %s: %d / %d", p.IndexLuckMult or 1, current.Label, found, #src)
		else
			for i, r in ipairs(IndexRewards) do
				rewardRow(r, idx, i)
			end
			header.Text = string.format("Index Luck x%.2f", p.IndexLuckMult or 1)
		end
		body.CanvasPosition = saved
	end

	local function select(tab)
		current = tab
		for id, b in pairs(tabButtons) do
			b.BackgroundColor3 = (id == tab.Id) and UIKit.Yellow or UIKit.Grey
			b.Text = (id == tab.Id) and b:GetAttribute("Label") or ""
		end
		body.CanvasPosition = Vector2.zero
		render()
	end

	for i, t in ipairs(TABS) do
		-- the selected tab shows icon + label, the others icon only (fits phones)
		local b = UIKit.button(bar, {
			Size = UDim2.new(1 / #TABS, -4, 1, 0),
			Text = t.Label,
			LayoutOrder = i,
			BackgroundColor3 = UIKit.Grey,
			Max = 16,
			Icon = t.Icon,
			Tooltip = t.Label,
		})
		b:SetAttribute("Label", t.Label)
		b.Activated:Connect(function()
			select(t)
		end)
		tabButtons[t.Id] = b
	end

	local function refresh()
		select(current)
	end
	ProfileController.Changed:Connect(function()
		if frame.Visible then render() end
	end)
	return { Frame = frame, Refresh = refresh }
end

return IndexPanel
