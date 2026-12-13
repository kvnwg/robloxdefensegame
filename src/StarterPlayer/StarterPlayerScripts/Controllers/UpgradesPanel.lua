-- Upgrades panel: permanent upgrade tree bought with Cash (server decides via ShopRequest).
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local UIKit = require(script.Parent.UIKit)
local PanelKit = require(script.Parent.PanelKit)
local ProfileController = require(script.Parent.ProfileController)
local UpgradeTree = require(ReplicatedStorage.Shared.Data.UpgradeTree)
local NumberFormat = require(ReplicatedStorage.Shared.Util.NumberFormat)

local UpgradesPanel = {}

local NODE_ICONS = { Luck = "Luck", Money = "Cash", RollSpeed = "FireRate", Storage = "Bag", StartingCoins = "Coin" }

function UpgradesPanel.Build(gui)
	local frame, header, body = PanelKit.make(gui, "UPGRADES")
	PanelKit.list(body)
	local shop = ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("ShopRequest")
	local rows = {}
	local busy = false
	local refresh

	local function nextCost(n, level)
		local ok, cost = pcall(UpgradeTree.CostFor, n.Id, level + 1)
		return ok and tonumber(cost) or nil
	end

	local function act(n)
		if busy then return end
		local level = (ProfileController.Get().Upgrades or {})[n.Id] or 0
		local cost = level < n.MaxLevel and nextCost(n, level)
		if not cost then return end
		if ProfileController.Cash() < cost then
			PanelKit.flash(header, "Not enough Cash", false, refresh)
			return
		end
		busy = true
		local okCall, ok, msg = pcall(function()
			return shop:InvokeServer("BuyUpgrade", n.Id)
		end)
		busy = false
		if okCall and msg and msg ~= "" then
			PanelKit.flash(header, msg, ok == true, refresh)
		elseif not okCall then
			PanelKit.flash(header, "Something went wrong", false, refresh)
		end
	end

	for i, n in ipairs(UpgradeTree.List) do
		local row = PanelKit.row(body, 72, i)
		UIKit.icon(row, NODE_ICONS[n.Id] or "Upgrades", {
			AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 6, 0.5, 0), Size = UDim2.fromOffset(48, 48), ZIndex = 3,
		})
		PanelKit.text(row, 0.03, 0.06, 0.48, 0.42, n.Name, UIKit.Yellow, 22).Position = UDim2.new(0, 60, 0.06, 0)
		local desc = PanelKit.text(row, 0.03, 0.5, 0.48, 0.38, n.Description or "", UIKit.Muted, 15)
		desc.Position = UDim2.new(0, 60, 0.5, 0)
		desc.Size = UDim2.new(0.52, -60, 0.38, 0)
		local lvl = PanelKit.text(row, 0.52, 0.08, 0.2, 0.4, "", UIKit.White, 18, Enum.TextXAlignment.Center)
		local cost = PanelKit.text(row, 0.52, 0.52, 0.2, 0.38, "", UIKit.Yellow, 16, Enum.TextXAlignment.Center)
		local btn = UIKit.button(row, {
			Position = UDim2.fromScale(0.74, 0.15),
			Size = UDim2.fromScale(0.24, 0.7),
			Max = 20,
			Tooltip = n.Name .. ": " .. tostring(n.Description or ""),
		})
		btn.Activated:Connect(function()
			act(n)
		end)
		rows[n.Id] = { lvl = lvl, cost = cost, btn = btn, node = n }
	end

	refresh = function()
		local p = ProfileController.Get()
		local cash = ProfileController.Cash()
		header.TextColor3 = UIKit.White
		UIKit.numberTo(header, cash, function(v) return "Cash: " .. NumberFormat.Short(v) end)
		for id, r in pairs(rows) do
			local n = r.node
			local level = (p.Upgrades or {})[id] or 0
			r.lvl.Text = string.format("Lv %d / %d", level, n.MaxLevel)
			if level >= n.MaxLevel then
				r.cost.Text = "MAX"
				PanelKit.setButton(r.btn, "MAXED", UIKit.Grey, false)
			else
				local c = nextCost(n, level)
				r.cost.Text = c and (NumberFormat.Short(c) .. " Cash") or "?"
				PanelKit.setButton(r.btn, "BUY", (c and cash >= c) and UIKit.Green or UIKit.Grey, "Upgrades")
			end
		end
	end

	ProfileController.Changed:Connect(function()
		if frame.Visible then refresh() end
	end)
	Players.LocalPlayer:GetAttributeChangedSignal("Cash"):Connect(function()
		if frame.Visible then refresh() end
	end)
	return { Frame = frame, Refresh = refresh }
end

return UpgradesPanel
