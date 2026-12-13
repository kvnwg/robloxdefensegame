local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local NumberFormat = require(ReplicatedStorage.Shared.Util.NumberFormat)

local HUDController = {}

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
	local bar = top.BarBack.BarFill

	local function num(name)
		return tonumber(runState:GetAttribute(name)) or 0
	end

	local function refresh()
		local state = runState:GetAttribute("State") or "Idle"
		local lobby = runState:GetAttribute("Mode") == "Lobby" and state == "Idle"
		local active = (state == "Intermission" or state == "Wave") and not lobby
		top.Visible = not lobby and (active or state == "GameOver" or state == "Cleared")

		top.WorldLabel.Text = tostring(runState:GetAttribute("WorldName") or "")
		top.WaveLabel.Text = "Wave " .. NumberFormat.Commas(num("Wave"))

		local hp, maxHp = num("CoreHealth"), math.max(1, num("CoreMaxHealth"))
		local f = math.clamp(hp / maxHp, 0, 1)
		bar.Size = UDim2.new(f, 0, 1, 0)
		bar.BackgroundColor3 = healthColor(f)
		top.BarBack.BarText.Text = NumberFormat.Commas(math.ceil(hp)) .. " / " .. NumberFormat.Commas(maxHp)

		top.EnemiesLabel.Text = "Enemies: " .. NumberFormat.Commas(num("EnemiesAlive"))
		top.SunLabel.Text = runState:GetAttribute("IsNight") and "🌙" or "☀"

		local bossName = runState:GetAttribute("BossName") or ""
		boss.Visible = bossName ~= "" and active
		if boss.Visible then
			local bm = math.max(1, num("BossMaxHealth"))
			local bf = math.clamp(num("BossHealth") / bm, 0, 1)
			boss.BossName.Text = bossName .. "  " .. NumberFormat.Short(math.ceil(num("BossHealth"))) .. " / " .. NumberFormat.Short(bm)
			boss.BarBack.BarFill.Size = UDim2.new(bf, 0, 1, 0)
		end
	end

	local function updateCountdown()
		local at = num("NextWaveAt")
		if runState:GetAttribute("State") == "Intermission" and at > 0 then
			local left = math.max(0, math.ceil(at - workspace:GetServerTimeNow()))
			top.CountdownLabel.Text = "Next wave in " .. left .. "s"
		else
			top.CountdownLabel.Text = ""
		end
	end

	for _, name in ipairs({ "Mode", "State", "Wave", "WorldName", "CoreHealth", "CoreMaxHealth", "EnemiesAlive", "IsNight", "BossName", "BossHealth", "BossMaxHealth" }) do
		runState:GetAttributeChangedSignal(name):Connect(refresh)
	end

	-- Keep the boss bar just under the top panel on every screen size.
	local function placeBossBar()
		boss.Position = UDim2.new(0.5, 0, 0, top.Position.Y.Offset + top.AbsoluteSize.Y + 10)
	end
	top:GetPropertyChangedSignal("AbsoluteSize"):Connect(placeBossBar)
	placeBossBar()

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
