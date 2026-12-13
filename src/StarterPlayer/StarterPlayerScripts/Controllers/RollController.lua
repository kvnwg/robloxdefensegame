local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local NumberFormat = require(ReplicatedStorage.Shared.Util.NumberFormat)
local UIKit = require(script.Parent.UIKit)

local RollController = {}

function RollController:Start()
	local player = Players.LocalPlayer
	local runState = ReplicatedStorage:WaitForChild("RunState")
	local remotes = ReplicatedStorage:WaitForChild("Remotes")
	local rollRequest = remotes:WaitForChild("RollRequest")
	local gui = UIKit.gui("RollUI")

	local function num(name, default)
		return tonumber(player:GetAttribute(name)) or default or 0
	end

	-- Bar: bottom-center, between the corner zones.
	local bar = UIKit.new("Frame", {
		Name = "Bar",
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.new(0.5, 0, 1, -12),
		Size = UDim2.new(0.46, 0, 0, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		BackgroundTransparency = 1,
		Visible = false,
	}, gui)
	UIKit.new("UISizeConstraint", { MinSize = Vector2.new(260, 0), MaxSize = Vector2.new(440, 9999) }, bar)
	UIKit.new("UIListLayout", {
		SortOrder = Enum.SortOrder.LayoutOrder,
		Padding = UDim.new(0, 6),
		VerticalAlignment = Enum.VerticalAlignment.Bottom,
	}, bar)

	-- Row 1: coins + luck chips
	local stats = UIKit.new("Frame", { Name = "Stats", Size = UDim2.new(1, 0, 0, 36), LayoutOrder = 1, BackgroundTransparency = 1 }, bar)
	local coinChip, coinsLabel = UIKit.chip(stats, "Coin", {
		Name = "Coins", Size = UDim2.new(0.5, -3, 1, 0), BackgroundColor3 = UIKit.Panel, BackgroundTransparency = 0,
	}, UIKit.Yellow)
	local luckChip, luckLabel = UIKit.chip(stats, "Luck", {
		Name = "Luck", AnchorPoint = Vector2.new(1, 0), Position = UDim2.fromScale(1, 0), Size = UDim2.new(0.5, -3, 1, 0),
		BackgroundColor3 = UIKit.Panel, BackgroundTransparency = 0,
	}, UIKit.Green)
	UIKit.tooltip(coinChip, "Coins: earned from kills and waves this run. Spend them on rolls. Reset every run.")
	UIKit.tooltip(luckChip, function()
		local chain = num("LuckChain", 1)
		return "Total Luck: dice x upgrades x rebirths x Index x potions."
			.. (chain > 1 and (" Chain x" .. NumberFormat.Short(chain) .. " applies to your next roll.") or "")
	end)

	-- Row 2: chain badge
	local badge = UIKit.new("Frame", {
		Name = "ChainBadge", Size = UDim2.new(1, 0, 0, 32), LayoutOrder = 2,
		BackgroundColor3 = Color3.fromRGB(120, 64, 12), Visible = false,
	}, bar)
	UIKit.corner(badge, 10)
	local badgeStroke = UIKit.stroke(badge, 3, UIKit.Yellow)
	UIKit.gradient(badge, Color3.fromRGB(170, 140, 120))
	local chainIcon = UIKit.icon(badge, "Chain", {
		AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 4, 0.5, 0), Size = UDim2.fromOffset(28, 28),
	})
	local badgeText = UIKit.label(badge, {
		Size = UDim2.new(1, -44, 1, -4), Position = UDim2.new(0, 36, 0, 2),
		TextColor3 = UIKit.Yellow, Max = 20,
	})
	UIKit.tooltip(badge, "Luck chain: multipliers stack and apply to your next roll. Landing an item resets it.")

	-- Row 3: auto roll indicator
	local auto = UIKit.new("Frame", {
		Name = "AutoBar", Size = UDim2.new(1, 0, 0, 28), LayoutOrder = 3,
		BackgroundColor3 = Color3.fromRGB(34, 120, 88), Visible = false,
	}, bar)
	UIKit.corner(auto, 10)
	UIKit.stroke(auto, 3)
	UIKit.gradient(auto, Color3.fromRGB(170, 175, 185))
	UIKit.icon(auto, "Auto", {
		AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 4, 0.5, 0), Size = UDim2.fromOffset(26, 26),
	})
	local autoText = UIKit.label(auto, {
		Size = UDim2.new(1, -44, 1, -4), Position = UDim2.new(0, 34, 0, 2), Max = 18,
	})

	-- Row 4: roll / bag / build / odds
	local main = UIKit.new("Frame", {
		Name = "Main", Size = UDim2.new(1, 0, 0, 68), LayoutOrder = 4, BackgroundTransparency = 1,
	}, bar)
	local rollBtn = UIKit.button(main, {
		Name = "RollButton", Size = UDim2.new(0.4, 0, 1, 0), Position = UDim2.new(0, 0, 0, 0),
		Tooltip = "Roll for a random turret, structure or weapon (or a Luck multiplier)",
	})
	UIKit.icon(rollBtn, "Roll", {
		Name = "RollIcon", AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 4, 0.5, 0),
		Size = UDim2.new(0.72, 0, 0.72, 0), SizeConstraint = Enum.SizeConstraint.RelativeYY,
	})
	UIKit.label(rollBtn, {
		Name = "Title", Text = "ROLL", Position = UDim2.new(0.3, 0, 0, 3), Size = UDim2.new(0.7, -6, 0.58, 0), Max = 34,
	})
	local costLabel = UIKit.label(rollBtn, {
		Name = "Cost", Position = UDim2.new(0.3, 0, 0.6, 0), Size = UDim2.new(0.7, -6, 0.34, 0), Max = 20,
	})

	local bagBtn, bagCount = UIKit.tile(main, {
		Name = "BagButton", Size = UDim2.new(0.18, 0, 1, 0), Position = UDim2.new(0.42, 0, 0, 0),
		BackgroundColor3 = UIKit.Blue, Icon = "Bag", Label = "0/0",
		Tooltip = "Bag: your rolled items. Sell, place or equip them.",
	})

	local oddsBtn = UIKit.tile(main, {
		Name = "OddsButton", Size = UDim2.new(0.18, 0, 1, 0), Position = UDim2.new(0.82, 0, 0, 0),
		BackgroundColor3 = UIKit.Purple, Icon = "Odds", Label = "ODDS",
		Tooltip = "Odds: every item's chance at your current Luck",
	})

	-- BUILD: opens the build tray (BuildController; hotkey B)
	local buildBtn = UIKit.tile(main, {
		Name = "BuildButton", Size = UDim2.new(0.18, 0, 1, 0), Position = UDim2.new(0.62, 0, 0, 0),
		BackgroundColor3 = UIKit.Orange, Icon = "Build", Label = "BUILD",
		Tooltip = "Build: place turrets and structures from your bag (B)",
	})
	buildBtn.Activated:Connect(function()
		require(script.Parent.BuildController).ToggleTray()
	end)

	local function revealing()
		return os.clock() < (gui:GetAttribute("RevealUntil") or 0)
	end

	local function canRoll()
		return (num("FreeRolls") > 0 or num("Coins") >= num("RollCost", 1)) and not revealing()
	end

	local function refresh()
		local state = runState:GetAttribute("State")
		-- gui.Enabled is false while build mode / the build tray is open (BuildUI); the buttons other
		-- controllers pin to the bar (UPGRADES, AUTO) follow bar.Visible.
		bar.Visible = (state == "Intermission" or state == "Wave") and runState:GetAttribute("Mode") ~= "Lobby" and gui.Enabled

		coinsLabel.Text = NumberFormat.Short(num("Coins"))
		luckLabel.Text = "x" .. NumberFormat.Short(num("Luck", 1))
		if num("FreeRolls") > 0 then
			costLabel.Text = "FREE (" .. NumberFormat.Commas(num("FreeRolls")) .. ")"
		else
			costLabel.Text = NumberFormat.Short(num("RollCost", 1)) .. " Coins"
		end
		bagCount.Text = NumberFormat.Commas(num("InventoryCount")) .. "/" .. NumberFormat.Commas(num("InventoryMax"))

		local chain = num("LuckChain", 1)
		badge.Visible = chain > 1
		badgeText.Text = "CHAIN x" .. NumberFormat.Short(chain) .. "  next roll"
		chainIcon.Image = UIKit.iconImage(chain >= 100 and "ChainHot" or "Chain")

		local ok = canRoll()
		rollBtn.BackgroundColor3 = ok and UIKit.Green or UIKit.Grey
	end

	local function tick()
		refresh()
		local left = num("AutoRollUntil") - workspace:GetServerTimeNow()
		auto.Visible = left > 0
		if left > 0 then
			autoText.Text = "AUTO ROLL " .. math.ceil(left) .. "s"
		end
	end

	for _, name in ipairs({ "Coins", "Luck", "LuckChain", "RollCost", "InventoryCount", "InventoryMax", "AutoRollUntil", "FreeRolls" }) do
		player:GetAttributeChangedSignal(name):Connect(tick)
	end
	runState:GetAttributeChangedSignal("State"):Connect(tick)
	gui:GetAttributeChangedSignal("RevealUntil"):Connect(tick)
	gui:GetPropertyChangedSignal("Enabled"):Connect(tick)

	local acc = 0
	RunService.Heartbeat:Connect(function(dt)
		acc += dt
		if badge.Visible then
			local p = 0.5 + 0.5 * math.sin(os.clock() * 6)
			badgeStroke.Transparency = 0.15 + 0.35 * p
			chainIcon.Rotation = 8 * math.sin(os.clock() * 9)
		end
		if acc >= 0.2 then
			acc = 0
			tick()
		end
	end)

	rollBtn.Activated:Connect(function()
		if canRoll() then
			rollRequest:FireServer()
			require(script.Parent.AudioController).Play("RollWhoosh")
		end
	end)

	local function toggle(name, other)
		local pg = player:WaitForChild("PlayerGui")
		local target, otherGui = pg:WaitForChild(name), pg:WaitForChild(other)
		target.Enabled = not target.Enabled
		if target.Enabled then
			otherGui.Enabled = false
		end
	end
	bagBtn.Activated:Connect(function()
		toggle("InventoryUI", "OddsUI")
	end)
	oddsBtn.Activated:Connect(function()
		toggle("OddsUI", "InventoryUI")
	end)

	tick()
end

return RollController
