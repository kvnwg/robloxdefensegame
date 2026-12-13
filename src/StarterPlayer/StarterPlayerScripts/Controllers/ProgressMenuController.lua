-- Phase 6/7 menu: always-visible Cash pill plus DICE / UPGRADES / INDEX / SPIN buttons that open one panel at a time.
local Players = game:GetService("Players")

local UIKit = require(script.Parent.UIKit)
local ProfileController = require(script.Parent.ProfileController)
local NumberFormat = require(game:GetService("ReplicatedStorage").Shared.Util.NumberFormat)

local ProgressMenuController = {}

function ProgressMenuController:Start()
	local gui = UIKit.gui("ProgressUI")

	local pill = UIKit.panel(gui, {
		Name = "CashPill",
		Position = UDim2.new(0, 8, 0, 6),
		Size = UDim2.fromOffset(140, 34),
	})
	local cashLabel = UIKit.label(pill, {
		Size = UDim2.new(1, -12, 1, -6),
		Position = UDim2.fromOffset(6, 3),
		TextColor3 = UIKit.Yellow,
		Max = 22,
	})
	local function refreshCash()
		cashLabel.Text = "\u{1F4B5} " .. NumberFormat.Short(ProfileController.Cash())
	end

	local column = UIKit.new("Frame", {
		Name = "Menu",
		BackgroundTransparency = 1,
		Position = UDim2.new(0, 8, 0, 46),
		Size = UDim2.fromOffset(100, 250),
	}, gui)
	UIKit.new("UIListLayout", { Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder }, column)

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
		{ Name = "Dice", Text = "DICE", Module = "DicePanel", Color = UIKit.Yellow },
		{ Name = "Upgrades", Text = "UPGRADES", Module = "UpgradesPanel", Color = UIKit.Green },
		{ Name = "Index", Text = "INDEX", Module = "IndexPanel", Color = Color3.fromRGB(110, 190, 255) },
		{ Name = "Spin", Text = "SPIN", Module = "SpinPanel", Color = Color3.fromRGB(235, 130, 200) },
		{ Name = "Shop", Text = "SHOP", Module = "ShopPanel", Color = Color3.fromRGB(255, 150, 70) },
		{ Name = "Rebirth", Text = "REBIRTH", Module = "RebirthPanel", Color = Color3.fromRGB(200, 120, 255) },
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
		local b = UIKit.button(column, {
			Size = UDim2.new(1, 0, 0, 36),
			Text = d.Text,
			BackgroundColor3 = d.Color,
			LayoutOrder = i,
			Max = 20,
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
