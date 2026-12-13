-- WeatherController: draws world weather on the client from RunState Weather / WeatherFog
-- (fog + blowing particles around the camera) and warns the player when the environment hurts them
-- (player attributes HeatExposed, Frost (0-1), Poisoned).
local Players = game:GetService("Players")
local Lighting = game:GetService("Lighting")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local RS = game:GetService("ReplicatedStorage")
local UIKit = require(script.Parent.UIKit)

local WeatherController = {}

local LOOK = {
	Sandstorm = { Fog = Color3.fromRGB(225, 185, 120), Particle = Color3.fromRGB(230, 195, 130), Rate = 120, Speed = 60 },
	Blizzard  = { Fog = Color3.fromRGB(225, 235, 245), Particle = Color3.fromRGB(255, 255, 255), Rate = 160, Speed = 40 },
	PoisonFog = { Fog = Color3.fromRGB(120, 160, 80),  Particle = Color3.fromRGB(150, 200, 90),  Rate = 40,  Speed = 6 },
}

function WeatherController:Start()
	local player = Players.LocalPlayer
	local RunState = RS:WaitForChild("RunState")
	local baseFogEnd, baseFogColor = Lighting.FogEnd, Lighting.FogColor

	-- particles follow the camera
	local holder = Instance.new("Part")
	holder.Name = "WeatherFx"
	holder.Anchored, holder.CanCollide, holder.CanQuery, holder.CanTouch = true, false, false, false
	holder.Transparency = 1
	holder.Size = Vector3.new(80, 1, 80)
	local emitter = Instance.new("ParticleEmitter")
	emitter.Enabled = false
	emitter.Lifetime = NumberRange.new(1.5, 2.5)
	emitter.Size = NumberSequence.new(0.6)
	emitter.Transparency = NumberSequence.new(0.3)
	emitter.SpreadAngle = Vector2.new(20, 20)
	emitter.EmissionDirection = Enum.NormalId.Bottom
	emitter.Parent = holder
	holder.Parent = workspace.CurrentCamera

	local function apply()
		local w = RunState:GetAttribute("Weather")
		local look = w and LOOK[w]
		if look then
			baseFogEnd = Lighting.FogEnd > 5000 and Lighting.FogEnd or baseFogEnd
			TweenService:Create(Lighting, TweenInfo.new(3), { FogEnd = RunState:GetAttribute("WeatherFog") or 150, FogColor = look.Fog }):Play()
			emitter.Color = ColorSequence.new(look.Particle)
			emitter.Rate = look.Rate
			emitter.Speed = NumberRange.new(look.Speed * 0.7, look.Speed)
			emitter.Enabled = true
		else
			TweenService:Create(Lighting, TweenInfo.new(3), { FogEnd = baseFogEnd, FogColor = baseFogColor }):Play()
			emitter.Enabled = false
		end
	end
	RunState:GetAttributeChangedSignal("Weather"):Connect(apply)
	-- Sky Realm wind gusts push the local character
	RS:WaitForChild("Remotes"):WaitForChild("Announce").OnClientEvent:Connect(function(kind, payload)
		if kind ~= "Weather" or type(payload) ~= "table" or payload.Name ~= "Wind" then return end
		local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
		if not root or typeof(payload.Dir) ~= "Vector3" then return end
		local att = Instance.new("Attachment")
		att.Parent = root
		local force = Instance.new("VectorForce")
		force.Attachment0 = att
		force.RelativeTo = Enum.ActuatorRelativeTo.World
		force.ApplyAtCenterOfMass = true
		force.Force = payload.Dir * (payload.Force or 60) * root.AssemblyMass * 10
		force.Parent = root
		task.delay(payload.Duration or 3, function() force:Destroy() att:Destroy() end)
	end)
	apply()
	RunService.RenderStepped:Connect(function()
		local cam = workspace.CurrentCamera
		holder.CFrame = CFrame.new(cam.CFrame.Position + Vector3.new(0, 25, 0))
	end)

	-- hazard warning pill (top center, in the HUD stack under the wave card / boss bar)
	local pg = player:WaitForChild("PlayerGui")
	local hud = pg:FindFirstChild("HUD")
	local stack = hud and hud:WaitForChild("TopStack", 10)
	local gui
	if not stack then
		gui = Instance.new("ScreenGui")
		gui.Name = "WeatherUI"
		gui.ResetOnSpawn = false
		gui.Parent = pg
	end
	local pill = UIKit.new("Frame", {
		Name = "HazardPill", AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 96),
		Size = UDim2.fromOffset(340, 36), BackgroundColor3 = Color3.fromRGB(160, 40, 34), BorderSizePixel = 0,
		LayoutOrder = 3, Visible = false,
	}, stack or gui)
	UIKit.corner(pill, 18)
	local pillStroke = UIKit.stroke(pill, 3, Color3.fromRGB(60, 10, 8))
	UIKit.gradient(pill, Color3.fromRGB(170, 160, 170))
	local pillIcon = UIKit.icon(pill, "Heat", {
		AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 4, 0.5, 0), Size = UDim2.fromOffset(30, 30),
	})
	local pillText = UIKit.label(pill, {
		Position = UDim2.new(0, 38, 0, 3), Size = UDim2.new(1, -46, 1, -6), Text = "", Max = 18,
	})
	local LOOKS = {
		Heat = { Color = Color3.fromRGB(190, 70, 20), Stroke = Color3.fromRGB(70, 20, 4) },
		Frost = { Color = Color3.fromRGB(40, 110, 190), Stroke = Color3.fromRGB(10, 30, 70) },
		Poison = { Color = Color3.fromRGB(70, 130, 40), Stroke = Color3.fromRGB(20, 45, 10) },
	}
	local function refresh()
		local frost = player:GetAttribute("Frost") or 0
		local text, kind
		if player:GetAttribute("HeatExposed") then
			text, kind = "Scorching sun! Find shade or a room", "Heat"
		elseif frost > 0.05 then
			text, kind = ("Frost %d%%  Get inside a room"):format(math.floor(frost * 100)), "Frost"
		elseif player:GetAttribute("Poisoned") then
			text, kind = "Poison fog! Take shelter", "Poison"
		end
		pill.Visible = text ~= nil
		if text then
			pillText.Text = text
			pillIcon.Image = UIKit.iconImage(kind)
			pill.BackgroundColor3 = LOOKS[kind].Color
			pillStroke.Color = LOOKS[kind].Stroke
		end
	end
	for _, a in ipairs({ "HeatExposed", "Frost", "Poisoned" }) do
		player:GetAttributeChangedSignal(a):Connect(refresh)
	end
	refresh()
end

return WeatherController
