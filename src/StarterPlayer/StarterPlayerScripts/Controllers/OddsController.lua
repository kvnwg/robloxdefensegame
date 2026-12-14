local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local NumberFormat = require(ReplicatedStorage.Shared.Util.NumberFormat)
local ItemCatalog = require(ReplicatedStorage.Shared.Util.ItemCatalog)
local GameConfig = require(ReplicatedStorage.Shared.Data.GameConfig)
local UIKit = require(script.Parent.UIKit)
local RarityText = require(script.Parent.RarityText)

local OddsController = {}

function OddsController:Start()
	local player = Players.LocalPlayer
	local runState = ReplicatedStorage:WaitForChild("RunState")
	local settingsRequest = ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("SettingsRequest")
	local gui = UIKit.gui("OddsUI")

	local options = (GameConfig.Reveal and GameConfig.Reveal.SkipOptions) or { 0, 100, 1000, 1e6 }

	local panel = UIKit.panel(gui, {
		Name = "Panel", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0.5, 0),
		Size = UDim2.new(0.82, 0, 0.8, 0),
	})
	UIKit.new("UISizeConstraint", { MinSize = Vector2.new(280, 220), MaxSize = Vector2.new(620, 480) }, panel)
	panel.Active = true
	UIKit.shadow(panel, 7, 16)
	UIKit.autoPop(panel, gui)
	UIKit.trackMenu(panel, gui)

	UIKit.icon(panel, "Odds", { Position = UDim2.new(0, 10, 0, 5), Size = UDim2.fromOffset(36, 36) })
	UIKit.label(panel, {
		Text = "ODDS", Position = UDim2.new(0, 52, 0, 6), Size = UDim2.new(1, -118, 0, 36),
		TextColor3 = UIKit.Yellow, TextXAlignment = Enum.TextXAlignment.Left, Max = 30,
	})
	local close = UIKit.button(panel, {
		Name = "Close", Text = "X", AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -6, 0, 4),
		Size = UDim2.new(0, 44, 0, 44), BackgroundColor3 = UIKit.Red, Max = 24, Tooltip = "Close",
	})

	-- Settings row
	local settings = UIKit.new("Frame", {
		Name = "Settings", Position = UDim2.new(0, 10, 0, 46), Size = UDim2.new(1, -20, 0, 48), BackgroundTransparency = 1,
	}, panel)
	UIKit.label(settings, {
		Text = "Skip animations below:", Size = UDim2.new(0.5, -4, 1, 0), TextXAlignment = Enum.TextXAlignment.Left, Max = 20,
	})
	local skipBtn = UIKit.button(settings, {
		Name = "SkipButton", Position = UDim2.new(0.5, 4, 0, 0), Size = UDim2.new(0.5, -4, 1, 0),
		BackgroundColor3 = UIKit.Purple, Max = 22, Icon = "Odds",
		Tooltip = "Pulls easier than these odds (for your Luck) skip the reveal animation",
	})

	local list = UIKit.new("ScrollingFrame", {
		Name = "List", Position = UDim2.new(0, 10, 0, 100), Size = UDim2.new(1, -20, 1, -110),
		BackgroundColor3 = UIKit.Dark, BackgroundTransparency = 0.5, BorderSizePixel = 0,
		ScrollBarThickness = 8, CanvasSize = UDim2.new(0, 0, 0, 0), AutomaticCanvasSize = Enum.AutomaticSize.Y,
	}, panel)
	UIKit.corner(list, 10)
	UIKit.new("UIListLayout", { SortOrder = Enum.SortOrder.LayoutOrder, Padding = UDim.new(0, 4) }, list)
	UIKit.new("UIPadding", {
		PaddingTop = UDim.new(0, 6), PaddingLeft = UDim.new(0, 6), PaddingRight = UDim.new(0, 10), PaddingBottom = UDim.new(0, 6),
	}, list)

	local rows = {} -- { item, oddsLabel }
	local builtFor = nil

	local function skipText(value)
		value = tonumber(value) or 0
		if value <= 0 then
			return "Off"
		end
		return NumberFormat.Odds(value)
	end

	local function currentIndex()
		local cur = tonumber(player:GetAttribute("SkipRevealBelow")) or 0
		local idx = 1
		for i, v in ipairs(options) do
			if v <= cur then
				idx = i
			end
		end
		return idx
	end

	local function refreshSkip()
		skipBtn.Text = skipText(player:GetAttribute("SkipRevealBelow"))
	end

	local function refreshOdds()
		local luck = (tonumber(player:GetAttribute("Luck")) or 1) * (tonumber(player:GetAttribute("LuckChain")) or 1)
		luck = math.max(luck, 1e-9)
		for _, row in ipairs(rows) do
			local ratio = row.Item.Chance / luck
			if ratio <= 1 then
				row.Label.Text = "guaranteed pool"
				row.Label.TextColor3 = UIKit.Green
			else
				row.Label.Text = NumberFormat.Odds(ratio)
				row.Label.TextColor3 = UIKit.Yellow
			end
		end
	end

	local function build()
		local world = tonumber(runState:GetAttribute("WorldOrder")) or 1
		if builtFor == world then
			refreshOdds()
			return
		end
		builtFor = world
		table.clear(rows)
		for _, c in ipairs(list:GetChildren()) do
			if c:IsA("Frame") then
				c:Destroy()
			end
		end
		local pool = {}
		for _, it in ipairs(ItemCatalog.PoolForWorld(world)) do
			table.insert(pool, it)
		end
		table.sort(pool, function(a, b)
			if a.Chance ~= b.Chance then
				return a.Chance > b.Chance
			end
			return a.Name < b.Name
		end)
		for i, it in ipairs(pool) do
			local color = UIKit.tierColor(it.Rarity)
			local row = UIKit.new("Frame", {
				Name = "Row_" .. it.Id, LayoutOrder = i, Size = UDim2.new(1, 0, 0, 34),
				BackgroundColor3 = UIKit.Dark:Lerp(color, 0.18),
			}, list)
			UIKit.corner(row, 8)
			local rst = UIKit.new("UIStroke", { Thickness = 1.5, Color = color:Lerp(UIKit.Dark, 0.4), ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, row)
			UIKit.rarityFrame(row, it.Rarity, { Stroke = rst })
			UIKit.icon(row, it.Category == "Turret" and "Turret" or "Structure", {
				AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 4, 0.5, 0), Size = UDim2.fromOffset(24, 24),
			})
			RarityText.Apply(UIKit.label(row, {
				Text = it.Name, TextColor3 = color, TextXAlignment = Enum.TextXAlignment.Left,
				Position = UDim2.new(0, 32, 0, 3), Size = UDim2.new(0.42, -32, 1, -6), Max = 18,
			}), it.Rarity)
			RarityText.Apply(UIKit.label(row, {
				Text = tostring(it.Rarity), TextColor3 = color,
				Position = UDim2.new(0.42, 0, 0, 3), Size = UDim2.new(0.22, 0, 1, -6), Max = 15,
			}), it.Rarity)
			local odds = UIKit.label(row, {
				TextXAlignment = Enum.TextXAlignment.Right,
				Position = UDim2.new(0.64, 0, 0, 3), Size = UDim2.new(0.36, -8, 1, -6), Max = 18,
			})
			table.insert(rows, { Item = it, Label = odds })
		end
		refreshOdds()
	end

	skipBtn.Activated:Connect(function()
		local nextValue = options[currentIndex() % #options + 1]
		skipBtn.Text = skipText(nextValue)
		settingsRequest:FireServer("SkipRevealBelow", nextValue)
	end)

	close.Activated:Connect(function()
		UIKit.popOut(panel, function()
			gui.Enabled = false
		end)
	end)

	for _, name in ipairs({ "Luck", "LuckChain" }) do
		player:GetAttributeChangedSignal(name):Connect(function()
			if gui.Enabled then
				refreshOdds()
			end
		end)
	end
	player:GetAttributeChangedSignal("SkipRevealBelow"):Connect(refreshSkip)
	gui:GetPropertyChangedSignal("Enabled"):Connect(function()
		if gui.Enabled then
			refreshSkip()
			build()
		end
	end)
	refreshSkip()
end

return OddsController
