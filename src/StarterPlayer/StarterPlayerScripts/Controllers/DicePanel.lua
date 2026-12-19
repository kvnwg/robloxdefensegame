-- Dice Shop panel: buy and equip dice with Coins (server decides via Remotes.ShopRequest). A die with Rebirths
-- above yours shows REBIRTH N instead of BUY (each rebirth unlocks the next group of dice, D20).
-- Before the first profile snapshot it shows a new player's dice: Data.Dice.Start equipped, the cheaper ones owned.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local UIKit = require(script.Parent.UIKit)
local PanelKit = require(script.Parent.PanelKit)
local ProfileController = require(script.Parent.ProfileController)
local Dice = require(ReplicatedStorage.Shared.Data.Dice)
local NumberFormat = require(ReplicatedStorage.Shared.Util.NumberFormat)

local DicePanel = {}
local START_OWNED = Dice.StartOwned() -- a new profile's dice (Wooden, Stone, Iron), until the snapshot comes

-- opts.Page: built as the Dice tab of the upgrade screen (ProgressMenuController, user request 2026-12-17)
function DicePanel.Build(gui, opts)
	local frame, header, body = PanelKit.make(gui, "DICE SHOP", nil, opts)
	PanelKit.list(body)
	local shop = ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("ShopRequest")
	local rows = {}
	local prices = {} -- [die id] = { Coin, Text }
	local busy = false
	local refresh

	local function act(d)
		local p = ProfileController.Get()
		local owned = (p.OwnedDice or START_OWNED)[d.Id] or d.Price == 0
		if busy then return end
		local need = d.Rebirths or 0
		if not owned and (p.Rebirths or 0) < need then
			PanelKit.flash(header, ("Unlocks at %d rebirth%s"):format(need, need == 1 and "" or "s"), false, refresh)
			return
		end
		if not owned and ProfileController.Coins() < d.Price then
			PanelKit.flash(header, "Not enough Coins", false, refresh)
			return
		end
		busy = true
		local okCall, ok, msg = pcall(function()
			return shop:InvokeServer(owned and "EquipDie" or "BuyDie", d.Id)
		end)
		busy = false
		if okCall and msg and msg ~= "" then
			PanelKit.flash(header, msg, ok == true, refresh)
		elseif not okCall then
			PanelKit.flash(header, "Something went wrong", false, refresh)
		end
	end

	for _, d in ipairs(Dice.List) do
		local row = PanelKit.row(body, 64, d.Order)
		local tier = UIKit.tierColor(d.Rarity)
		row:FindFirstChildOfClass("UIStroke").Color = tier:Lerp(UIKit.Dark, 0.35)
		UIKit.icon(row, "Dice", {
			AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 6, 0.5, 0), Size = UDim2.fromOffset(44, 44), ZIndex = 3,
		})
		PanelKit.text(row, 0.03, 0.08, 0.42, 0.5, d.Name, tier, 24).Position = UDim2.new(0.03, 46, 0.08, 0)
		PanelKit.text(row, 0.03, 0.56, 0.42, 0.34, "x" .. NumberFormat.Short(d.Luck) .. " Luck", UIKit.Green, 16).Position = UDim2.new(0.03, 46, 0.56, 0)
		local coin = UIKit.icon(row, "Coin", {
			AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0.46, 0, 0.5, 0), Size = UDim2.fromOffset(26, 26), ZIndex = 3,
			Visible = d.Price ~= 0,
		})
		local price = PanelKit.text(row, 0.46, 0.2, 0.26, 0.6, d.Price == 0 and "FREE" or NumberFormat.Short(d.Price), UIKit.Yellow, 20)
		price.Position = UDim2.new(0.46, d.Price == 0 and 0 or 30, 0.2, 0)
		-- dice you own show OWNED instead of a price (a new player owns Wooden, Stone and Iron: their prices read as if
		-- they still cost something, 2026-12-18)
		prices[d.Id] = { Coin = coin, Text = price }
		local btn = UIKit.button(row, {
			Position = UDim2.fromScale(0.72, 0.15),
			Size = UDim2.fromScale(0.26, 0.7),
			Max = 20,
			Tooltip = d.Name .. ": x" .. NumberFormat.Short(d.Luck) .. " Luck",
		})
		btn.Activated:Connect(function()
			act(d)
		end)
		rows[d.Id] = btn
	end

	refresh = function()
		local p = ProfileController.Get()
		local cash = ProfileController.Coins()
		local equipped = p.EquippedDie or Dice.Start
		local die = Dice.ById[equipped]
		header.TextColor3 = UIKit.White
		header.Text = string.format("Die: %s   Total Luck: x%s", die and die.Name or equipped, NumberFormat.Short(tonumber(Players.LocalPlayer:GetAttribute("Luck")) or (die and die.Luck) or 1))
		for _, d in ipairs(Dice.List) do
			local btn = rows[d.Id]
			local owned = (p.OwnedDice or START_OWNED)[d.Id] or d.Price == 0
			local pr = prices[d.Id]
			if pr then
				if pr.Coin then
					pr.Coin.Visible = not owned and d.Price ~= 0
				end
				pr.Text.Text = owned and "OWNED" or (d.Price == 0 and "FREE" or NumberFormat.Short(d.Price))
				pr.Text.TextColor3 = owned and UIKit.T.Color.TextDim or UIKit.Yellow
				pr.Text.Position = UDim2.new(0.46, (owned or d.Price == 0) and 0 or 30, 0.2, 0)
			end
			btn.AutoButtonColor = true
			if d.Id == equipped then
				PanelKit.setButton(btn, "EQUIPPED", UIKit.Grey, false)
				btn.AutoButtonColor = false
			elseif owned then
				PanelKit.setButton(btn, "EQUIP", UIKit.T.Color.Blue, "Equip")
			elseif (p.Rebirths or 0) < (d.Rebirths or 0) then
				PanelKit.setButton(btn, "REBIRTH " .. d.Rebirths, UIKit.Grey, "Lock")
			elseif cash >= d.Price then
				PanelKit.setButton(btn, "BUY", UIKit.Green, "Coin")
			else
				PanelKit.setButton(btn, "BUY", UIKit.Grey, "Lock")
			end
		end
	end

	ProfileController.Changed:Connect(function()
		if frame.Visible then refresh() end
	end)
	Players.LocalPlayer:GetAttributeChangedSignal("Coins"):Connect(function()
		if frame.Visible then refresh() end
	end)
	Players.LocalPlayer:GetAttributeChangedSignal("Luck"):Connect(function()
		if frame.Visible then refresh() end
	end)
	return { Frame = frame, Refresh = refresh }
end

return DicePanel
