-- CoreHealthBarController: a world-space health bar above the Core (in addition to the HUD bar),
-- from RunState CoreHealth / CoreMaxHealth. Shown only during a run. The fill eases to the new
-- value, a lighter "recent damage" trail follows it, and the bar flashes when the Core is hit.

local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local GameConfig = require(RS.Shared.Data.GameConfig)
local NumberFormat = require(RS.Shared.Util.NumberFormat)

local HEIGHT = (GameConfig.HealthBars and GameConfig.HealthBars.CoreBarHeight) or 7
local RUN_STATES = { Intermission = true, Wave = true, AugmentPick = true }

local GREEN = Color3.fromRGB(110, 230, 100)
local YELLOW = Color3.fromRGB(255, 205, 70)
local RED = Color3.fromRGB(240, 70, 60)

local CoreHealthBarController = {}

local function color(f)
	if f < 0.5 then
		return RED:Lerp(YELLOW, f / 0.5)
	end
	return YELLOW:Lerp(GREEN, (f - 0.5) / 0.5)
end

function CoreHealthBarController:Start()
	local runState = RS:WaitForChild("RunState")
	local map = workspace:WaitForChild("Map")
	local core = map:WaitForChild("Core")

	local bb = Instance.new("BillboardGui")
	bb.Name = "CoreHealthBar"
	bb.Size = UDim2.new(16, 0, 1.8, 0)
	bb.AlwaysOnTop = true
	bb.LightInfluence = 0
	bb.MaxDistance = 600
	bb.ResetOnSpawn = false
	bb.Enabled = false

	local back = Instance.new("Frame")
	back.Name = "Back"
	back.Size = UDim2.fromScale(1, 1)
	back.BackgroundColor3 = Color3.fromRGB(40, 32, 58)
	back.BorderSizePixel = 0
	back.Parent = bb
	Instance.new("UICorner", back).CornerRadius = UDim.new(0.5, 0)
	local stroke = Instance.new("UIStroke")
	stroke.Thickness = 2.5
	stroke.Color = Color3.fromRGB(18, 14, 28)
	stroke.Parent = back

	local trail = Instance.new("Frame")
	trail.Name = "Trail"
	trail.Size = UDim2.fromScale(1, 1)
	trail.BackgroundColor3 = Color3.fromRGB(255, 240, 220)
	trail.BackgroundTransparency = 0.25
	trail.BorderSizePixel = 0
	trail.Parent = back
	Instance.new("UICorner", trail).CornerRadius = UDim.new(0.5, 0)

	local fill = Instance.new("Frame")
	fill.Name = "Fill"
	fill.Size = UDim2.fromScale(1, 1)
	fill.BackgroundColor3 = GREEN
	fill.BorderSizePixel = 0
	fill.ZIndex = 2
	fill.Parent = back
	Instance.new("UICorner", fill).CornerRadius = UDim.new(0.5, 0)
	local grad = Instance.new("UIGradient")
	grad.Rotation = 90
	grad.Color = ColorSequence.new(Color3.new(1, 1, 1), Color3.fromRGB(185, 185, 185))
	grad.Parent = fill

	local text = Instance.new("TextLabel")
	text.Name = "Text"
	text.BackgroundTransparency = 1
	text.Size = UDim2.fromScale(1, 1)
	text.ZIndex = 3
	text.Font = Enum.Font.FredokaOne
	text.TextScaled = true
	text.TextColor3 = Color3.new(1, 1, 1)
	text.TextStrokeColor3 = Color3.fromRGB(25, 18, 35)
	text.TextStrokeTransparency = 0
	text.Parent = back
	local pad = Instance.new("UIPadding")
	pad.PaddingTop = UDim.new(0.12, 0)
	pad.PaddingBottom = UDim.new(0.12, 0)
	pad.Parent = text

	bb.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")

	local function place()
		local ok, cf, size = pcall(core.GetBoundingBox, core)
		local anchor = core.PrimaryPart or core:FindFirstChildWhichIsA("BasePart", true)
		bb.Adornee = anchor
		if ok and anchor then
			local top = cf.Position.Y + size.Y / 2
			bb.StudsOffsetWorldSpace = Vector3.new(0, top - anchor.Position.Y + HEIGHT, 0)
		end
	end
	place()

	local shown, trailShown, target, flashT = 1, 1, 1, 0
	local last = nil

	local function update()
		local hp = tonumber(runState:GetAttribute("CoreHealth")) or 0
		local max = tonumber(runState:GetAttribute("CoreMaxHealth")) or 0
		local st = runState:GetAttribute("State")
		bb.Enabled = max > 0 and RUN_STATES[st] == true
		if max <= 0 then
			return
		end
		target = math.clamp(hp / max, 0, 1)
		text.Text = "CORE  " .. NumberFormat.Short(math.ceil(hp)) .. " / " .. NumberFormat.Short(max)
		if last and hp < last then
			flashT = 1
		end
		if not last or hp > last then
			-- healed / new run: no trail
			trailShown = math.max(trailShown, target)
		end
		last = hp
	end

	for _, a in ipairs({ "CoreHealth", "CoreMaxHealth", "State" }) do
		runState:GetAttributeChangedSignal(a):Connect(update)
	end
	update()
	shown, trailShown = target, target

	RunService.RenderStepped:Connect(function(dt)
		if not bb.Enabled then
			return
		end
		if not bb.Adornee or not bb.Adornee:IsDescendantOf(workspace) then
			place()
		end
		shown += (target - shown) * (1 - math.exp(-14 * dt))
		if trailShown > shown then
			trailShown = math.max(shown, trailShown - dt * 0.35)
		else
			trailShown = shown
		end
		fill.Size = UDim2.fromScale(math.max(shown, 0.02), 1)
		trail.Size = UDim2.fromScale(math.max(trailShown, 0.02), 1)
		local c = color(shown)
		if flashT > 0 then
			flashT = math.max(0, flashT - dt * 5)
			c = c:Lerp(Color3.new(1, 1, 1), flashT * 0.7)
		end
		fill.BackgroundColor3 = c
	end)
end

return CoreHealthBarController
