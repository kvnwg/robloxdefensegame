-- EnemyHealthBarController: drives the health bar every enemy model carries (EnemyModels builds
-- Root.HealthBar > Back > Fill) from the enemy's Health / MaxHealth attributes. Regular enemies show
-- the bar only once damaged; bosses and elites always show it (an elite's badge sits on its bar, D35);
-- a burrowed monster (attribute Burrowed) never shows it. The fill eases toward the new value each frame
-- (only bars that are still moving are updated) and shifts green -> yellow -> red.

local RS = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local GameConfig = require(RS.Shared.Data.GameConfig)

local SHOW_DISTANCE = (GameConfig.HealthBars and GameConfig.HealthBars.EnemyShowDistance) or 150
local EASE = 12 -- higher = faster catch-up
local HOLD_KIND = require(RS.Shared.Data.TurretShow).Attr.Kind -- "Gone": eaten or lifted by a turret, nothing to show

local GREEN = Color3.fromRGB(110, 235, 90)
local YELLOW = Color3.fromRGB(255, 210, 70)
local RED = Color3.fromRGB(240, 70, 60)

local EnemyHealthBarController = {}

local function color(f)
	if f < 0.5 then
		return RED:Lerp(YELLOW, f / 0.5)
	end
	return YELLOW:Lerp(GREEN, (f - 0.5) / 0.5)
end

function EnemyHealthBarController:Start()
	local moving = {} -- [model] = bar

	local function hook(model)
		if not model:IsA("Model") then
			return
		end
		local root = model.PrimaryPart or model:FindFirstChild("Root") or model:WaitForChild("Root", 5)
		local gui = root and root:FindFirstChild("HealthBar")
		local fill = gui and gui:FindFirstChild("Back") and gui.Back:FindFirstChild("Fill")
		if not fill then
			return
		end
		local boss = model:GetAttribute("IsBoss") == true
		if not boss then
			gui.MaxDistance = SHOW_DISTANCE
		end
		local bar = { Gui = gui, Fill = fill, Boss = boss, Shown = 1, Target = 1 }
		local function update()
			local hp = tonumber(model:GetAttribute("Health")) or 0
			local max = tonumber(model:GetAttribute("MaxHealth")) or 0
			local f = max > 0 and math.clamp(hp / max, 0, 1) or 1
			bar.Target = f
			local elite = model:GetAttribute("Elite")
			local always = boss or (type(elite) == "string" and elite ~= "")
			gui.Enabled = (always or (f < 0.999 and hp > 0)) and model:GetAttribute("Burrowed") ~= true
				and model:GetAttribute(HOLD_KIND) ~= "Gone"
			if math.abs(bar.Shown - f) > 0.001 then
				moving[model] = bar
			end
		end
		bar.Shown = 1
		fill.Size = UDim2.fromScale(1, 1)
		update()
		-- jump straight to the current value when first seen (no slide from full)
		bar.Shown = bar.Target
		fill.Size = UDim2.fromScale(bar.Shown, 1)
		if not boss then
			fill.BackgroundColor3 = color(bar.Shown)
		end
		model:GetAttributeChangedSignal("Health"):Connect(update)
		model:GetAttributeChangedSignal("MaxHealth"):Connect(update)
		model:GetAttributeChangedSignal("Elite"):Connect(update)
		model:GetAttributeChangedSignal("Burrowed"):Connect(update)
		model:GetAttributeChangedSignal(HOLD_KIND):Connect(update)
		model.AncestryChanged:Connect(function()
			if not model.Parent then
				moving[model] = nil
			end
		end)
	end

	RunService.RenderStepped:Connect(function(dt)
		local k = 1 - math.exp(-EASE * dt)
		for model, bar in pairs(moving) do
			bar.Shown += (bar.Target - bar.Shown) * k
			if math.abs(bar.Target - bar.Shown) < 0.002 then
				bar.Shown = bar.Target
				moving[model] = nil
			end
			bar.Fill.Size = UDim2.fromScale(bar.Shown, 1)
			if not bar.Boss then
				bar.Fill.BackgroundColor3 = color(bar.Shown)
			end
		end
	end)

	local enemies = workspace:WaitForChild("Enemies")
	enemies.ChildAdded:Connect(function(m)
		task.spawn(hook, m)
	end)
	for _, m in ipairs(enemies:GetChildren()) do
		task.spawn(hook, m)
	end
end

return EnemyHealthBarController
