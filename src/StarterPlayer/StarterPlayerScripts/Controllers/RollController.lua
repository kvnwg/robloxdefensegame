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

	-- Row 1: coins + luck
	local stats = UIKit.panel(bar, { Name = "Stats", Size = UDim2.new(1, 0, 0, 34), LayoutOrder = 1 })
	local coinsLabel = UIKit.label(stats, {
		Name = "Coins", Position = UDim2.new(0, 8, 0, 3), Size = UDim2.new(0.5, -12, 1, -6),
		TextColor3 = UIKit.Yellow, TextXAlignment = Enum.TextXAlignment.Left, Max = 22,
	})
	local luckLabel = UIKit.label(stats, {
		Name = "Luck", Position = UDim2.new(0.5, 4, 0, 3), Size = UDim2.new(0.5, -12, 1, -6),
		TextColor3 = UIKit.Green, TextXAlignment = Enum.TextXAlignment.Right, Max = 22,
	})

	-- Row 2: chain badge
	local badge = UIKit.new("Frame", {
		Name = "ChainBadge", Size = UDim2.new(1, 0, 0, 28), LayoutOrder = 2,
		BackgroundColor3 = Color3.fromRGB(90, 60, 10), Visible = false,
	}, bar)
	UIKit.corner(badge, 10)
	local badgeStroke = UIKit.stroke(badge, 3, UIKit.Yellow)
	local badgeText = UIKit.label(badge, {
		Size = UDim2.new(1, -10, 1, -4), Position = UDim2.new(0, 5, 0, 2),
		TextColor3 = UIKit.Yellow, Max = 20,
	})

	-- Row 3: auto roll indicator
	local auto = UIKit.new("Frame", {
		Name = "AutoBar", Size = UDim2.new(1, 0, 0, 26), LayoutOrder = 3,
		BackgroundColor3 = Color3.fromRGB(40, 90, 70), Visible = false,
	}, bar)
	UIKit.corner(auto, 10)
	UIKit.stroke(auto, 3)
	local autoText = UIKit.label(auto, {
		Size = UDim2.new(1, -10, 1, -4), Position = UDim2.new(0, 5, 0, 2), Max = 18,
	})

	-- Row 4: roll / bag / build / odds
	local main = UIKit.new("Frame", {
		Name = "Main", Size = UDim2.new(1, 0, 0, 68), LayoutOrder = 4, BackgroundTransparency = 1,
	}, bar)
	local rollBtn = UIKit.button(main, {
		Name = "RollButton", Size = UDim2.new(0.4, 0, 1, 0), Position = UDim2.new(0, 0, 0, 0),
	})
	UIKit.label(rollBtn, {
		Name = "Title", Text = "ROLL", Position = UDim2.new(0, 6, 0, 3), Size = UDim2.new(1, -12, 0.58, 0), Max = 34,
	})
	local costLabel = UIKit.label(rollBtn, {
		Name = "Cost", Position = UDim2.new(0, 6, 0.6, 0), Size = UDim2.new(1, -12, 0.34, 0), Max = 20,
	})

	local bagBtn = UIKit.button(main, {
		Name = "BagButton", Size = UDim2.new(0.18, 0, 1, 0), Position = UDim2.new(0.42, 0, 0, 0),
		BackgroundColor3 = Color3.fromRGB(95, 140, 235),
	})
	UIKit.label(bagBtn, { Text = "🎒", Position = UDim2.new(0, 4, 0, 3), Size = UDim2.new(1, -8, 0.5, 0), Max = 26 })
	local bagCount = UIKit.label(bagBtn, { Position = UDim2.new(0, 4, 0.5, 0), Size = UDim2.new(1, -8, 0.42, 0), Max = 16 })

	local oddsBtn = UIKit.button(main, {
		Name = "OddsButton", Size = UDim2.new(0.18, 0, 1, 0), Position = UDim2.new(0.82, 0, 0, 0),
		BackgroundColor3 = Color3.fromRGB(170, 110, 235),
	})
	UIKit.label(oddsBtn, { Text = "🎲", Position = UDim2.new(0, 4, 0, 3), Size = UDim2.new(1, -8, 0.5, 0), Max = 26 })
	UIKit.label(oddsBtn, { Text = "Odds", Position = UDim2.new(0, 4, 0.5, 0), Size = UDim2.new(1, -8, 0.42, 0), Max = 16 })

	-- BUILD: opens the build tray (BuildController; hotkey B)
	local buildBtn = UIKit.button(main, {
		Name = "BuildButton", Size = UDim2.new(0.18, 0, 1, 0), Position = UDim2.new(0.62, 0, 0, 0),
		BackgroundColor3 = Color3.fromRGB(235, 160, 70),
	})
	UIKit.label(buildBtn, { Text = "🔨", Position = UDim2.new(0, 4, 0, 3), Size = UDim2.new(1, -8, 0.5, 0), Max = 26 })
	UIKit.label(buildBtn, { Text = "Build", Position = UDim2.new(0, 4, 0.5, 0), Size = UDim2.new(1, -8, 0.42, 0), Max = 16 })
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

		coinsLabel.Text = "💰 " .. NumberFormat.Short(num("Coins"))
		luckLabel.Text = "🍀 x" .. NumberFormat.Short(num("Luck", 1))
		if num("FreeRolls") > 0 then
			costLabel.Text = "FREE (" .. NumberFormat.Commas(num("FreeRolls")) .. ")"
		else
			costLabel.Text = "💰 " .. NumberFormat.Short(num("RollCost", 1))
		end
		bagCount.Text = NumberFormat.Commas(num("InventoryCount")) .. "/" .. NumberFormat.Commas(num("InventoryMax"))

		local chain = num("LuckChain", 1)
		badge.Visible = chain > 1
		badgeText.Text = "🔥 Chain x" .. NumberFormat.Short(chain) .. " → next roll"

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
		badgeStroke.Transparency = 0.15 + 0.35 * (0.5 + 0.5 * math.sin(os.clock() * 6))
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
