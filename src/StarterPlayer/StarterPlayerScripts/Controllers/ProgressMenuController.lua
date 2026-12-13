-- Left menu rail (top-left, under the Roblox top bar): Cash pill, then a 2-column grid of icon tiles
-- (DICE / UPGRADES / INDEX / SPIN / SHOP / REBIRTH / SETTINGS) that open one panel at a time.
-- The rail scales down on small screens (UIKit.hudScale); PotionController adds its button below.
local Players = game:GetService("Players")

local UIKit = require(script.Parent.UIKit)
local ProfileController = require(script.Parent.ProfileController)
local NumberFormat = require(game:GetService("ReplicatedStorage").Shared.Util.NumberFormat)

local ProgressMenuController = {}

local TILE = 58
local GAP = 4

function ProgressMenuController:Start()
	local gui = UIKit.gui("ProgressUI")

	local rail = UIKit.new("Frame", {
		Name = "LeftRail",
		BackgroundTransparency = 1,
		Position = UDim2.new(0, 8, 0, 6),
		Size = UDim2.fromOffset(TILE * 2 + GAP, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
	}, gui)
	UIKit.new("UIListLayout", { Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder }, rail)
	local railScale = UIKit.new("UIScale", { Name = "RailScale" }, rail)
	local function fit()
		railScale.Scale = UIKit.hudScale()
	end
	workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(fit)
	fit()

	local pill, cashLabel = UIKit.chip(rail, "Cash", {
		Name = "CashPill", Size = UDim2.new(1, 0, 0, 36), LayoutOrder = 1,
	}, UIKit.Yellow)
	UIKit.tooltip(pill, "Cash: permanent money from waves and checkpoints. Spend it on dice and upgrades.")
	local function refreshCash()
		UIKit.numberTo(cashLabel, ProfileController.Cash(), NumberFormat.Short, { Punch = pill })
	end

	local grid = UIKit.new("Frame", {
		Name = "Menu",
		BackgroundTransparency = 1,
		Size = UDim2.new(1, 0, 0, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		LayoutOrder = 2,
	}, rail)
	UIKit.new("UIGridLayout", {
		CellSize = UDim2.fromOffset(TILE, TILE), CellPadding = UDim2.fromOffset(GAP, GAP),
		SortOrder = Enum.SortOrder.LayoutOrder,
	}, grid)

	local panels = {}
	local function open(name)
		local target = panels[name]
		local wasOpen = target.Frame.Visible
		for _, p in pairs(panels) do
			p.Frame.Visible = false
		end
		if not wasOpen then
			target.Refresh()
			target.Frame.Visible = true
		end
	end

	local defs = {
		{ Name = "Dice", Text = "DICE", Module = "DicePanel", Color = UIKit.Yellow, Icon = "Dice",
			Tip = "Dice Shop: buy and equip dice for more Luck" },
		{ Name = "Upgrades", Text = "UPGRADE", Module = "UpgradesPanel", Color = UIKit.Green, Icon = "Upgrades",
			Tip = "Upgrade tree: permanent Luck, Cash, roll speed, storage and starting Coins" },
		{ Name = "Index", Text = "INDEX", Module = "IndexPanel", Color = UIKit.Blue, Icon = "Index",
			Tip = "Item Index: everything you have rolled. Complete sections for Luck boosts" },
		{ Name = "Spin", Text = "SPIN", Module = "SpinPanel", Color = UIKit.Pink, Icon = "Spin",
			Tip = "Lucky Spin: one free spin every day" },
		{ Name = "Shop", Text = "SHOP", Module = "ShopPanel", Color = UIKit.Orange, Icon = "Shop",
			Tip = "Shop: game passes and items" },
		{ Name = "Rebirth", Text = "REBIRTH", Module = "RebirthPanel", Color = UIKit.Purple, Icon = "Rebirth",
			Tip = "Rebirth: reset Cash, dice and upgrades for a permanent Luck and Cash bonus" },
		{ Name = "Settings", Text = "SETTINGS", Module = "SettingsPanel", Color = UIKit.Grey, Icon = "Settings",
			Tip = "Settings: music and sound volume, reveal skipping" },
	}
	for i, d in ipairs(defs) do
		local ok, built = pcall(function()
			return require(script.Parent[d.Module]).Build(gui)
		end)
		if ok then
			panels[d.Name] = built
		else
			warn("[ProgressMenu] failed to build " .. d.Module .. ": " .. tostring(built))
		end
		local b = UIKit.tile(grid, {
			Name = "Tile_" .. d.Name,
			Icon = d.Icon,
			Label = d.Text,
			BackgroundColor3 = d.Color,
			LayoutOrder = i,
			Tooltip = d.Tip,
		})
		b.Activated:Connect(function()
			if panels[d.Name] then open(d.Name) end
		end)
	end

	Players.LocalPlayer:GetAttributeChangedSignal("Cash"):Connect(refreshCash)
	ProfileController.Changed:Connect(refreshCash)
	refreshCash()
end

return ProgressMenuController
