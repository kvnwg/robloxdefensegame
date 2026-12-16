-- ShopOdds: the ODDS view of a paid random item in the SHOP (Roblox's paid random items rules: every outcome and
-- its numerical odds, as percentages that add up to 100, before purchase; for a luck boost, the odds now and with
-- it, from the player's live Luck). Opened by the ODDS buttons in ShopPanel. Numbers: Shared.Util.RollOdds.
-- No Start(): ShopPanel builds it into the SHOP gui.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Monetization = require(ReplicatedStorage.Shared.Data.Monetization)
local Worlds = require(ReplicatedStorage.Shared.Data.Worlds)
local ItemCatalog = require(ReplicatedStorage.Shared.Util.ItemCatalog)
local RollOdds = require(ReplicatedStorage.Shared.Util.RollOdds)
local NumberFormat = require(ReplicatedStorage.Shared.Util.NumberFormat)
local UIKit = require(script.Parent.UIKit)
local PanelKit = require(script.Parent.PanelKit)
local RarityText = require(script.Parent.RarityText)

local ShopOdds = {}
local player = Players.LocalPlayer
local INK = Color3.fromRGB(12, 12, 14)
local ROW_H = 26
local DISCLAIMER = "Probabilities are rounded; the shown values may not add up to exactly 100%."

local overlay, window, titleLabel, list, layoutOrder

local function stroked(l, thick)
	local st = l:FindFirstChild("TextStroke")
	if st then st.Color = INK; st.Thickness = thick or 1.6; st.Transparency = 0 end
	return l
end

local function luckNow()
	return math.max(1, tonumber(player:GetAttribute("Luck")) or 1)
end

-- the world whose items a roll can give: the run's, else the first world
local function worldNow()
	local rs = ReplicatedStorage:FindFirstChild("RunState")
	local order = rs and rs:GetAttribute("Mode") == "Run" and tonumber(rs:GetAttribute("WorldOrder")) or 1
	local name = "Grasslands"
	for _, w in ipairs(Worlds.List) do
		if w.Order == order then name = w.Name or name end
	end
	return order, name
end

local function nextOrder()
	layoutOrder += 1
	return layoutOrder
end

local function textRow(text, opts)
	opts = opts or {}
	local l = stroked(UIKit.label(list, {
		Name = "Note", Text = text, TextWrapped = true, TextXAlignment = Enum.TextXAlignment.Left,
		Size = UDim2.new(1, 0, 0, 0), Max = opts.Max or 14, Body = opts.Body ~= false,
		TextColor3 = opts.Color or Color3.fromRGB(220, 220, 230), LayoutOrder = nextOrder(), ZIndex = 54,
	}), 1.4)
	l.TextScaled = false
	l.TextSize = opts.Max or 14
	l.AutomaticSize = Enum.AutomaticSize.Y -- as tall as its text, on any screen
	UIKit.new("UIPadding", { PaddingTop = UDim.new(0, 3), PaddingBottom = UDim.new(0, 3) }, l)
	return l
end

-- one line: a name (tier colours for a tier) and one or two percentages
local UP, DOWN, SAME = Color3.fromRGB(120, 230, 120), Color3.fromRGB(255, 130, 120), Color3.fromRGB(170, 170, 186)
local function oddsRow(name, tierId, a, b, headerRow, bColor)
	local row = UIKit.new("Frame", {
		Name = "Row", Size = UDim2.new(1, 0, 0, ROW_H), BackgroundColor3 = Color3.fromRGB(44, 44, 54),
		BackgroundTransparency = headerRow and 1 or (layoutOrder % 2 == 0 and 0.2 or 0.55), LayoutOrder = nextOrder(), ZIndex = 53,
	}, list)
	UIKit.new("UICorner", { CornerRadius = UDim.new(0, 6) }, row)
	local cols = b and 2 or 1
	local nameW = cols == 2 and 0.46 or 0.6
	local n = stroked(UIKit.label(row, {
		Name = "Name", Text = name, TextXAlignment = Enum.TextXAlignment.Left, Position = UDim2.fromOffset(8, 0),
		Size = UDim2.new(nameW, -8, 1, 0), Max = 15, ZIndex = 54,
		TextColor3 = headerRow and Color3.fromRGB(170, 170, 186) or Color3.new(1, 1, 1),
	}), 1.6)
	if tierId then RarityText.Apply(n, tierId) end
	local function cell(text, i)
		local w = (1 - nameW) / cols
		local c = stroked(UIKit.label(row, {
			Name = "P" .. i, Text = text, TextXAlignment = Enum.TextXAlignment.Right,
			Position = UDim2.new(nameW + w * (i - 1), 0, 0, 0), Size = UDim2.new(w, -8, 1, 0), Max = 15, ZIndex = 54,
			TextColor3 = headerRow and SAME or (i == 2 and (bColor or UP) or Color3.new(1, 1, 1)),
		}), 1.6)
		return c
	end
	cell(a, 1)
	if b then cell(b, 2) end
	return row
end

local function clear()
	for _, c in ipairs(list:GetChildren()) do
		if c:IsA("GuiObject") then c:Destroy() end
	end
	layoutOrder = 0
end

-- every outcome of one normal roll at two Lucks (b may be nil)
local function normalTable(pool, luckA, luckB, headA, headB)
	local A = RollOdds.NormalRoll(pool, luckA)
	local B = luckB and RollOdds.NormalRoll(pool, luckB) or nil
	textRow("A Luck badge gives no item: it multiplies your next roll's Luck (badges in a row multiply).", { Max = 13 })
	oddsRow("Result", nil, headA, headB, true)
	for i, o in ipairs(A) do
		-- a Luck badge multiplies the Luck of your next roll (D2); the rest are item tiers
		local label = o.Kind == "Badge" and ("Luck badge x" .. NumberFormat.Commas(o.Multiplier)) or o.Id
		-- "With it": green where the chance goes up, red where it goes down, grey where it stays
		local bColor = nil
		if B then
			local pb = B[i].P
			bColor = pb > o.P * (1 + 1e-6) and UP or (pb < o.P * (1 - 1e-6) and DOWN or SAME)
		end
		oddsRow(label, o.Kind ~= "Badge" and o.Id or nil, RollOdds.Percent(o.P), B and RollOdds.Percent(B[i].P) or nil, false, bColor)
	end
end

local function mutationTable()
	textRow("Every item also gets a mutation, or none:", { Max = 13 })
	for _, m in ipairs(RollOdds.MutationProbs()) do
		oddsRow(m.Name, nil, RollOdds.Percent(m.P))
	end
end

local function fill(key, entry)
	clear()
	local kind = entry.Random
	local luck = luckNow()
	local order, worldName = worldNow()
	local pool = ItemCatalog.PoolForWorld(order)
	local luckText = "x" .. NumberFormat.Short(luck)
	titleLabel.Text = "Odds: " .. tostring(entry.Name)
	if kind == "Jackpot" then
		local tier = entry.Grant and entry.Grant.Tier or "Jackpot"
		local J = Monetization.Jackpots[tier]
		local mult = J and J.Mult or 1000
		local jl = luck * mult
		textRow(("One spin = one roll that always gives an item (never a Luck badge), with your Luck x%s: Luck %s becomes x%s. The chance of each tier, in %s:")
			:format(NumberFormat.Commas(mult), luckText, NumberFormat.Short(jl), worldName))
		oddsRow("Tier", nil, "Chance", nil, true)
		for _, t in ipairs(RollOdds.TierProbs(pool, jl)) do
			oddsRow(t.Id, t.Id, RollOdds.Percent(t.P))
		end
		mutationTable()
	elseif kind == "Luck" or kind == "Double" then
		local owned = player:GetAttribute("Pass_" .. key) == true
		local f = entry.OddsLuck or 1
		local what = kind == "Double"
			and "Every roll that lands an item gives two items, each with these odds; VIP adds x1.5 Luck (solo runs)."
			or ("Multiplies your Luck by %s%s (solo runs)."):format(tostring(f), entry.Grant and entry.Grant.Kind == "Potion" and " for 15 minutes" or "")
		if owned then
			textRow(("%s You own it: it's in your Luck (%s). One roll in %s:"):format(what, luckText, worldName))
			normalTable(pool, luck, nil, "Now")
		else
			textRow(("%s One roll in %s, now (Luck %s) and with it (Luck x%s):"):format(what, worldName, luckText, NumberFormat.Short(luck * f)))
			normalTable(pool, luck, luck * f, "Now", "With it")
		end
		mutationTable()
	elseif kind == "Trait" then
		textRow("A Trait Reroll gives the item a new random trait from its list (it can land the same one again):")
		for _, cat in ipairs({ "Turret", "Structure", "Barracks" }) do -- (barracks roll from their own list: Data.Traits)
			oddsRow(cat == "Barracks" and "Barracks" or (cat .. "s"), nil, "Chance", nil, true)
			for _, t in ipairs(RollOdds.TraitProbs(cat)) do
				oddsRow(t.Name .. "  " .. t.Description, nil, RollOdds.Percent(t.P))
			end
		end
	end
	textRow(DISCLAIMER, { Max = 12, Color = Color3.fromRGB(160, 160, 176) })
end

local function build(gui)
	overlay = UIKit.new("TextButton", {
		Name = "OddsOverlay", Text = "", AutoButtonColor = false, Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.new(0, 0, 0),
		BackgroundTransparency = 0.45, Visible = false, ZIndex = 50,
	}, gui)
	window = UIKit.new("Frame", {
		Name = "OddsWindow", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.new(0.86, 0, 0.94, 0),
		BackgroundColor3 = UIKit.T.Color.Panel or Color3.fromRGB(34, 34, 42), ZIndex = 51, Active = true,
	}, overlay)
	UIKit.new("UISizeConstraint", { MaxSize = Vector2.new(520, 470) }, window)
	UIKit.new("UICorner", { CornerRadius = UDim.new(0, 12) }, window)
	UIKit.new("UIStroke", { Thickness = 3, Color = INK }, window)
	local _, title, close = PanelKit.header(window, { Title = "Odds", Icon = "Odds", Color = "Odds", Height = 46, ZIndex = 52,
		OnClose = function() ShopOdds.Hide() end })
	titleLabel = title
	list = UIKit.new("ScrollingFrame", {
		Name = "List", Position = UDim2.fromOffset(12, 54), Size = UDim2.new(1, -18, 1, -62), BackgroundTransparency = 1,
		BorderSizePixel = 0, ScrollBarThickness = 6, ScrollBarImageColor3 = Color3.fromRGB(120, 120, 134),
		AutomaticCanvasSize = Enum.AutomaticSize.Y, CanvasSize = UDim2.new(), ZIndex = 52,
	}, window)
	UIKit.new("UIListLayout", { Padding = UDim.new(0, 3), SortOrder = Enum.SortOrder.LayoutOrder }, list)
	UIKit.new("UIPadding", { PaddingRight = UDim.new(0, 8), PaddingBottom = UDim.new(0, 6) }, list)
	overlay.Activated:Connect(function() ShopOdds.Hide() end)
	if close then close.ZIndex = 56 end
end

function ShopOdds.Show(gui, key, entry)
	if not overlay or overlay.Parent ~= gui then build(gui) end
	fill(key, entry)
	list.CanvasPosition = Vector2.zero
	overlay.Visible = true
	local sc = window:FindFirstChildOfClass("UIScale") or UIKit.new("UIScale", {}, window)
	UIKit.centerPivot(window)
	sc.Scale = 0.85
	TweenService:Create(sc, TweenInfo.new(0.2, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
end

function ShopOdds.Hide()
	if overlay then overlay.Visible = false end
end

-- "ODDS" pill for a card (a descriptive word, as the rules ask; not a bare (i) icon)
function ShopOdds.Button(parent, gui, key, entry, props)
	local b = UIKit.button(parent, {
		Name = "Odds", Text = "ODDS", BackgroundColor3 = Color3.fromRGB(36, 150, 214), Max = 13,
		Size = (props and props.Size) or UDim2.fromOffset(52, 22), ZIndex = (props and props.ZIndex) or 8,
		AnchorPoint = (props and props.AnchorPoint) or Vector2.new(1, 0), Position = (props and props.Position) or UDim2.new(1, -6, 0, 6),
	})
	b.Activated:Connect(function() ShopOdds.Show(gui, key, entry) end)
	return b
end

return ShopOdds
