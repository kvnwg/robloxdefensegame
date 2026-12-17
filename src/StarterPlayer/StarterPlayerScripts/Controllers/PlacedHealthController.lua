-- PlacedHealthController: client-side health bars over damaged placed turrets/structures (from their
-- Health / MaxHealth attributes). Shown only while 0 < Health < MaxHealth and the object is within
-- HealthBars.PlacedShowDistance of the camera. Rounded, outlined, colored red -> yellow -> green by
-- health, and the fill tweens smoothly. LightInfluence = 0 so bars never turn black at night/in fog.
-- Checked a few times per second, not every frame.

local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local GameConfig = require(RS.Shared.Data.GameConfig)

local SHOW_DISTANCE = (GameConfig.HealthBars and GameConfig.HealthBars.PlacedShowDistance) or 120
local UIData = require(RS.Shared.Data.UI)
-- every placed turret and structure shows its health bar inside its rarity tag (TurretTagController)
local TURRETS_TAGGED = UIData.TurretTag and UIData.TurretTag.Enabled ~= false
local INTERVAL = 0.2
local TWEEN = TweenInfo.new(0.25, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)

local RED = Color3.fromRGB(240, 75, 70)
local YELLOW = Color3.fromRGB(255, 205, 70)
local GREEN = Color3.fromRGB(110, 230, 100)

local PlacedHealthController = {}

local function healthColor(f)
	if f < 0.5 then
		return RED:Lerp(YELLOW, f / 0.5)
	end
	return YELLOW:Lerp(GREEN, (f - 0.5) / 0.5)
end

function PlacedHealthController:Start()
	-- A ScreenGui, not a Folder: a respawn clears every PlayerGui child but a ResetOnSpawn = false gui, and a Folder
	-- took its billboards with it (no tags or numbers after the first death).
	local holder = Instance.new("ScreenGui")
	holder.ResetOnSpawn = false
	holder.Name = "PlacedHealthBars"
	holder.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")

	local bars = {} -- model -> { Gui, Fill, Frac }

	local function makeBar(model)
		local hb = model.PrimaryPart
		local bb = Instance.new("BillboardGui")
		bb.Name = "HP_" .. tostring(model:GetAttribute("PlacedId"))
		bb.Adornee = hb
		bb.Size = UDim2.fromOffset(70, 11)
		bb.StudsOffsetWorldSpace = Vector3.new(0, hb.Size.Y / 2 + 1.8, 0)
		bb.MaxDistance = SHOW_DISTANCE
		bb.LightInfluence = 0
		bb.AlwaysOnTop = false
		bb.ResetOnSpawn = false
		local back = Instance.new("Frame")
		back.Name = "Back"
		back.Size = UDim2.fromScale(1, 1)
		back.BackgroundColor3 = Color3.fromRGB(45, 38, 62)
		back.BackgroundTransparency = 0.15
		back.BorderSizePixel = 0
		back.Parent = bb
		local c1 = Instance.new("UICorner")
		c1.CornerRadius = UDim.new(0.5, 0)
		c1.Parent = back
		local stroke = Instance.new("UIStroke")
		stroke.Thickness = 1.5
		stroke.Color = Color3.fromRGB(20, 16, 30)
		stroke.Parent = back
		local fill = Instance.new("Frame")
		fill.Name = "Fill"
		fill.Size = UDim2.fromScale(1, 1)
		fill.BackgroundColor3 = GREEN
		fill.BorderSizePixel = 0
		fill.Parent = back
		local c2 = Instance.new("UICorner")
		c2.CornerRadius = UDim.new(0.5, 0)
		c2.Parent = fill
		local grad = Instance.new("UIGradient")
		grad.Rotation = 90
		grad.Color = ColorSequence.new(Color3.new(1, 1, 1), Color3.fromRGB(190, 190, 190))
		grad.Parent = fill
		bb.Parent = holder
		return { Gui = bb, Fill = fill, Frac = 1 }
	end

	local function update()
		local placed = workspace:FindFirstChild("Placed")
		local camPos = workspace.CurrentCamera.CFrame.Position
		local seen = {}
		if placed then
			for _, model in ipairs(placed:GetChildren()) do
				local hp = tonumber(model:GetAttribute("Health"))
				local max = tonumber(model:GetAttribute("MaxHealth"))
				local hb = model:IsA("Model") and model.PrimaryPart
				if hb and hp and max and max > 0 and hp > 0 and hp < max
					and not TURRETS_TAGGED
					and (hb.Position - camPos).Magnitude <= SHOW_DISTANCE then
					seen[model] = true
					local bar = bars[model]
					if not bar then
						bar = makeBar(model)
						bars[model] = bar
					end
					if bar.Gui.Adornee ~= hb then
						bar.Gui.Adornee = hb
					end
					local f = math.clamp(hp / max, 0, 1)
					if math.abs(f - bar.Frac) > 0.001 then
						bar.Frac = f
						-- keep a visible sliver so a low bar never reads as an empty black bar
						TweenService:Create(bar.Fill, TWEEN, {
							Size = UDim2.fromScale(math.max(f, 0.06), 1),
							BackgroundColor3 = healthColor(f),
						}):Play()
					end
				end
			end
		end
		for model, bar in pairs(bars) do
			if not seen[model] then
				bar.Gui:Destroy()
				bars[model] = nil
			end
		end
	end

	task.spawn(function()
		while true do
			local ok, err = pcall(update)
			if not ok then
				warn("[PlacedHealthController] " .. tostring(err))
			end
			task.wait(INTERVAL)
		end
	end)
end

return PlacedHealthController
