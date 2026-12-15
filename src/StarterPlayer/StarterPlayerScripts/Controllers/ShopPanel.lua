-- ShopPanel (Phase 18): SHOP menu panel with "Passes" and "Items" tabs. Also exposes ShopPanel.Buy for other UI.
-- Build(gui) -> { Frame, Refresh } like the other menu panels.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local MarketplaceService = game:GetService("MarketplaceService")

local Monetization = require(ReplicatedStorage.Shared.Data.Monetization)
local UIKit = require(script.Parent.UIKit)
local PanelKit = require(script.Parent.PanelKit)

local ShopPanel = {}
local player = Players.LocalPlayer

local ENTRY_ICONS = {
	QuickRoll = "FireRate", DoubleCash = "Coin", ExtraSlots = "Bag",
	TraitRerolls5 = "Reroll", TraitRerolls20 = "Reroll", Revive = "Revive", LuckPotion = "Potion", LuckPotion3 = "Potion",
}

local function sorted(map)
	local list = {}
	for key, e in pairs(map) do
		list[#list + 1] = { Key = key, Entry = e }
	end
	table.sort(list, function(a, b) return (a.Entry.Order or 99) < (b.Entry.Order or 99) end)
	return list
end

local function isStudio()
	local rs = ReplicatedStorage:FindFirstChild("RunState")
	return rs ~= nil and rs:GetAttribute("IsStudio") == true
end

-- kind = "Pass" | "Product". Returns ok, message (message only for TEST grants).
function ShopPanel.Buy(kind, key, entry)
	if entry.Id and entry.Id ~= 0 then
		if kind == "Pass" then
			MarketplaceService:PromptGamePassPurchase(player, entry.Id)
		else
			MarketplaceService:PromptProductPurchase(player, entry.Id)
		end
		return true
	end
	local remote = ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("MonetizationRequest")
	local ok, success, msg = pcall(function() return remote:InvokeServer("TestGrant", key) end)
	if not ok then return false, "Error" end
	return success, msg
end

-- Button text/colour for an entry: BUY / OWNED / TEST / Coming soon.
function ShopPanel.ButtonState(kind, key, entry)
	if kind == "Pass" and player:GetAttribute("Pass_" .. key) then
		return "OWNED", UIKit.T.Color.Neutral, false
	end
	if entry.Id and entry.Id ~= 0 then
		return "BUY " .. (entry.PriceLabel or ""), UIKit.T.Color.Gold, true
	end
	if isStudio() then
		return "TEST", UIKit.T.Color.Blue, true
	end
	return "Coming soon", UIKit.T.Color.Neutral, false
end

function ShopPanel.Build(gui)
	local frame, header, body = PanelKit.make(gui, "SHOP")
	local tab = "Passes"
	local tabButtons = {}
	for i, name in ipairs({ "Passes", "Items" }) do
		local b = UIKit.button(frame, {
			Position = UDim2.new(0, UIKit.T.Space.M + (i - 1) * 148, 0, PanelKit.TabsY),
			Size = UDim2.fromOffset(140, PanelKit.TabsH),
			Text = string.upper(name),
			Max = 18,
			Icon = name == "Passes" and "Pass" or "Gift",
			Tooltip = name == "Passes" and "Game passes: permanent perks" or "Items: potions, rerolls, revives",
		})
		tabButtons[name] = b
	end
	header.Visible = false
	body.Position = UDim2.new(0, UIKit.T.Space.M, 0, PanelKit.BodyBelowTabs)
	body.Size = UDim2.new(1, -UIKit.T.Space.M * 2 + 8, 1, -PanelKit.BodyBelowTabs - UIKit.T.Space.M)
	PanelKit.list(body)

	local cards = {}
	local revivesLabel
	local function addCard(kind, item, order)
		local e = item.Entry
		local r = PanelKit.row(body, 84, order)
		UIKit.icon(r, ENTRY_ICONS[item.Key] or (kind == "Pass" and "Pass" or "Gift"), {
			AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 6, 0.5, 0), Size = UDim2.fromOffset(56, 56), ZIndex = 3,
		})
		local nm = PanelKit.text(r, 0.03, 0.1, 0.6, 0.3, e.Name, UIKit.T.Color.Text, 20)
		nm.Position = UDim2.new(0, 72, 0.12, 0)
		local desc = PanelKit.text(r, 0.03, 0.44, 0.62, 0.3, e.Description or "", UIKit.T.Color.TextDim, 14)
		desc.FontFace = UIKit.Fonts.Body
		local ds = desc:FindFirstChildOfClass("UIStroke"); if ds then ds.Enabled = false end
		desc.Position = UDim2.new(0, 72, 0.46, 0)
		desc.Size = UDim2.new(0.7, -72, 0.36, 0)
		local btn = UIKit.button(r, {
			AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -8, 0.5, 0),
			Size = UDim2.new(0.25, 0, 0, 44), Max = 16,
		})
		local note
		if item.Key == "Revive" then
			note = PanelKit.text(r, 0.03, 0.72, 0.6, 0.24, "", UIKit.Green, 14)
			note.Position = UDim2.new(0, 68, 0.72, 0)
		end
		UIKit.tooltip(btn, e.Name .. ": " .. tostring(e.Description or ""))
		btn.Activated:Connect(function()
			local text, _, enabled = ShopPanel.ButtonState(kind, item.Key, e)
			if not enabled then return end
			task.spawn(function()
				local ok, msg = ShopPanel.Buy(kind, item.Key, e)
				if msg and msg ~= "" then
					PanelKit.flash(header, msg, ok, function() end)
				end
			end)
		end)
		cards[#cards + 1] = { Kind = kind, Key = item.Key, Entry = e, Button = btn, Row = r, Note = note }
	end

	local order = 0
	for _, it in ipairs(sorted(Monetization.GamePasses)) do order += 1; addCard("Pass", it, order) end
	for _, it in ipairs(sorted(Monetization.Products)) do order += 1; addCard("Product", it, 100 + order) end

	local function refresh()
		for name, b in pairs(tabButtons) do
			PanelKit.tabStyle(b, name == tab)
		end
		for _, c in ipairs(cards) do
			c.Row.Visible = (c.Kind == "Pass") == (tab == "Passes")
			local text, color = ShopPanel.ButtonState(c.Kind, c.Key, c.Entry)
			PanelKit.setButton(c.Button, text, color)
			if c.Note then
				c.Note.Text = "You have " .. tostring(tonumber(player:GetAttribute("Revives")) or 0)
			end
		end
	end
	for name, b in pairs(tabButtons) do
		b.Activated:Connect(function() tab = name; refresh() end)
	end
	-- HUD featured offer: show the right tab, scroll to the entry and highlight it
	ShopPanel.Focus = function(kind, key)
		tab = kind == "Pass" and "Passes" or "Items"
		refresh()
		for _, c in ipairs(cards) do
			if c.Key == key and c.Kind == kind then
				task.delay(0.05, function()
					local y = c.Row.AbsolutePosition.Y - body.AbsolutePosition.Y + body.CanvasPosition.Y
					body.CanvasPosition = Vector2.new(0, math.max(0, y - 6))
					UIKit.punch(c.Row, 1.06, 0.4)
					local st = c.Row:FindFirstChildOfClass("UIStroke")
					if st then
						local oldColor, oldT = st.Color, st.Thickness
						st.Color, st.Thickness = UIKit.Yellow, 3
						task.delay(1.6, function() st.Color, st.Thickness = oldColor, oldT end)
					end
				end)
			end
		end
	end
	player.AttributeChanged:Connect(function()
		if frame.Visible then refresh() end
	end)
	refresh()
	return { Frame = frame, Refresh = refresh }
end

return ShopPanel
