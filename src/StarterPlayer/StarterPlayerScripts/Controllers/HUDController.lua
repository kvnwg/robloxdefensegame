-- HUD (top-center): a stack with the wave/Core card, the boss bar and (WeatherController) the hazard
-- pill. Card: world name + day/night icon, WAVE N with a sword icon (skull crown + red on boss waves),
-- Core health bar with icon, enemies alive and the next-wave countdown. Scales with UIKit.hudScale.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local NumberFormat = require(ReplicatedStorage.Shared.Util.NumberFormat)
local UIKit = require(script.Parent.UIKit)

local HUDController = {}

local CARD_W, CARD_H = 380, 96

local function healthColor(f)
	if f > 0.5 then
		return Color3.fromRGB(255, 214, 60):Lerp(Color3.fromRGB(90, 220, 90), (f - 0.5) * 2)
	end
	return Color3.fromRGB(235, 60, 60):Lerp(Color3.fromRGB(255, 214, 60), f * 2)
end

function HUDController:Start()
	local runState = ReplicatedStorage:WaitForChild("RunState")
	local gui = Players.LocalPlayer:WaitForChild("PlayerGui"):WaitForChild("HUD")
	local top = gui:WaitForChild("TopPanel")
	local boss = gui:WaitForChild("BossBar")

	---------------------------------------------------------------- stack
	local stack = UIKit.new("Frame", {
		Name = "TopStack", AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 6),
		Size = UDim2.fromOffset(CARD_W, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1,
	}, gui)
	UIKit.new("UIListLayout", {
		Padding = UDim.new(0, 8), SortOrder = Enum.SortOrder.LayoutOrder,
		HorizontalAlignment = Enum.HorizontalAlignment.Center,
	}, stack)
	local scale = UIKit.new("UIScale", { Name = "HudScale" }, stack)
	local function fit()
		local vp = workspace.CurrentCamera.ViewportSize
		-- phones: keep the card narrow enough to clear the Roblox top-bar buttons
		scale.Scale = math.min(UIKit.hudScale(vp), (vp.X * 0.46) / CARD_W)
	end
	workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(fit)
	fit()

	---------------------------------------------------------------- card
	top:ClearAllChildren()
	top.Parent = stack
	top.LayoutOrder = 1
	top.AnchorPoint = Vector2.new(0, 0)
	top.Position = UDim2.new()
	top.Size = UDim2.fromOffset(CARD_W, CARD_H)
	top.BackgroundColor3 = UIKit.Panel
	top.BackgroundTransparency = 0.05
	top.BorderSizePixel = 0
	UIKit.corner(top, 14)
	local topStroke = UIKit.stroke(top, 3)
	UIKit.gradient(top, Color3.fromRGB(150, 145, 175))

	local worldLabel = UIKit.label(top, {
		Name = "WorldLabel", Position = UDim2.new(0, 12, 0, 4), Size = UDim2.new(0.5, -12, 0, 18),
		TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = UIKit.Muted, Max = 15,
	})
	local sunIcon = UIKit.icon(top, "Sun", {
		Name = "SunIcon", AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -8, 0, 3), Size = UDim2.fromOffset(22, 22),
	})
	UIKit.tooltip(sunIcon, function()
		return runState:GetAttribute("IsNight") and "Night: enemies are stronger" or "Day"
	end)
	local countdown = UIKit.label(top, {
		Name = "CountdownLabel", AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -34, 0, 4),
		Size = UDim2.new(0.42, 0, 0, 18), TextXAlignment = Enum.TextXAlignment.Right, TextColor3 = UIKit.Yellow, Max = 15,
	})

	-- WAVE row (center)
	local waveRow = UIKit.new("Frame", {
		Name = "WaveRow", AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 20),
		Size = UDim2.new(1, -24, 0, 34), BackgroundTransparency = 1,
	}, top)
	local waveIcon = UIKit.icon(waveRow, "Wave", {
		Name = "WaveIcon", AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(0.5, -58, 0.5, 0), Size = UDim2.fromOffset(32, 32),
	})
	local waveLabel = UIKit.label(waveRow, {
		Name = "WaveLabel", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.new(0, 120, 1, 0), Max = 30, Text = "WAVE 0",
	})
	local bossTag = UIKit.label(waveRow, {
		Name = "BossTag", AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0.5, 62, 0.5, 0),
		Size = UDim2.fromOffset(56, 22), Text = "BOSS", TextColor3 = UIKit.White, Max = 16,
		BackgroundColor3 = UIKit.Red, BackgroundTransparency = 0, Visible = false,
	})
	UIKit.corner(bossTag, 6)
	UIKit.tooltip(waveRow, function()
		local w = tonumber(runState:GetAttribute("Wave")) or 0
		local nextBoss = math.ceil(math.max(w, 1) / 10) * 10
		return "Wave " .. w .. ". A boss comes every 10 waves (next: wave " .. nextBoss .. ")"
	end)

	-- Core bar
	local coreIcon = UIKit.icon(top, "Core", {
		Name = "CoreIcon", Position = UDim2.new(0, 8, 0, 54), Size = UDim2.fromOffset(26, 26), ZIndex = 3,
	})
	local barBack, barFill, barText = UIKit.bar(top, {
		Name = "BarBack", Position = UDim2.new(0, 30, 0, 57), Size = UDim2.new(1, -40, 0, 20),
	}, UIKit.Green)
	UIKit.tooltip(coreIcon, "Core health. If it reaches 0 the run is over.")
	UIKit.tooltip(barBack, "Core health. If it reaches 0 the run is over.")

	-- bottom line: enemies
	local enemyIcon = UIKit.icon(top, "Enemies", {
		Name = "EnemyIcon", Position = UDim2.new(0, 12, 1, -17), Size = UDim2.fromOffset(15, 15),
	})
	local enemies = UIKit.label(top, {
		Name = "EnemiesLabel", Position = UDim2.new(0, 30, 1, -17), Size = UDim2.new(0.5, -30, 0, 15),
		TextXAlignment = Enum.TextXAlignment.Left, Max = 14, TextColor3 = UIKit.Muted,
	})
	UIKit.tooltip(enemyIcon, "Enemies alive")

	---------------------------------------------------------------- boss bar
	boss:ClearAllChildren()
	boss.Parent = stack
	boss.LayoutOrder = 2
	boss.AnchorPoint = Vector2.new(0, 0)
	boss.Position = UDim2.new()
	boss.Size = UDim2.fromOffset(CARD_W, 44)
	boss.BackgroundColor3 = Color3.fromRGB(70, 22, 34)
	boss.BorderSizePixel = 0
	UIKit.corner(boss, 12)
	UIKit.stroke(boss, 3, Color3.fromRGB(30, 6, 12))
	UIKit.gradient(boss, Color3.fromRGB(160, 140, 150))
	UIKit.icon(boss, "Boss", {
		Name = "BossIcon", AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 4, 0.5, 0), Size = UDim2.fromOffset(38, 38),
	})
	local bossName = UIKit.label(boss, {
		Name = "BossName", Position = UDim2.new(0, 46, 0, 2), Size = UDim2.new(1, -54, 0, 18),
		TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = Color3.fromRGB(255, 170, 170), Max = 16,
	})
	local bossBack, bossFill = UIKit.bar(boss, {
		Name = "BarBack", Position = UDim2.new(0, 46, 0, 22), Size = UDim2.new(1, -54, 0, 16),
	}, Color3.fromRGB(235, 60, 70))
	boss.Visible = false

	---------------------------------------------------------------- logic
	local function num(name)
		return tonumber(runState:GetAttribute(name)) or 0
	end

	local lastBossWave = false
	local function refresh()
		local state = runState:GetAttribute("State") or "Idle"
		local lobby = runState:GetAttribute("Mode") == "Lobby" and state == "Idle"
		local active = (state == "Intermission" or state == "Wave") and not lobby
		top.Visible = not lobby and (active or state == "GameOver" or state == "Cleared")

		worldLabel.Text = tostring(runState:GetAttribute("WorldName") or "")
		local wave = num("Wave")
		waveLabel.Text = "WAVE " .. NumberFormat.Commas(wave)
		local bossName0 = runState:GetAttribute("BossName") or ""
		local bossWave = (bossName0 ~= "" and active) or (wave > 0 and wave % 10 == 0 and state == "Wave")
		bossTag.Visible = bossWave
		waveIcon.Image = UIKit.iconImage(bossWave and "Boss" or "Wave")
		waveLabel.TextColor3 = bossWave and Color3.fromRGB(255, 120, 120) or UIKit.White
		topStroke.Color = bossWave and Color3.fromRGB(120, 10, 20) or UIKit.Stroke
		if bossWave and not lastBossWave then
			local sc = waveRow:FindFirstChild("Pulse") or UIKit.new("UIScale", { Name = "Pulse" }, waveRow)
			sc.Scale = 1.25
			TweenService:Create(sc, TweenInfo.new(0.4, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
		end
		lastBossWave = bossWave

		local hp, maxHp = num("CoreHealth"), math.max(1, num("CoreMaxHealth"))
		local f = math.clamp(hp / maxHp, 0, 1)
		barFill.Size = UDim2.new(f, 0, 1, 0)
		barFill.BackgroundColor3 = healthColor(f)
		barText.Text = NumberFormat.Commas(math.ceil(hp)) .. " / " .. NumberFormat.Commas(maxHp)

		enemies.Text = NumberFormat.Commas(num("EnemiesAlive")) .. " enemies"
		local night = runState:GetAttribute("IsNight") == true
		sunIcon.Image = UIKit.iconImage(night and "Moon" or "Sun")

		boss.Visible = bossName0 ~= "" and active
		if boss.Visible then
			local bm = math.max(1, num("BossMaxHealth"))
			local bf = math.clamp(num("BossHealth") / bm, 0, 1)
			bossName.Text = bossName0 .. "  " .. NumberFormat.Short(math.ceil(num("BossHealth"))) .. " / " .. NumberFormat.Short(bm)
			bossFill.Size = UDim2.new(bf, 0, 1, 0)
		end
	end

	local function updateCountdown()
		local at = num("NextWaveAt")
		if runState:GetAttribute("State") == "Intermission" and at > 0 then
			local left = math.max(0, math.ceil(at - workspace:GetServerTimeNow()))
			countdown.Text = "Next wave " .. left .. "s"
		else
			countdown.Text = ""
		end
	end

	for _, name in ipairs({ "Mode", "State", "Wave", "WorldName", "CoreHealth", "CoreMaxHealth", "EnemiesAlive", "IsNight", "BossName", "BossHealth", "BossMaxHealth" }) do
		runState:GetAttributeChangedSignal(name):Connect(refresh)
	end

	refresh()
	local acc = 0
	RunService.Heartbeat:Connect(function(dt)
		acc += dt
		if acc >= 0.2 then
			acc = 0
			updateCountdown()
		end
	end)
	updateCountdown()
end

return HUDController
